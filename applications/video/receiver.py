#!/usr/bin/env python3
"""Récepteur vidéo de la partie 5 (eMBB) : reçoit les flux MPEG-TS sur UDP et mesure.

Pour chaque caméra (un port UDP par caméra), le récepteur calcule :
  - le débit reçu (kbit/s, par seconde) ;
  - les pertes estimées à partir des compteurs de continuité MPEG-TS (CC) ;
  - les interruptions (silence supérieur à --gap-ms une fois le flux démarré).

Il expose ces mesures au format Prometheus sur http://<ip>:<metrics-port>/metrics
(cible `video:8080` de la partie 6), écrit une ligne CSV par seconde et par caméra,
et un résumé JSON à la fin.

Uniquement la bibliothèque standard Python : aucune dépendance à installer.

Les pertes mesurées ici sont une estimation (le CC MPEG-TS boucle sur 16 valeurs).
La mesure de référence des pertes est iPerf3 en UDP (scripts/iperf_udp.sh).
"""
import argparse
import csv
import json
import selectors
import signal
import socket
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

TS_SIZE = 188
SYNC = 0x47
NULL_PID = 0x1FFF


class Stream:
    def __init__(self, cam, port, gap_s):
        self.cam = cam
        self.port = port
        self.gap_s = gap_s
        self.bytes = 0
        self.datagrams = 0
        self.ts_packets = 0
        self.cc_errors = 0
        self.ts_lost_est = 0
        self.sync_errors = 0
        self.interruptions = 0
        self.interruption_s = 0.0
        self.max_gap_s = 0.0
        self.first = None
        self.last = None
        self.cc = {}
        self.sec_bytes = 0
        self.last_kbps = 0.0

    def on_datagram(self, data, now):
        if self.last is not None:
            gap = now - self.last
            self.max_gap_s = max(self.max_gap_s, gap)
            if gap > self.gap_s:
                self.interruptions += 1
                self.interruption_s += gap
        if self.first is None:
            self.first = now
        self.last = now
        self.bytes += len(data)
        self.sec_bytes += len(data)
        self.datagrams += 1
        for off in range(0, len(data) - TS_SIZE + 1, TS_SIZE):
            self._ts_packet(data, off)

    def _ts_packet(self, d, o):
        if d[o] != SYNC:
            self.sync_errors += 1
            return
        self.ts_packets += 1
        pid = ((d[o + 1] & 0x1F) << 8) | d[o + 2]
        if pid == NULL_PID:
            return
        afc = (d[o + 3] >> 4) & 0x3
        cc = d[o + 3] & 0x0F
        has_payload = afc in (1, 3)
        discontinuity = afc in (2, 3) and d[o + 4] > 0 and (d[o + 5] & 0x80)
        prev = self.cc.get(pid)
        if has_payload:
            if prev is not None and not discontinuity:
                expected = (prev + 1) & 0x0F
                if cc != expected and cc != prev:  # cc == prev : doublon autorisé
                    self.cc_errors += 1
                    self.ts_lost_est += (cc - expected) & 0x0F
            self.cc[pid] = cc

    def tick(self):
        self.last_kbps = self.sec_bytes * 8 / 1000.0
        self.sec_bytes = 0
        return self.last_kbps

    def summary(self):
        dur = (self.last - self.first) if self.first and self.last else 0.0
        total_ts = self.ts_packets + self.ts_lost_est
        return {
            "camera": self.cam,
            "port": self.port,
            "duration_s": round(dur, 3),
            "bytes": self.bytes,
            "datagrams": self.datagrams,
            "avg_kbps": round(self.bytes * 8 / 1000.0 / dur, 1) if dur > 0 else 0.0,
            "ts_packets": self.ts_packets,
            "cc_errors": self.cc_errors,
            "ts_lost_est": self.ts_lost_est,
            "loss_est_pct": round(100.0 * self.ts_lost_est / total_ts, 3) if total_ts else 0.0,
            "sync_errors": self.sync_errors,
            "interruptions": self.interruptions,
            "interruption_s": round(self.interruption_s, 3),
            "max_gap_ms": round(self.max_gap_s * 1000, 1),
        }


def prometheus_text(streams, lock):
    metrics = [
        ("video_rx_bytes_total", "counter", "Octets reçus", lambda s: s.bytes),
        ("video_rx_datagrams_total", "counter", "Datagrammes UDP reçus", lambda s: s.datagrams),
        ("video_rx_bitrate_kbps", "gauge", "Débit reçu sur la dernière seconde", lambda s: s.last_kbps),
        ("video_cc_errors_total", "counter", "Discontinuités MPEG-TS (CC)", lambda s: s.cc_errors),
        ("video_ts_lost_estimated_total", "counter", "Paquets TS perdus (estimation CC)", lambda s: s.ts_lost_est),
        ("video_interruptions_total", "counter", "Interruptions (silence > seuil)", lambda s: s.interruptions),
        ("video_interruption_seconds_total", "counter", "Durée cumulée des interruptions", lambda s: s.interruption_s),
        ("video_max_gap_seconds", "gauge", "Plus long silence observé", lambda s: s.max_gap_s),
        ("video_last_packet_age_seconds", "gauge", "Temps depuis le dernier paquet", None),
    ]
    now = time.monotonic()
    out = []
    with lock:
        for name, mtype, help_, fn in metrics:
            out.append(f"# HELP {name} {help_}")
            out.append(f"# TYPE {name} {mtype}")
            for s in streams:
                if fn is None:
                    val = (now - s.last) if s.last else -1
                else:
                    val = fn(s)
                out.append(f'{name}{{camera="{s.cam}",port="{s.port}"}} {val}')
    return "\n".join(out) + "\n"


def parse_streams(spec):
    """'cam1:5001,cam2:5002' ou '5001,5002' -> [(cam, port)]"""
    res = []
    for item in spec.split(","):
        item = item.strip()
        if not item:
            continue
        if ":" in item:
            cam, port = item.split(":", 1)
        else:
            cam, port = f"port{item}", item
        res.append((cam, int(port)))
    return res


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bind", default="0.0.0.0")
    ap.add_argument("--streams", required=True, help="cam1:5001,cam2:5002,...")
    ap.add_argument("--metrics-port", type=int, default=8080, help="0 pour désactiver")
    ap.add_argument("--gap-ms", type=float, default=500.0)
    ap.add_argument("--duration", type=float, default=0, help="arrêt automatique (s), 0 = jusqu'à SIGINT/SIGTERM")
    ap.add_argument("--csv", help="fichier CSV (une ligne par seconde et par caméra)")
    ap.add_argument("--summary", help="fichier JSON de résumé écrit à l'arrêt")
    args = ap.parse_args()

    lock = threading.Lock()
    sel = selectors.DefaultSelector()
    streams = []
    for cam, port in parse_streams(args.streams):
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 8 * 1024 * 1024)
        sock.bind((args.bind, port))
        sock.setblocking(False)
        st = Stream(cam, port, args.gap_ms / 1000.0)
        streams.append(st)
        sel.register(sock, selectors.EVENT_READ, st)

    if args.metrics_port:
        class H(BaseHTTPRequestHandler):
            def do_GET(self):
                if self.path.rstrip("/") != "/metrics":
                    self.send_error(404)
                    return
                body = prometheus_text(streams, lock).encode()
                self.send_response(200)
                self.send_header("Content-Type", "text/plain; version=0.0.4")
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, *a):
                pass

        httpd = ThreadingHTTPServer((args.bind, args.metrics_port), H)
        threading.Thread(target=httpd.serve_forever, daemon=True).start()

    stop = threading.Event()
    signal.signal(signal.SIGINT, lambda *a: stop.set())
    signal.signal(signal.SIGTERM, lambda *a: stop.set())

    csv_file = open(args.csv, "w", newline="") if args.csv else None
    writer = csv.writer(csv_file) if csv_file else None
    if writer:
        writer.writerow(["t_s", "camera", "kbps", "datagrams_total", "cc_errors_total",
                         "ts_lost_est_total", "interruptions_total"])

    start = time.monotonic()
    next_tick = start + 1.0
    print(f"[receiver] écoute sur {args.bind} : " + ", ".join(f"{s.cam}:{s.port}" for s in streams), flush=True)
    while not stop.is_set():
        timeout = max(0.0, next_tick - time.monotonic())
        for key, _ in sel.select(timeout=timeout):
            st = key.data
            while True:
                try:
                    data = key.fileobj.recv(65535)
                except BlockingIOError:
                    break
                with lock:
                    st.on_datagram(data, time.monotonic())
        now = time.monotonic()
        if now >= next_tick:
            t = round(next_tick - start)
            with lock:
                for s in streams:
                    kbps = s.tick()
                    if writer and s.first is not None:
                        writer.writerow([t, s.cam, round(kbps, 1), s.datagrams, s.cc_errors,
                                         s.ts_lost_est, s.interruptions])
            if csv_file:
                csv_file.flush()
            next_tick += 1.0
        if args.duration and now - start >= args.duration:
            break

    summary = {"streams": [s.summary() for s in streams]}
    if csv_file:
        csv_file.close()
    if args.summary:
        with open(args.summary, "w") as f:
            json.dump(summary, f, indent=2, ensure_ascii=False)
    print(json.dumps(summary, indent=2, ensure_ascii=False), flush=True)


if __name__ == "__main__":
    main()
