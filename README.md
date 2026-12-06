# janus-gateway Image

Container-Image für den [Janus WebRTC Server](https://github.com/meetecho/janus-gateway) (Meetecho), gebaut aus dem Quellcode auf Debian trixie. Gedacht als Medienserver für das Talk-Hochleistungs-Backend von Nextcloud.

- Janus-Version steht in `.github/workflows/build.yml` (`JANUS_VERSION`) und im Image-Tag
- Der Workflow baut jeden Samstag neu (frisches Debian, gleiche Janus-Version) und bei jeder Änderung an `Containerfile` oder Workflow
- Konfiguration liegt nicht im Image: `/usr/local/etc/janus` per Volume einbinden. Beispielkonfiguration liegt im Image und lässt sich mit `podman cp` herauskopieren
- Janus läuft als Benutzer `janus` (nicht root), Ports: `8188/tcp` (WebSocket-Transport), UDP-Bereich für Medien nach eigener Konfiguration (`rtp_port_range`)

## Lizenz

Janus steht unter GPL-3.0. Der Quellcode des gebauten Stands ist der Tag `JANUS_VERSION` in `github.com/meetecho/janus-gateway`, dieses Repository enthält nur das Containerfile und den Workflow.

## Image nutzen (Podman Quadlet)

```ini
[Container]
Image=ghcr.io/<github-benutzer>/janus-gateway:1.4.5
Volume=/var/opt/janus/etc:/usr/local/etc/janus:ro,Z
Exec=/usr/local/bin/janus --full-trickle
AutoUpdate=registry
```

Lokal bauen: `podman build -t localhost/janus-gateway:1.4.5 .` (hinter einer SSL-Inspection `--build-arg CA_FILE=<Pfad zur CA-Datei im Container>` und die Datei per `--volume` einhängen).
