ARG LIBCHDR_IMAGE=libchdr-build:latest
FROM ${LIBCHDR_IMAGE} AS libchdr-src

FROM golang:1.25
ARG UDPFSD_TAG=main
ARG UDPFSD_REPO=https://github.com/rickgaiser/udpfsd

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    && rm -rf /var/lib/apt/lists/*

# Clone and fetch modules before copying libchdr so that changing LIBCHDR_IMAGE
# does not invalidate these layers and force a re-clone.
WORKDIR /src
RUN if [ "${UDPFSD_TAG}" = "latest" ] || [ "${UDPFSD_TAG}" = "main" ] || [ "${UDPFSD_TAG}" = "master" ]; then \
        git clone --depth 1 "${UDPFSD_REPO}" .; \
    else \
        git clone --branch "${UDPFSD_TAG}" --depth 1 "${UDPFSD_REPO}" .; \
    fi

RUN --mount=type=cache,target=/root/go/pkg/mod \
    go mod download

# Copy libchdr headers/libs after the source fetch so the above layers are
# reused across libchdr version bumps.
COPY --from=libchdr-src /opt/libchdr /opt/libchdr

ENV CGO_ENABLED=1
ENV CGO_CFLAGS="-I/opt/libchdr/include"
ENV CGO_LDFLAGS="-L/opt/libchdr/lib"

RUN --mount=type=cache,target=/root/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    go build \
        -ldflags="-s -w -X main.Version=${UDPFSD_TAG}" \
        -o /udpfsd \
        ./cmd/udpfsd
