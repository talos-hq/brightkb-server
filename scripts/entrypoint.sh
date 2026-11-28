#!/bin/sh
# Start the BrightKB server on the port the platform gives us ($PORT), with the
# knowledge modules on the persistent disk at $BRIGHTKB_MODULES_DIR.
set -eu

MODULES_DIR="${BRIGHTKB_MODULES_DIR:-/data/modules}"
WEB_PORT="${WEB_PORT:-8080}"
API_PORT="${PORT:-10000}"

# A hosted platform mounts the disk root-owned. Take ownership, do any download
# as root, then drop to the unprivileged app user before BrightKB runs.
if [ "$(id -u)" = "0" ]; then
    ROOT_AT_START=1
    DROP="setpriv --reuid=1000 --regid=1000 --clear-groups"
else
    ROOT_AT_START=0
    DROP=""
fi
mkdir -p "$MODULES_DIR"
[ "$ROOT_AT_START" = "1" ] && chown -R app:app /data

# First-boot module download: only when the disk holds no .ikm yet. Modules are
# ~140-210 MB each and the search index is built beside them, so this happens once.
if [ "${BRIGHTKB_FETCH_MODULES:-1}" = "1" ] && [ -z "$(ls -A "$MODULES_DIR" 2>/dev/null)" ] && [ -n "${BRIGHTKB_MODULES:-}" ]; then
    /usr/local/bin/fetch-modules.sh || echo "module download failed; starting with whatever is on disk" >&2
fi

[ "$ROOT_AT_START" = "1" ] && chown -R app:app /data

set -- --serve --no-open --no-update-check --modules "$MODULES_DIR" \
       --api-port "$API_PORT" --web-port "$WEB_PORT"

# BrightKB's terms of use must be accepted once per installation. That is the
# operator's decision, not the image's: set BRIGHTKB_ACCEPT_TERMS=1 only after
# reading the terms (https://brightkb.com; Settings > Disclaimers in the web UI).
if [ "${BRIGHTKB_ACCEPT_TERMS:-0}" = "1" ]; then
    set -- "$@" --accept-terms
fi

echo "brightkb: modules=$MODULES_DIR api=0.0.0.0:$API_PORT web=0.0.0.0:$WEB_PORT terms_accepted=${BRIGHTKB_ACCEPT_TERMS:-0}"
exec $DROP /opt/brightkb/brightkb "$@"
