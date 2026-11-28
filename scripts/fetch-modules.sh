#!/bin/sh
# Download BrightKB knowledge modules into $BRIGHTKB_MODULES_DIR.
# BRIGHTKB_MODULES is a space-separated list of "<url>[:<size_bytes>]" taken from
# https://brightkb.com/files/versions.json (the modules[] entries: url, size_bytes).
set -eu

MODULES_DIR="${BRIGHTKB_MODULES_DIR:-/data/modules}"
mkdir -p "$MODULES_DIR"

for spec in ${BRIGHTKB_MODULES:-}; do
    # "<url>:<size>" — the URL itself contains colons, so split on the LAST one.
    case "$spec" in
        *:[0-9]*) url="${spec%:*}"; want="${spec##*:}" ;;
        *)        url="$spec";       want="" ;;
    esac
    name="$(basename "${url%%\?*}")"
    dest="$MODULES_DIR/$name"
    if [ -f "$dest" ]; then
        echo "brightkb: $name already present, skipping"
        continue
    fi
    tmp="$dest.part"
    echo "brightkb: downloading $url -> $dest"
    if ! curl -fL --retry 3 --retry-delay 5 -o "$tmp" "$url"; then
        echo "brightkb: download failed for $url" >&2
        rm -f "$tmp"
        continue
    fi
    if [ -n "$want" ]; then
        got="$(wc -c < "$tmp" | tr -d ' ')"
        if [ "$got" != "$want" ]; then
            echo "brightkb: size mismatch for $name (got $got, expected $want); discarding" >&2
            rm -f "$tmp"
            continue
        fi
    fi
    mv "$tmp" "$dest"
    echo "brightkb: $name ready ($(wc -c < "$dest" | tr -d ' ') bytes)"
done
