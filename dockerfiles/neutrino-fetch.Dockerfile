FROM debian:trixie
ARG NEUTRINO_TAG=latest

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    p7zip \
    wget \
    && rm -rf /var/lib/apt/lists/*

# Fetch the .7z asset URL from the GitHub API, then download with caching.
# For "latest" the API uses /releases/latest; for a specific tag /releases/tags/<tag>.
RUN --mount=type=cache,target=/var/cache/downloads \
    set -eu; \
    if [ "${NEUTRINO_TAG}" = "latest" ]; then \
        API_URL="https://api.github.com/repos/rickgaiser/neutrino/releases/latest"; \
    else \
        API_URL="https://api.github.com/repos/rickgaiser/neutrino/releases/tags/${NEUTRINO_TAG}"; \
    fi; \
    ASSET_URL=$(wget -qO- "${API_URL}" \
        | sed -n 's/.*"browser_download_url": *"\([^"]*\.7z\)".*/\1/p' \
        | head -1); \
    if [ -z "${ASSET_URL}" ]; then \
        echo "ERROR: No .7z asset found for neutrino tag '${NEUTRINO_TAG}'" >&2; \
        exit 1; \
    fi; \
    ASSET_FILE=$(basename "${ASSET_URL}"); \
    wget -q -nc -P /var/cache/downloads "${ASSET_URL}"; \
    cp "/var/cache/downloads/${ASSET_FILE}" /tmp/neutrino.7z

WORKDIR /tmp/neutrino
RUN 7z x /tmp/neutrino.7z \
    && rm -rf /tmp/neutrino/udpfs_server
