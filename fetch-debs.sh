#!/bin/sh
# Downloads the OpenRGB and hidapi-hotplug .deb release assets from Codeberg that match the
# current image's Debian release and architecture into DEST_DIR.
#
# Usage: fetch-debs.sh OPENRGB_VERSION HIDAPI_HOTPLUG_VERSION DEST_DIR
set -eu

openrgb_version=$1
hidapi_hotplug_version=$2
dest=$3

arch=$(dpkg --print-architecture)
# shellcheck source=/dev/null
. /etc/os-release

regex_escape() {
    printf '%s' "$1" | sed 's/[.]/\\./g'
}

# Asset names embed the arch, Debian codename and (for OpenRGB) a commit hash, so the download
# URL is looked up from the release rather than built from the version
fetch() {
    repo=$1
    tag=$2
    pattern=$3
    url=$(curl -fsSL "https://codeberg.org/api/v1/repos/OpenRGB/$repo/releases/tags/$tag" \
        | grep -o "https://[^\"]*/$pattern" | head -n1)
    if [ -z "$url" ]; then
        echo "No $arch $VERSION_CODENAME .deb found in OpenRGB/$repo release $tag" >&2
        exit 1
    fi
    echo "Downloading $url"
    curl -fsSL -o "$dest/${url##*/}" "$url"
}

openrgb_re=$(regex_escape "$openrgb_version")
hidapi_re=$(regex_escape "$hidapi_hotplug_version")

mkdir -p "$dest"
fetch OpenRGB "release_$openrgb_version" \
    "openrgb_${openrgb_re}_${arch}_${VERSION_CODENAME}_[0-9a-f]*\.deb"
for lib in hidraw0 libusb0; do
    fetch hidapi-hotplug "hidapi-hotplug-$hidapi_hotplug_version" \
        "libhidapi-hotplug-${lib}_${hidapi_re}-[0-9]*_${VERSION_CODENAME}_${arch}\.deb"
done
