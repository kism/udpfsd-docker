#!/bin/bash
set -euo pipefail

ART_DIR="/data/ART"

URL_LUDEN02="https://github.com/Luden02/psx-ps2-opl-art-database/archive/refs/heads/main.zip"
URL_OPLM_2024_09="https://archive.org/download/OPLM_ART_2024_09/OPLM_ART_2024_09.zip"
URL_OPLMANAGER_PACKS="https://oplmanager.com/site/index.php?backups"

# ── Functions ─────────────────────────────────────────────────────────────────
check_mount() {
    if ! grep -q " ${ART_DIR} " /proc/mounts 2>/dev/null; then
        echo "WARNING: ${ART_DIR} does not appear to be mounted. It is using the" \
             "container's overlay filesystem — all downloaded art will be lost when" \
             "the container is rebuilt or removed."
        echo "         Consider adding a bind mount in your docker-compose.yml:"
        echo "           - /your/host/path/ART:${ART_DIR}"
    else
        local art_source
        art_source=$(awk "\$2 == \"${ART_DIR}\" {print \$1}" /proc/mounts | head -1)
        if echo "${art_source}" | grep -q "/var/lib/docker/volumes/"; then
            echo "WARNING: ${ART_DIR} is a named Docker volume, not a bind mount." \
                 "Art will survive container restarts but will be lost if the volume" \
                 "is removed (e.g. docker-compose down -v)."
            echo "         For permanent storage, use a bind mount instead:"
            echo "           - /your/host/path/ART:${ART_DIR}"
        fi
    fi
}

select_url() {
    echo ""
    echo "Select an OPL art pack to download:"
    echo "  1) GitHub – Luden02 PSX/PS2 OPL Art Database"
    echo "     ${URL_LUDEN02}"
    echo "  2) Archive.org – OPLM ART 2024-09"
    echo "     ${URL_OPLM_2024_09}"
    echo "  3) Custom URL (find packs at ${URL_OPLMANAGER_PACKS})"
    echo ""
    read -rp "Choice [1/2/3]: " choice

    case "${choice}" in
        1) url="${URL_LUDEN02}" ;;
        2) url="${URL_OPLM_2024_09}" ;;
        3)
            echo "Find direct ZIP links at: ${URL_OPLMANAGER_PACKS}"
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
}

download_zip() {
    local zip_path="$1"
    local dl_url="$2"
    local zip_name
    zip_name=$(basename "${zip_path}")

    if [[ -f "${zip_path}" ]]; then
        echo ""
        echo "Found existing zip: ${zip_path}"
        echo "Testing archive integrity..."
        if unzip -t "${zip_path}" > /dev/null 2>&1; then
            echo "Archive OK — reusing existing file, skipping download."
            return 0
        else
            echo "Archive is corrupt — deleting and re-downloading."
            rm -f "${zip_path}"
        fi
    fi

    echo ""
    echo "Downloading ${zip_name} to ${ART_DIR}/ ..."
    echo "Note: this file may be several gigabytes — please be patient."
    wget --show-progress -O "${zip_path}" "${dl_url}"
}

extract_art() {
    local zip_path="$1"
    echo ""
    echo "Extracting PS2 art from archive..."
    echo "(Only PS2/<serial>/* files will be extracted, flattened into ${ART_DIR}/)"
    unzip -j -o "${zip_path}" 'PS2/*/*' -d "${ART_DIR}/"
    echo "Extraction complete."
}

cleanup_zip() {
    local zip_path="$1"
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
}

# ── Main ──────────────────────────────────────────────────────────────────────
check_mount
select_url

zip_path="${ART_DIR}/$(basename "${url}")"

download_zip "${zip_path}" "${url}"
extract_art "${zip_path}"
cleanup_zip "${zip_path}"

echo ""
echo "Done. Art files are in ${ART_DIR}/"
