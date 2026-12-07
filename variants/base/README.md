# Strix Halo Server (Base)

The clean Strix Halo image. It includes the shared 128 GB Strix hardware configuration, Wi-Fi and Bluetooth support, Mesa Vulkan drivers, `clinfo`, `rocminfo`, and the tuned performance profile setup. It does not include workload-specific software or the Arcane Agent.

Image: `ghcr.io/bryanconradhart/strix-halo-server`

## Install

This image is not meant to be installed directly. It is the clean Strix platform that the other variants here build on — install one of those instead, each with its own installation customizer. If you do need to boot the base itself (for example to test a hardware configuration change), the [manual install commands](../../README.md#manual-install) apply with `ghcr.io/bryanconradhart/strix-halo-server` as the image.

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

## Customizing by extending this image

This image exists to be extended. Point a [BlueBuild](https://blue-build.org/) recipe at it to get the Strix hardware configuration as a blank slate for your own image — packages, files, units, and services are baked in, so every install arrives already configured; see [Customizing by extending an image](../../README.md#customizing-by-extending-an-image) in the root README. The variants in this repository are working examples of exactly that.

## Updates

For updating the OS image, pinning a build, automatic OS updates, and rollback, see [Updates](../../README.md#updates). Each build publishes a `latest` tag and a versioned tag in the form `vYYYY.MM.DD-HHMMSS-rRUN_NUMBER`; see the [published image page](https://github.com/BryanConradHart/strix-halo-server/pkgs/container/strix-halo-server) for available tags.
