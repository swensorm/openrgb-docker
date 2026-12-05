#!/usr/bin/env bash
# Reads the versions declared as ARG defaults in the Dockerfiles (the values Renovate keeps
# up to date) and writes them as key=value pairs to $GITHUB_OUTPUT, or stdout when run locally.
set -euo pipefail

cd "$(dirname "$0")/../.."

arg_line() {
    grep -E "^ARG $2=" "$1" || true
}

# Prints the ARG default without any pinned @sha256 digest
arg_value() {
    arg_line "$1" "$2" | sed -E "s/^ARG $2=([^@[:space:]]+).*/\1/"
}

for name in OPENRGB_VERSION HIDAPI_HOTPLUG_VERSION; do
    if [ "$(arg_line Dockerfile.server "$name")" != "$(arg_line Dockerfile.gui "$name")" ]; then
        echo "::error::ARG $name must have the same default in Dockerfile.server and Dockerfile.gui" >&2
        exit 1
    fi
done

openrgb=$(arg_value Dockerfile.server OPENRGB_VERSION)
debian=$(arg_value Dockerfile.server DEBIAN_BASE_VERSION | sed 's/-slim$//')
gui_base=$(arg_value Dockerfile.gui GUI_BASE_VERSION)

if [ -z "$openrgb" ] || [ -z "$debian" ] || [ -z "$gui_base" ]; then
    echo "::error::Could not read OPENRGB_VERSION, DEBIAN_BASE_VERSION and GUI_BASE_VERSION defaults from the Dockerfiles" >&2
    exit 1
fi

{
    echo "openrgb=$openrgb"
    echo "debian=$debian"
    echo "gui_base=$gui_base"
} | tee -a "${GITHUB_OUTPUT:-/dev/null}"
