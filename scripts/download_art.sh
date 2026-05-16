#!/bin/bash
set -euo pipefail

ART_DIR="/data/ART"

# ── Bind-mount check ──────────────────────────────────────────────────────────
if ! grep -q " ${ART_DIR} " /proc/mounts 2>/dev/null; then
    echo "WARNING: ${ART_DIR} does not appear to be mounted. It is using the" \
         "container's overlay filesystem — all downloaded art will be lost when" \
         "the container is rebuilt or removed."
    echo "         Consider adding a bind mount in your docker-compose.yml:"
    echo "           - /your/host/path/ART:${ART_DIR}"
else
    art_source=$(awk "\$2 == \"${ART_DIR}\" {print \$1}" /proc/mounts | head -1)
    if echo "${art_source}" | grep -q "/var/lib/docker/volumes/"; then
        echo "WARNING: ${ART_DIR} is a named Docker volume, not a bind mount." \
             "Art will survive container restarts but will be lost if the volume" \
             "is removed (e.g. docker-compose down -v)."
        echo "         For permanent storage, use a bind mount instead:"
        echo "           - /your/host/path/ART:${ART_DIR}"
    fi
fi

# ── URL selection ─────────────────────────────────────────────────────────────
echo ""
echo "Select an OPL art pack to download:"
echo "  1) GitHub – Luden02 PSX/PS2 OPL Art Database"
echo "     https://github.com/Luden02/psx-ps2-opl-art-database/archive/refs/heads/main.zip"
echo "  2) Archive.org – OPLM ART 2024-09"
echo "     https://archive.org/download/OPLM_ART_2024_09/OPLM_ART_2024_09.zip"
echo "  3) Custom URL (find packs at https://oplmanager.com/site/index.php?backups)"
echo ""
read -rp "Choice [1/2/3]: " choice

case "${choice}" in
    1)
        url="https://github.com/Luden02/psx-ps2-opl-art-database/archive/refs/heads/main.zip"
        ;;
    2)
        url="https://archive.org/download/OPLM_ART_2024_09/OPLM_ART_2024_09.zip"
        ;;
    3)
        echo "Find direct ZIP links at: https://oplmanager.com/site/index.php?backups"
        read -rp "Enter direct ZIP URL: " url
        if [[ -z "${url}" ]]; then
            echo "No URL entered. Exiting."
            exit 1
        fi
        ;;
    *)
        echo "Invalid choice. Exiting."
        exit 1
        ;;
esac

zip_name=$(basename "${url}")
zip_path="${ART_DIR}/${zip_name}"

# ── Zip cache check ───────────────────────────────────────────────────────────
if [[ -f "${zip_path}" ]]; then
    echo ""
    echo "Found existing zip: ${zip_path}"
    echo "Testing archive integrity..."
    if unzip -t "${zip_path}" > /dev/null 2>&1; then
        echo "Archive OK — reusing existing file, skipping download."
        do_download=0
    else
        echo "Archive is corrupt — deleting and re-downloading."
        rm -f "${zip_path}"
        do_download=1
    fi
else
    do_download=1
fi

# ── Download ──────────────────────────────────────────────────────────────────
if [[ "${do_download}" -eq 1 ]]; then
    echo ""
    echo "Downloading ${zip_name} to ${ART_DIR}/ ..."
    echo "Note: this file may be several gigabytes — please be patient."
    wget --show-progress -O "${zip_path}" "${url}"
fi

# ── Extract ───────────────────────────────────────────────────────────────────
echo ""
echo "Extracting PS2 art from archive..."
echo "(Only PS2/<serial>/* files will be extracted, flattened into ${ART_DIR}/)"
unzip -j -o "${zip_path}" 'PS2/*/*' -d "${ART_DIR}/"
echo "Extraction complete."

# ── Cleanup ───────────────────────────────────────────────────────────────────
echo ""
read -rp "Delete zip file ${zip_path}? [y/N]: " del
case "${del}" in
    [yY]|[yY][eE][sS])
        rm -f "${zip_path}"
        echo "Zip file deleted."
        ;;
    *)
        echo "Zip file kept at ${zip_path}."
        ;;
esac

echo ""
echo "Done. Art files are in ${ART_DIR}/"
