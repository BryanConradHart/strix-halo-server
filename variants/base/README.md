# Strix Halo Server (Base)

The clean Strix Halo image. It includes the shared 128 GB Strix hardware configuration, Wi-Fi and Bluetooth support, Mesa Vulkan drivers, `clinfo`, `rocminfo`, and the tuned performance profile setup. It does not include workload-specific software or the Arcane Agent.

Image: `ghcr.io/bryanconradhart/strix-halo-server`

## Install

This image is not meant to be installed directly. It is the clean Strix platform that the other variants here build on — install one of those instead, each with its own installation customizer. If you do need to boot the base itself (for example to test a hardware configuration change), the root [installation instructions](../../README.md#install) apply with `ghcr.io/bryanconradhart/strix-halo-server` as the image.

## Wireless connectivity

Wi-Fi is managed by NetworkManager. To connect or change networks, list nearby networks and connect with a password prompt; NetworkManager retains the connection, so there is no setup script to rerun:

```bash
nmcli device wifi list
nmcli device wifi connect "NETWORK_NAME" --ask
```

Bluetooth support and device firmware are included, and `bluetooth.service` starts at boot. Use `bluetoothctl` to pair and connect Bluetooth devices.

## Running your own containers

The base image ships no workload services; deploy long-running containers as rootful Podman Quadlet files in `/etc/containers/systemd/`, which survives `bootc upgrade` and `bootc switch`. Quadlet services start at boot, are managed with `systemctl`, are restarted at boot by `podman-restart.service` (enabled in this image), and update themselves via `podman-auto-update.timer` when you set `AutoUpdate=registry`. Do not use docker-compose or podman-compose for deployed services. A minimal service looks like this:

```ini
# /etc/containers/systemd/hello.container
[Container]
Image=docker.io/library/nginx:alpine
PublishPort=8080:80

[Install]
WantedBy=multi-user.target
```

Then generate and start it:

```bash
sudo systemctl daemon-reload
sudo systemctl start hello.service
```

## Updates

After installation, upgrades are handled through bootc. Check the current image state and upgrade to the newest build:

```bash
sudo bootc status
sudo bootc upgrade --apply
```

To switch directly to a specific image tag:

```bash
sudo bootc switch --transport registry ghcr.io/bryanconradhart/strix-halo-server:vYYYY.MM.DD-HHMMSS-rRUN_NUMBER
sudo systemctl reboot
```

Each build publishes a `latest` tag and a versioned tag in the form `vYYYY.MM.DD-HHMMSS-rRUN_NUMBER`. See the [published image page](https://github.com/BryanConradHart/strix-halo-server/pkgs/container/strix-halo-server) for available tags.

The image health-checks each boot after an update and rolls back automatically if the update turns out to be broken — see [Automatic rollback after a failed update](../../README.md#automatic-rollback-after-a-failed-update). Automatic OS updates are opt-in; see [Automatic OS updates](../../README.md#automatic-os-updates-optional-off-by-default).
