# Scan-Taste des Brother MFC-L2710DN → Paperless (Consume-Ordner)
# Brothers offizielle Pakete, per Prüfsumme festgelegt.
FROM debian:trixie-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl tini sane-utils img2pdf libusb-0.1-4 python3-paho-mqtt \
 && rm -rf /var/lib/apt/lists/*

RUN set -eu; cd /tmp; \
    curl -fsSLO https://download.brother.com/welcome/dlf105200/brscan4-0.4.11-1.amd64.deb; \
    curl -fsSLO https://download.brother.com/welcome/dlf006652/brscan-skey-0.3.6-0.amd64.deb; \
    echo '027b73648722ac8c8eb1a9c419d284a6562cc763feac9740a2b75a683b092972  brscan4-0.4.11-1.amd64.deb' | sha256sum -c -; \
    echo '26b480e747a61592e401ecf900fd22de69bc680cb80a130e7a2e8665180cf37c  brscan-skey-0.3.6-0.amd64.deb' | sha256sum -c -; \
    dpkg -i --force-all ./*.deb; rm ./*.deb; \
    chown -R 1000:1000 /opt/brother /etc/opt/brother

COPY --chmod=755 entrypoint.sh scan.sh scan.py remote.py /usr/local/bin/
USER 1000:1000
ENV HOME=/tmp
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
