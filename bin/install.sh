#!/bin/sh
set -eu
PLUGIN_DIR="${OC_PLUGIN_DIR:-$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)}"
. "$PLUGIN_DIR/bin/common.sh"
# 256 MB of memory: a warning, and yes or no. After an update a "no" has turned the plugin off: that is not an error.
if ! oc_low_memory "${1:-}"; then
    [ "${1:-}" = --update ] && exit 0
    exit 1
fi
# Other side (SoC / SBC), mDNS, API Server and Mode Monitor: asks, and installs only what is missing. Never fatal.
sh "$PLUGIN_DIR/scripts/oc-peer.sh" soc "${1:-}" || true
oc_setup
exit 0
