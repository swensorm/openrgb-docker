#!/bin/bash
set -euo pipefail

OPENRGB_ARGS=(
    --server
    --noautoconnect
    --server-host "${OPENRGB_SERVER_HOST:-0.0.0.0}"
    --server-port "${OPENRGB_SERVER_PORT:-6742}"
)

if [ "${OPENRGB_GUI:-false}" = "true" ]; then
    OPENRGB_ARGS+=(--gui)
fi

if [[ -n "${OPENRGB_INITIAL_PROFILE:-}" ]]; then
    OPENRGB_ARGS+=(--profile "$OPENRGB_INITIAL_PROFILE")
fi

exec /usr/bin/openrgb "${OPENRGB_ARGS[@]}" "$@"
