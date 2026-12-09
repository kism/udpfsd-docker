# udpfsd-docker

Container for serving PS2 games over the network with [udpfsd](https://github.com/pcm720/udpfsd), bundled with [Neutrino](https://github.com/rickgaiser/neutrino) and built with [libchdr](https://github.com/rtissera/libchdr) for CHD support.

## Run

```yaml
services:
  udpfsd:
    image: ghcr.io/kism/udpfsd-docker:latest
    container_name: udpfsd
    network_mode: host # needed for discovery
    restart: unless-stopped
    environment:
      PS2_IP: "192.168.1.10" # written into Neutrino's config files
    volumes:
      - /path/to/games:/data/games:ro
      - /path/to/ART:/data/ART # writable, for download_art
      - nhddl:/data/nhddl # writable, the PS2 saves its settings here

volumes:
  nhddl:
```

udpfsd options are set with env vars, see the [udpfsd README](https://github.com/pcm720/udpfsd#configuration). The defaults here are `BIND=0.0.0.0:62967`, `RO=0` and `VERBOSE=0`, so open UDP 62966 (discovery) and 62967 (data) in your firewall.

To download cover art: `docker exec -it udpfsd download_art`. Art packs are from [Luden02/psx-ps2-opl-art-database](https://github.com/Luden02/psx-ps2-opl-art-database) or [OPL Manager](https://oplmanager.com/site/index.php?backups).

## Build

```sh
./build.sh [udpfsd=<tag>] [neutrino=<tag>] [libchdr=<version>]
```

GitHub Actions rebuilds `:latest` daily when an upstream project changes.
