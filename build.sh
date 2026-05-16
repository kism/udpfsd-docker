#!/bin/bash
set -euo pipefail

# ── Defaults ──────────────────────────────────────────────────────────────────
NEUTRINO_TAG=latest
LIBCHDR_VERSION=0.3.0
UDPFSD_TAG=main

# ── Parse key=value arguments ─────────────────────────────────────────────────
for arg in "$@"; do
    case "$arg" in
        neutrino=*) NEUTRINO_TAG="${arg#neutrino=}" ;;
        libchdr=*)  LIBCHDR_VERSION="${arg#libchdr=}" ;;
        udpfsd=*)   UDPFSD_TAG="${arg#udpfsd=}" ;;
        *) echo "ERROR: Unknown argument: $arg" >&2; exit 1 ;;
    esac
done

function print_heading {
    echo ""
    echo "==> $1"
}


# ── 1. Build libchdr ──────────────────────────────────────────────────────────
CURRENT_DOCKERFILE="libchdr-build"
print_heading "$CURRENT_DOCKERFILE:${LIBCHDR_VERSION}"
docker build \
    -f dockerfiles/libchdr-build.Dockerfile \
    --build-arg LIBCHDR_VERSION="${LIBCHDR_VERSION}" \
    -t "$CURRENT_DOCKERFILE:${LIBCHDR_VERSION}" \
    -t "$CURRENT_DOCKERFILE:latest" \
    .

# ── 2. Fetch neutrino ─────────────────────────────────────────────────────────
CURRENT_DOCKERFILE="neutrino-fetch"
print_heading "$CURRENT_DOCKERFILE:${NEUTRINO_TAG}"
docker build \
    -f dockerfiles/neutrino-fetch.Dockerfile \
    --build-arg NEUTRINO_TAG="${NEUTRINO_TAG}" \
    -t "$CURRENT_DOCKERFILE:${NEUTRINO_TAG}" \
    .

# ── 3. Build udpfsd binary ────────────────────────────────────────────────────
CURRENT_DOCKERFILE="udpfsd-build"
print_heading "$CURRENT_DOCKERFILE:${UDPFSD_TAG}"
docker build \
    -f dockerfiles/udpfsd-build.Dockerfile \
    --build-arg UDPFSD_TAG="${UDPFSD_TAG}" \
    --build-arg LIBCHDR_IMAGE="libchdr-build:${LIBCHDR_VERSION}" \
    -t "$CURRENT_DOCKERFILE:${UDPFSD_TAG}" \
    .

# ── 4. Assemble final runtime image ───────────────────────────────────────────
CURRENT_DOCKERFILE="udpfsd"
print_heading "$CURRENT_DOCKERFILE (final image)"
docker build \
    -f Dockerfile \
    --build-arg LIBCHDR_IMAGE="libchdr-build:${LIBCHDR_VERSION}" \
    --build-arg NEUTRINO_IMAGE="neutrino-fetch:${NEUTRINO_TAG}" \
    --build-arg UDPFSD_IMAGE="udpfsd-build:${UDPFSD_TAG}" \
    -t "$CURRENT_DOCKERFILE:latest" \
    -t "$CURRENT_DOCKERFILE:${UDPFSD_TAG}" \
    -t "$CURRENT_DOCKERFILE:${UDPFSD_TAG}-neutrino-${NEUTRINO_TAG}" \
    .

echo ""
echo "Done. Tagged:"
echo "  $CURRENT_DOCKERFILE:latest"
echo "  $CURRENT_DOCKERFILE:${UDPFSD_TAG}"
echo "  $CURRENT_DOCKERFILE:${UDPFSD_TAG}-neutrino-${NEUTRINO_TAG}"
