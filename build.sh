#!/bin/bash
set -euo pipefail

# ── Defaults ──────────────────────────────────────────────────────────────────
NEUTRINO_TAG=latest
LIBCHDR_VERSION=0.3.0
UDPFSD_TAG=main
UDPFSD_REPO=https://github.com/rickgaiser/udpfsd

# ── Parse key=value arguments ─────────────────────────────────────────────────
for arg in "$@"; do
    case "$arg" in
        neutrino=*) NEUTRINO_TAG="${arg#neutrino=}" ;;
        libchdr=*)  LIBCHDR_VERSION="${arg#libchdr=}" ;;
        udpfsd=*)   UDPFSD_TAG="${arg#udpfsd=}" ;;
        repo=*)     UDPFSD_REPO="${arg#repo=}" ;;
        --help|-h)
            echo "Usage: $0 [neutrino=TAG] [libchdr=VERSION] [udpfsd=TAG] [repo=URL]"
            echo ""
            echo "  neutrino=TAG       Neutrino release tag (default: latest)"
            echo "  libchdr=VERSION    libchdr version tag  (default: 0.3.0)"
            echo "  udpfsd=TAG         udpfsd git tag/branch (default: main)"
            echo "  repo=URL           udpfsd git repo URL  (default: https://github.com/rickgaiser/udpfsd)"
            echo ""
            echo "Example:"
            echo "  $0 neutrino=latest libchdr=0.3.0 udpfsd=0.1.5"
            exit 0
            ;;
        *) echo "ERROR: Unknown argument: $arg" >&2; exit 1 ;;
    esac
done

echo "Building with:"
echo "  neutrino : ${NEUTRINO_TAG}"
echo "  libchdr  : ${LIBCHDR_VERSION}"
echo "  udpfsd   : ${UDPFSD_TAG}"
echo "  repo     : ${UDPFSD_REPO}"
echo ""

# ── 1. Build libchdr ──────────────────────────────────────────────────────────
echo "==> [1/4] libchdr-build:${LIBCHDR_VERSION}"
docker build \
    -f dockerfiles/libchdr-build.Dockerfile \
    --build-arg LIBCHDR_VERSION="${LIBCHDR_VERSION}" \
    -t "libchdr-build:${LIBCHDR_VERSION}" \
    -t "libchdr-build:latest" \
    .

# ── 2. Fetch neutrino ─────────────────────────────────────────────────────────
echo ""
echo "==> [2/4] neutrino-fetch:${NEUTRINO_TAG}"
docker build \
    -f dockerfiles/neutrino-fetch.Dockerfile \
    --build-arg NEUTRINO_TAG="${NEUTRINO_TAG}" \
    -t "neutrino-fetch:${NEUTRINO_TAG}" \
    .

# ── 3. Build udpfsd binary ────────────────────────────────────────────────────
echo ""
echo "==> [3/4] udpfsd-build:${UDPFSD_TAG}"
docker build \
    -f dockerfiles/udpfsd-build.Dockerfile \
    --build-arg UDPFSD_TAG="${UDPFSD_TAG}" \
    --build-arg UDPFSD_REPO="${UDPFSD_REPO}" \
    --build-arg LIBCHDR_IMAGE="libchdr-build:${LIBCHDR_VERSION}" \
    -t "udpfsd-build:${UDPFSD_TAG}" \
    .

# ── 4. Assemble final runtime image ───────────────────────────────────────────
echo ""
echo "==> [4/4] udpfsd (final image)"
docker build \
    -f Dockerfile \
    --build-arg LIBCHDR_IMAGE="libchdr-build:${LIBCHDR_VERSION}" \
    --build-arg NEUTRINO_IMAGE="neutrino-fetch:${NEUTRINO_TAG}" \
    --build-arg UDPFSD_IMAGE="udpfsd-build:${UDPFSD_TAG}" \
    -t "udpfsd:latest" \
    -t "udpfsd:${UDPFSD_TAG}" \
    -t "udpfsd:${UDPFSD_TAG}-neutrino-${NEUTRINO_TAG}" \
    .

echo ""
echo "Done. Tagged:"
echo "  udpfsd:latest"
echo "  udpfsd:${UDPFSD_TAG}"
echo "  udpfsd:${UDPFSD_TAG}-neutrino-${NEUTRINO_TAG}"
