# Image du récepteur vidéo (partie 5) : receiver.py + serveur iPerf3.
# Construction : applications/video/scripts/build_receiver.sh
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends python3 iperf3 \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY receiver.py /app/receiver.py
EXPOSE 8080 5001-5008/udp 5201
ENTRYPOINT ["python3", "-u", "/app/receiver.py"]
