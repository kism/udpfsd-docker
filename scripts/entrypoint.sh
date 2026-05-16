#!/bin/sh
set -e
if [ -n $FSROOT ]; then
    export FSROOT="/data"
fi
if [ -n "$PS2_IP" ]; then
    echo "Neutrino version: $(cat /data/neutrino/version.txt)"
    echo "Updating Neutrino config files with PS2 IP: $PS2_IP"
    grep -rl "ip=[0-9.]" /data/neutrino/config | while read -r f; do
        sed -i "s/ip=[0-9.]\+/ip=${PS2_IP}/g" "$f"
        echo "  Updated: $f"
    done
fi
exec /usr/local/bin/udpfsd "$@"
