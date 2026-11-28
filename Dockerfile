# syntax=docker/dockerfile:1
FROM debian:bookworm-slim

# BrightKB server image: the official Linux binary plus a config that binds the
# OpenAI-compatible API to 0.0.0.0 so a hosted platform can route to it.
ARG BRIGHTKB_VERSION=0.5.4
# Published size, from versions.json -> program.platforms.linux.size_bytes.
# (The file's "signature" fields are Ed25519 signatures, not hashes we can check
# with sha512sum; BrightKB verifies its own binaries at runtime.)
ARG BRIGHTKB_SIZE=11277856

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --uid 1000 app

WORKDIR /opt/brightkb

# Pin the binary and check it against the published byte size.
RUN curl -fsSL -o brightkb "https://brightkb.com/files/BrightKB-linux.bin?v=${BRIGHTKB_VERSION}" \
 && test "$(wc -c < brightkb)" = "${BRIGHTKB_SIZE}" \
 && chmod 0755 brightkb

# config.md is read from the executable's folder. Only the bind address is
# baked here; the port comes from the platform's $PORT at start-up.
COPY config.md /opt/brightkb/config.md
COPY scripts/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY scripts/fetch-modules.sh /usr/local/bin/fetch-modules.sh
RUN chmod 0755 /usr/local/bin/entrypoint.sh /usr/local/bin/fetch-modules.sh \
 && mkdir -p /data/modules \
 && chown -R app:app /data /opt/brightkb

ENV BRIGHTKB_MODULES_DIR=/data/modules

# The container starts as root only long enough to take ownership of the mounted
# disk (a hosted platform mounts it root-owned); the entrypoint then drops to the
# unprivileged app user with setpriv before BrightKB runs.
EXPOSE 10000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
