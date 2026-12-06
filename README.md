# janus-gateway image

Container image for the [Janus WebRTC Server](https://github.com/meetecho/janus-gateway) (Meetecho), built from source on Debian trixie. Intended as the media server for the Nextcloud Talk high-performance backend (together with `nextcloud-spreed-signaling`).

Image: `ghcr.io/encrostack/janus-gateway`

> **Unofficial community image.** This project is not affiliated with, endorsed by or supported by Meetecho. Janus is developed by Meetecho at [meetecho/janus-gateway](https://github.com/meetecho/janus-gateway). Report problems with Janus itself there, problems with this image here.

## What is in the image

- Janus built from the upstream tag set in `.github/workflows/build.yml` (`JANUS_VERSION`), installed to `/usr/local`
- Sample configuration in `/usr/local/etc/janus` (from `make configs`). Mount your own configuration over it
- Runs as the unprivileged user `janus`, default command `/usr/local/bin/janus`
- Exposed ports: `8188/tcp` (WebSocket transport) and the UDP media range you configure with `rtp_port_range`
- Disabled at build time: RabbitMQ, MQTT, nanomsg and Unix socket transports. Data channels are enabled (`libusrsctp`)

## Tags and rebuilds

- A tag such as `1.4.5` is the upstream Janus version. There is no `latest` tag on purpose, so a major version never changes by accident
- The workflow rebuilds the same tag every Saturday at 03:17 UTC with `--no-cache` and a fresh base image, so the tag picks up Debian security updates. The tag is therefore mutable: pull it regularly (for example Podman `AutoUpdate=registry`)
- To move to a new Janus release, change `JANUS_VERSION` in `.github/workflows/build.yml` and push. The push starts a build for the new tag

## Usage (Podman Quadlet)

```ini
[Container]
Image=ghcr.io/encrostack/janus-gateway:1.4.5
Volume=/var/opt/janus/etc:/usr/local/etc/janus:ro,Z
Exec=/usr/local/bin/janus --full-trickle
AutoUpdate=registry
```

Copy the sample configuration out of the image before the first start (an empty bind mount would hide it):

```bash
podman create --name janus-tmp ghcr.io/encrostack/janus-gateway:1.4.5
podman cp janus-tmp:/usr/local/etc/janus/. /var/opt/janus/etc/
podman rm janus-tmp
```

Typical settings for Talk in `janus.jcfg`: `media { rtp_port_range = "20000-20100" }`, and in `nat` a `stun_server` plus `nat_1_1_mapping` set to the public IP of the host. Publish the same UDP range on the container. The WebSocket transport (`janus.transport.websockets.jcfg`) is what the signaling server connects to (`ws://janus:8188/`).

## Building locally

```bash
podman build -t localhost/janus-gateway:1.4.5 .
```

Behind a TLS-inspecting proxy, mount your CA bundle and point the build at it:

```bash
podman build -t localhost/janus-gateway:1.4.5 \
  --build-arg CA_FILE=/ca/ca-certificates.crt \
  --volume /path/to/ca-certificates.crt:/ca/ca-certificates.crt:ro .
```

## Notes about this repository

- The repository uses the SHA-256 object format. `actions/checkout` cannot fetch from such a repository, so the workflow clones it with `git clone --depth 1` instead. A private repository would need a token for that step
- GitHub disables scheduled workflows in public repositories after about 60 days without repository activity. Start the workflow manually (`workflow_dispatch`) if that happens

## License

Janus is licensed under GPL-3.0. The source of the built version is the upstream tag named in `JANUS_VERSION` at `github.com/meetecho/janus-gateway`. This repository contains only the `Containerfile` and the workflow and is licensed under GPL-3.0 as well (see `LICENSE`). Janus is built unmodified from the upstream tag. The image contains the Janus license text and a note on the exact upstream tag and commit in `/usr/share/doc/janus-gateway/` (`COPYING`, `README.md`, `SOURCE`).
