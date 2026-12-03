#!/bin/sh

# OPENRGB_GUI is set to "true" by the GUI image only
if [ "${OPENRGB_GUI:-false}" = "true" ]; then
    set -- --gui "$@"
fi

exec /usr/app/openrgb \
    --server \
    --noautoconnect \
    --server-host "${OPENRGB_SERVER_HOST:-0.0.0.0}" \
    --server-port "${OPENRGB_SERVER_PORT:-6742}" \
    ${OPENRGB_INITIAL_PROFILE:+--profile "$OPENRGB_INITIAL_PROFILE"} \
    "$@"
