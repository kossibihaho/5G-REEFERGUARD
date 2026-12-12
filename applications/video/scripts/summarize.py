#!/usr/bin/env python3
"""Résume les résultats d'un ou plusieurs scénarios eMBB.

Usage :
  ./summarize.py results/20261212_143000_s4        # un scénario
  ./summarize.py results/*                          # tous : tableau comparatif

Écrit summary.csv dans chaque dossier de scénario et affiche un tableau Markdown
(moyennes sur les répétitions) prêt à coller dans le rapport.
"""
import csv
import json
import statistics as st
import sys
from pathlib import Path

COLS = [
    "scenario", "tag", "rep", "nb_flux", "debit_cible_kbps", "debit_recu_kbps",
    "pertes_ts_est_pct", "interruptions", "duree_interruptions_s", "max_silence_ms",
    "iperf_mbps", "iperf_pertes_pct", "iperf_gigue_ms",
    "cpu_moy_video_pct", "cpu_max_video_pct", "cpu_moy_iperf_pct",
]


def read_params(d):
    p = {}
    f = d / "params.txt"
    if f.exists():
        for line in f.read_text().splitlines():
            if "=" in line:
                k, v = line.split("=", 1)
                p[k] = v
    return p


def cpu_stats(f):
    if not f.exists():
        return None, None
    vals = [float(r["cpu_pct"]) for r in csv.DictReader(f.open())]
    return (round(st.mean(vals), 1), max(vals)) if vals else (None, None)


def rep_row(sc_dir, params, rep):
    row = {c: "" for c in COLS}
    row.update(scenario=params.get("scenario", sc_dir.name), tag=params.get("tag", ""),
               rep=rep.name.replace("rep", ""), nb_flux=params.get("nb_flux", ""),
               debit_cible_kbps=params.get("debit_video_kbps", ""))
    rs = rep / "receiver_summary.json"
    if rs.exists():
        streams = json.loads(rs.read_text())["streams"]
        row["debit_recu_kbps"] = round(sum(s["avg_kbps"] for s in streams), 1)
        ts = sum(s["ts_packets"] for s in streams)
        lost = sum(s["ts_lost_est"] for s in streams)
        row["pertes_ts_est_pct"] = round(100 * lost / (ts + lost), 3) if ts + lost else 0
        row["interruptions"] = sum(s["interruptions"] for s in streams)
        row["duree_interruptions_s"] = round(sum(s["interruption_s"] for s in streams), 2)
        row["max_silence_ms"] = max((s["max_gap_ms"] for s in streams), default=0)
    ij = rep / "iperf_udp.json"
    if ij.exists():
        try:
            s = json.loads(ij.read_text())["end"]["sum"]
            row["iperf_mbps"] = round(s["bits_per_second"] / 1e6, 2)
            row["iperf_pertes_pct"] = round(s["lost_percent"], 3)
            row["iperf_gigue_ms"] = round(s["jitter_ms"], 3)
        except (KeyError, json.JSONDecodeError):
            pass
    row["cpu_moy_video_pct"], row["cpu_max_video_pct"] = cpu_stats(rep / "cpu_video.csv")
    row["cpu_moy_iperf_pct"], _ = cpu_stats(rep / "cpu_iperf.csv")
    return row


def mean(rows, col):
    vals = [float(r[col]) for r in rows if r[col] not in ("", None)]
    return round(st.mean(vals), 2) if vals else ""


def main(dirs):
    table = []
    for d in map(Path, dirs):
        if not (d / "params.txt").exists():
            continue
        params = read_params(d)
        rows = [rep_row(d, params, r) for r in sorted(d.glob("rep*")) if r.is_dir()]
        if not rows:
            continue
        with (d / "summary.csv").open("w", newline="") as f:
            w = csv.DictWriter(f, fieldnames=COLS)
            w.writeheader()
            w.writerows(rows)
        agg = {c: mean(rows, c) for c in COLS[3:]}
        agg.update(scenario=rows[0]["scenario"], tag=rows[0]["tag"], reps=len(rows),
                   local=params.get("mode_local") == "1")
        table.append(agg)

    if not table:
        sys.exit("Aucun résultat trouvé.")
    print("\n| Scénario | Flux | Cible (kbit/s) | Reçu (kbit/s) | Pertes TS est. (%) | Interruptions | "
          "Silence max (ms) | iPerf3 pertes (%) | Gigue (ms) | CPU moy/max (%) | Rép. |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    for a in table:
        name = a["scenario"] + (f" ({a['tag']})" if a["tag"] else "") + (" [LOCAL, sans 5G]" if a["local"] else "")
        print(f"| {name} | {a['nb_flux']} | {a['debit_cible_kbps']} | {a['debit_recu_kbps']} | "
              f"{a['pertes_ts_est_pct']} | {a['interruptions']} | {a['max_silence_ms']} | "
              f"{a['iperf_pertes_pct']} | {a['iperf_gigue_ms']} | {a['cpu_moy_video_pct']}/{a['cpu_max_video_pct']} | {a['reps']} |")


if __name__ == "__main__":
    main(sys.argv[1:] or ["."])
