# OpenRGB Docker Images

Dockerfiles for building docker images to run OpenRGB inside a container (such as on a NAS/TrueNAS SCALE Server, Unraid, etc.).

**Yes, I know it's ridiculous to have RGB on a NAS, but why not?  Life should be fun!  And it's a learning experience.**

## OpenRGB Project

Please see the [Warnings](https://gitlab.com/CalcProgrammer1/OpenRGB#warning), [Supported Devices](https://openrgb.org/devices.html), [SMBus Access](https://gitlab.com/CalcProgrammer1/OpenRGB/-/blob/master/Documentation/SMBusAccess.md), and other troubleshooting help on the offical OpenRGB project [website](https://openrgb.org/) and [GitLab](https://gitlab.com/CalcProgrammer1/OpenRGB) page.

## Images

Images are published to [DockerHub](https://hub.docker.com/r/swensorm/openrgb) and [GitHub](https://github.com/swensorm/openrgb-docker/pkgs/container/openrgb-docker).

Each image is built on the current Debian bases: 13 (`trixie`) and 12 (`bookworm`).  Tags without a release suffix (e.g. `openrgb-1.1-server`) use the most recent Debian base.  To stay on a specific Debian release, use the tags with a release suffix (e.g. `-bookworm`).

### Server

| Tag | Example | OpenRGB | Debian |
| --- | ------- | ------- | ------ |
| `openrgb-{openrgb-version}-server-{debian-version}` | `openrgb-1.1-server-13.8` | Fixed | Fixed |
| `openrgb-{openrgb-version}-server-{debian-release}` | `openrgb-1.1-server-trixie` | Fixed | Latest of release |
| `openrgb-server-{debian-release}` | `openrgb-server-trixie` | Latest | Latest of release |
| `openrgb-{openrgb-version}-server` | `openrgb-1.1-server` | Fixed | Latest Debian |
| `openrgb-server` | `openrgb-server` | Latest | Latest Debian |

### GUI

| Tag | Example | OpenRGB | jlesage/baseimage-gui |
| --- | ------- | ------- | --------------------- |
| `openrgb-{openrgb-version}-gui-{baseimage-gui-version}` | `openrgb-1.1-gui-debian-13-v4.15.3` | Fixed | Fixed |
| `openrgb-{openrgb-version}-gui-{debian-release}` | `openrgb-1.1-gui-trixie` | Fixed | Latest of release |
| `openrgb-gui-{debian-release}` | `openrgb-gui-trixie` | Latest | Latest of release |
| `openrgb-{openrgb-version}-gui` | `openrgb-1.1-gui` | Fixed | Latest Debian |
| `openrgb-gui` | `openrgb-gui` | Latest | Latest Debian |

The `openrgb-{openrgb-version}-{server|gui}` tags (e.g. `openrgb-1.1-gui`, or `openrgb-1.1-gui-trixie` for Debian 13) are recommended for most users: they stay on one OpenRGB release while still picking up base image updates (security fixes, etc.).  The `openrgb-server`/`openrgb-gui` tags stay on the latest of both OpenRGB and the base images, but may move to a new OpenRGB release with breaking changes, or a new Debian release.

### Dockerfiles

| Dockerfile        | Description |
| ----------------- | ----------- |
| Dockerfile.server | Based on the Debian slim image, only includes running a headless OpenRGB server.  Must forward port 6742 and be connected to from a separate OpenRGB GUI running on another machine.  Lighter weight than the GUI and can be used to load existing .orp files on a schedule with cron.  Runs as root by default; set `user` and `group_add` to run as a user/group that has access to the RGB devices you want to control. |
| Dockerfile.gui    | Based on jlesage/baseimage-gui includes the GUI version of OpenRGB and the server.  Supports forwarding port 5800 to access the OpenRGB GUI directly.  Can also still forward 6742 and access the server with a remote GUI.  Must also set the USER_ID and GROUP_ID values to a user/group that has access to the RGB devices you want to control (base image defaults to 1000) |

## Compose

GUI Image

```
services:
  openrgb:
    image: ghcr.io/swensorm/openrgb-docker:openrgb-1.1-gui # Or: swensorm/openrgb:openrgb-1.1-gui
    restart: unless-stopped
    environment:
      - TZ=America/Chicago
      # Choose a User/Group that has access on the host to all devices needing control
      - USER_ID=568
      - GROUP_ID=568
      # Add additional groups with host access to devices
      - SUB_GROUP_IDS=132
    ports:
      - 15800:5800
    devices:
      - /dev/i2c-0:/dev/i2c-0
      - /dev/hidraw0:/dev/hidraw0
    volumes:
      - /mnt/pool/openrgb:/config/xdg/config/OpenRGB
```

Server Image

```
services:
  openrgb:
    image: ghcr.io/swensorm/openrgb-docker:openrgb-1.1-server # Or: swensorm/openrgb:openrgb-1.1-server
    restart: unless-stopped
    # Choose a User/Group that has access on the host to all devices needing control
    user: 568:568
    # Add additional groups with host access to devices
    group_add:
      - "132"
    environment:
      - TZ=America/Chicago
    ports:
      - 6742:6742
    devices:
      - /dev/i2c-0:/dev/i2c-0
      - /dev/hidraw0:/dev/hidraw0
    volumes:
      - /mnt/pool/openrgb:/config/xdg/config/OpenRGB
```

## Environment Variables

| Variable | Default | Description |
| -------- | ------- | ----------- |
| `OPENRGB_SERVER_HOST` | `0.0.0.0` | Address the OpenRGB SDK server listens on.  OpenRGB defaults to `127.0.0.1`, so this is set to all interfaces to allow remote connections through the forwarded port. |
| `OPENRGB_SERVER_PORT` | `6742` | Port the OpenRGB SDK server listens on.  Update the container port mapping to match if changed. |
| `OPENRGB_INITIAL_PROFILE` | _(unset)_ | Path to an `.orp` profile to load on startup (e.g. `/config/xdg/config/OpenRGB/Off.orp`). |
| `TZ` | _(unset, UTC)_ | Time zone used for log timestamps (e.g. `America/Chicago`).  See the [list of tz database time zones](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones). |

The GUI image also supports all of the jlesage/baseimage-gui environment variables (such as `USER_ID`, `GROUP_ID`, `SUB_GROUP_IDS`, `TZ`, etc.).  See the base image [Public Environment Variables](https://github.com/jlesage/docker-baseimage-gui#public-environment-variables) for the full list.

## Building

The OpenRGB, hidapi-hotplug and base image versions are set as `ARG` defaults at the top of each Dockerfile, so no build arguments are required.  The build downloads the official OpenRGB `.deb` package and the [hidapi-hotplug](https://codeberg.org/OpenRGB/hidapi-hotplug) packages it depends on from the OpenRGB [Codeberg releases](https://codeberg.org/OpenRGB/OpenRGB/releases) (via [fetch-debs.sh](https://github.com/swensorm/openrgb-docker/blob/main/fetch-debs.sh)), matching the image's Debian release and architecture, and installs them into the runtime image.

Examples:
```sh
docker build -t openrgb:server -f Dockerfile.server .
```
```sh
docker build -t openrgb:gui -f Dockerfile.gui .
```

The defaults can be overridden with build arguments, e.g. `--build-arg="OPENRGB_VERSION=1.0"`.

Both Dockerfiles default to building on trixie.  To build on bookworm, set `DEBIAN_RELEASE` (it selects one of the `base-{release}` stages, whose pinned base image versions are kept up to date by Renovate):
```sh
docker build -t openrgb:server-bookworm --build-arg="DEBIAN_RELEASE=bookworm" -f Dockerfile.server .
```

## Devices

While I don't recommend running the container with "Privileged Mode" all the time, it can be VERY useful when starting out just to find what devices you need.

If you know your specific devices you want to control, they can be passed through individually to the container.  RGB RAM will usually be on the i2c bus with devices like `/dev/i2c-0`, `/dev/i2c-1`, etc.  USB Devices will be mounted on the hid bus and create a raw interface such as `/dev/hidraw0`.

On the host device `modprobe i2c-dev` will need to be run on system init along with the specific manufacturer driver.  See the OpenRGB [SMBus Access](https://gitlab.com/CalcProgrammer1/OpenRGB/-/blob/master/Documentation/SMBusAccess.md#linux) docs for futher details.  TrueNAS has Init/Shutdown Scripts in the System->Advanced settings where they can be added as POSTINIT commands (e.g. `modprobe i2c-dev && modprobe i2c-i801`).
* Intel
  * `modprobe i2c-i801`
* AMD
  * `modprobe i2c-piix4`
* Nuvoton
  * `modprobe i2c-nct6793`

## Access

The user running inside the container is required to have access to the RGB devices you want to control.  ACLs do not pass through to containers so the owner or group rights will need to match both on the host machine and inside the container.  i2c devices, at least on TrueNAS, have a group of 132.  hidraw devices are owned by root unless you want to create udev rules through the TrueNAS CLI Sysctl tunables to change them on device load.

For the GUI image set `USER_ID`, `GROUP_ID` and `SUB_GROUP_IDS`.  For the Server image set `user` and `group_add` (see the [Compose](#compose) examples).

If you are unable to use a user/groups that have access to all of the devices you want to control then the container will need to be run as root.

## ⛔ WARNING

Running any container with Privleged Mode On AND User/Group set to root (0) is the same as running the container bare metal on the host and gives it full access to your system.  I **strongly** suggest doing one or the other only, or neither if possible!

## RGB Profiles

After configuring OpenRGB profiles through the GUI the files can be saved as `.orp` and loaded on demand inside either container image (GUI or Server).  Map a volume from the host to the OpenRGB config folder so they are persisted across restarts and available to the container.  Both images use `/config/xdg/config/OpenRGB` (older Server images used `/root/.config/OpenRGB`).  When running as a non-root user, the host folder must be writable by that user.
```
volumes:
  - /apps/openrgb:/config/xdg/config/OpenRGB
```

The profiles can then be loaded running docker exec commands.  The name of the container is required.  On a TrueNAS server running as a custom app named "openrgb", the container would be named `ix-openrgb-openrgb-1`.  Run `docker ps` on the host to find all running container names.

```
docker exec ix-openrgb-openrgb-1 openrgb --profile /config/xdg/config/OpenRGB/Off.orp
```
