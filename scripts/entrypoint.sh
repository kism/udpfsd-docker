#!/bin/sh
set -e

# Default values for environment variables
export FSROOT="${FSROOT:-/data}"
export BIND="${BIND:-0.0.0.0:62967}"
export RO="${RO:-0}"
export VERBOSE="${VERBOSE:-0}"

# Logic for setting up neutrino config
if [ -n "$PS2_IP" ]; then
    echo "Neutrino version: $(cat /data/neutrino/version.txt)"
    echo "Updating Neutrino config files with PS2 IP: $PS2_IP"
    grep -rl "ip=[0-9.]" /data/neutrino/config | while read -r f; do
        sed -i "s/ip=[0-9.]\+/ip=${PS2_IP}/g" "$f"
        echo "  Updated: $f"
    done
fi
exec /usr/local/bin/udpfsd "$@"
