# Copyright (C) 2026 Encrostack
# Licensed under the GNU General Public License v3.0, see LICENSE.
# This file only builds Janus (Meetecho) unmodified from the upstream tag; the copyright
# notices of the Janus authors stay untouched in the upstream source.

# ---- Stage 1: build Janus from source -------------------------------------------------
FROM docker.io/library/debian:trixie-slim AS build
ARG JANUS_VERSION=v1.4.5
ARG CA_FILE=/etc/ssl/certs/ca-certificates.crt
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates git build-essential automake autoconf libtool pkg-config gengetopt \
      libglib2.0-dev libjansson-dev libssl-dev libsrtp2-dev libnice-dev libconfig-dev \
      libwebsockets-dev libusrsctp-dev libopus-dev libogg-dev libcurl4-openssl-dev \
      libmicrohttpd-dev libsofia-sip-ua-dev liblua5.3-dev \
 && rm -rf /var/lib/apt/lists/*

RUN GIT_SSL_CAINFO="$CA_FILE" git clone --depth 1 --branch "$JANUS_VERSION" \
      https://github.com/meetecho/janus-gateway.git /src \
 && cd /src && sh autogen.sh \
 && ./configure --prefix=/usr/local \
      --disable-rabbitmq --disable-mqtt --disable-nanomsg --disable-unix-sockets \
 && make -j"$(nproc)" && make install && make configs \
 && mkdir -p /usr/share/doc/janus-gateway \
 && cp COPYING README.md /usr/share/doc/janus-gateway/ \
 && printf 'Janus WebRTC Server, built unmodified from https://github.com/meetecho/janus-gateway\nTag: %s\nCommit: %s\nLicense: see COPYING\n' "$JANUS_VERSION" "$(git rev-parse HEAD)" > /usr/share/doc/janus-gateway/SOURCE \
 && cd / && rm -rf /src

# Work out which Debian packages provide the shared libraries Janus and its plugins need.
RUN find /usr/local/bin /usr/local/lib/janus -type f \( -name janus -o -name '*.so*' \) \
      -exec ldd {} + 2>/dev/null \
    | awk '$3 ~ /^\// {print $3}' | sort -u \
    | xargs -r readlink -f | xargs -r dpkg -S 2>/dev/null \
    | cut -d: -f1 | sort -u > /runtime-packages.txt

# ---- Stage 2: runtime image, no compiler and no -dev packages ------------------------
FROM docker.io/library/debian:trixie-slim
ENV DEBIAN_FRONTEND=noninteractive

COPY --from=build /runtime-packages.txt /tmp/runtime-packages.txt
COPY --from=build /usr/local /usr/local
COPY --from=build /usr/share/doc/janus-gateway /usr/share/doc/janus-gateway

# Install the runtime libraries, then fail the build if Janus or a plugin is missing one.
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates $(cat /tmp/runtime-packages.txt) \
 && rm -rf /var/lib/apt/lists/* /tmp/runtime-packages.txt \
 && ldconfig \
 && /usr/local/bin/janus --version >/dev/null \
 && ! find /usr/local/bin /usr/local/lib/janus -type f \( -name janus -o -name '*.so*' \) \
      -exec ldd {} + 2>&1 | grep 'not found'

RUN useradd --system --no-create-home --shell /usr/sbin/nologin janus
USER janus
EXPOSE 8188/tcp 20000-20100/udp
CMD ["/usr/local/bin/janus"]
