#!/usr/bin/env bash
# Smoke tests a built OpenRGB image: checks the OpenRGB version (and optionally the Debian
# release), starts the container and waits for the SDK server (and, for the GUI image, the
# web UI) to respond.
#
# Usage: tests/smoke-test.sh IMAGE server|gui EXPECTED_OPENRGB_VERSION [EXPECTED_DEBIAN_RELEASE]
set -euo pipefail

image=$1
variant=$2
expected_version=$3
expected_release=${4:-}
timeout=${SMOKE_TEST_TIMEOUT:-120}
container="openrgb-smoke-${variant}-$$"
script_dir=$(cd "$(dirname "$0")" && pwd)

trap 'docker rm -f "$container" >/dev/null 2>&1 || true' EXIT

fail() {
    echo "::error::$*"
    echo "----- container logs -----"
    docker logs "$container" 2>&1 || true
    exit 1
}

echo "Checking OpenRGB version is $expected_version"
version_output=$(docker run --rm --entrypoint /usr/bin/openrgb "$image" --version 2>&1) || {
    echo "$version_output"
    echo "::error::openrgb --version failed"
    exit 1
}
echo "$version_output"
if ! grep -qE "OpenRGB ${expected_version//./\\.}([^0-9.]|$)" <<<"$version_output"; then
    echo "::error::Expected OpenRGB $expected_version"
    exit 1
fi

if [ -n "$expected_release" ]; then
    release=$(docker run --rm --entrypoint /bin/sh "$image" -c '. /etc/os-release && echo "$VERSION_CODENAME"')
    echo "Debian release: $release"
    if [ "$release" != "$expected_release" ]; then
        echo "::error::Expected Debian $expected_release"
        exit 1
    fi
fi

echo "Starting $variant container"
docker run -d --name "$container" "$image" >/dev/null
container_ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$container")

sdk_ready=false
web_ready=false
[ "$variant" = "gui" ] || web_ready=true

for ((elapsed = 0; elapsed < timeout; elapsed += 2)); do
    if [ "$(docker inspect -f '{{.State.Running}}' "$container")" != "true" ]; then
        fail "Container exited before becoming ready"
    fi

    if ! $sdk_ready && python3 "$script_dir/sdk_check.py" "$container_ip" 6742 2>/dev/null; then
        sdk_ready=true
    fi

    if ! $web_ready && curl -fs -o /dev/null "http://$container_ip:5800/"; then
        echo "Web UI responded on port 5800"
        web_ready=true
    fi

    if $sdk_ready && $web_ready; then
        echo "Smoke test passed for $image"
        exit 0
    fi

    sleep 2
done

fail "Timed out after ${timeout}s waiting for $variant container (SDK ready: $sdk_ready, web UI ready: $web_ready)"
