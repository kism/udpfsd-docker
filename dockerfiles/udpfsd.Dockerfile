# Runtime assembly image.
# Build the component images first with build.sh, then run build.sh to produce
# the final tagged image. Do not build this Dockerfile directly.
ARG LIBCHDR_IMAGE=libchdr-build:latest
ARG NEUTRINO_IMAGE=neutrino-fetch:latest
ARG UDPFSD_IMAGE=udpfsd-build:latest

FROM ${LIBCHDR_IMAGE} AS libchdr
FROM ${NEUTRINO_IMAGE} AS neutrino
FROM ${UDPFSD_IMAGE} AS udpfsd

FROM debian:trixie
LABEL org.opencontainers.image.source=https://github.com/kism/udpfsd-docker

COPY --from=libchdr /opt/libchdr/lib /opt/libchdr/lib
COPY --from=udpfsd /udpfsd /usr/local/bin/udpfsd
COPY --from=neutrino /tmp/neutrino /data/neutrino

RUN apt-get update && apt-get install -y --no-install-recommends \
    unzip \
    wget \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN echo /opt/libchdr/lib > /etc/ld.so.conf.d/libchdr.conf && ldconfig

COPY scripts/download_art.sh /usr/local/bin/download_art
RUN chmod +x /usr/local/bin/download_art

COPY scripts/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# No expose since this will be run with host networking.
ENTRYPOINT ["/entrypoint.sh"]
