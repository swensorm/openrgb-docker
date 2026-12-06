#!/usr/bin/env bash
# Reads the versions declared as ARG defaults in the Dockerfiles (the values Renovate keeps
# up to date) and writes them as key=value pairs to $GITHUB_OUTPUT, or stdout when run locally:
#   openrgb              OpenRGB version
#   default_release      Debian release built when DEBIAN_RELEASE isn't overridden
#   releases             JSON array of the Debian releases (base-<release> stages) to build
#   <variant>_<release>  Base image version, e.g. server_trixie=13.8, gui_trixie=debian-13-v4.15.3
set -euo pipefail

cd "$(dirname "$0")/../.."

variants=(server gui)

error() {
    echo "::error::$*" >&2
    exit 1
}

arg_line() {
    grep -E "^ARG $2=" "Dockerfile.$1" || true
}

# Prints the ARG default without any pinned @sha256 digest
arg_value() {
    arg_line "$1" "$2" | sed -E "s/^ARG $2=([^@[:space:]]+).*/\1/"
}

# Prints "<release> <ARG name>" for each `FROM <image>:${ARG} AS base-<release>` stage
base_stages() {
    sed -nE 's/^FROM [^:[:space:]]+:\$\{([A-Z0-9_]+)\} AS base-([a-z0-9]+)$/\2 \1/p' "Dockerfile.$1"
}

for name in DEBIAN_RELEASE OPENRGB_VERSION HIDAPI_HOTPLUG_VERSION; do
    if [ "$(arg_line server "$name")" != "$(arg_line gui "$name")" ]; then
        error "ARG $name must have the same default in Dockerfile.server and Dockerfile.gui"
    fi
done

releases=$(base_stages server | cut -d' ' -f1)
if [ -z "$releases" ] || [ "$releases" != "$(base_stages gui | cut -d' ' -f1)" ]; then
    error "Dockerfile.server and Dockerfile.gui must define the same base-<release> stages"
fi

openrgb=$(arg_value server OPENRGB_VERSION)
default_release=$(arg_value server DEBIAN_RELEASE)
if [ -z "$openrgb" ]; then
    error "Could not read the OPENRGB_VERSION default from the Dockerfiles"
fi
if ! grep -qx "$default_release" <<<"$releases"; then
    error "ARG DEBIAN_RELEASE default '$default_release' has no matching base-<release> stage"
fi

mapfile -t release_list <<<"$releases"
printf -v releases_json '"%s",' "${release_list[@]}"
releases_json=${releases_json%,}

{
    echo "openrgb=$openrgb"
    echo "default_release=$default_release"
    echo "releases=[$releases_json]"
    for variant in "${variants[@]}"; do
        while read -r release arg; do
            version=$(arg_value "$variant" "$arg" | sed 's/-slim$//')
            [ -n "$version" ] || error "Could not read the ARG $arg default from Dockerfile.$variant"
            echo "${variant}_${release}=$version"
        done < <(base_stages "$variant")
    done
} | tee -a "${GITHUB_OUTPUT:-/dev/null}"
