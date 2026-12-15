# Strix Halo Server (Lemonade)

This image packages [Lemonade Server](https://lemonade-server.ai/), an upstream local AI server providing APIs for chat, coding, speech, image generation, and embeddings. It uses the AMD GPU devices and publishes the API on TCP port `13305`.

Image: `ghcr.io/bryanconradhart/strix-halo-server-lemonade`

## Install

Use the [installation customizer](https://bryanconradhart.github.io/strix-halo-server/install/lemonade.html): the paved path onto this image. It generates the install script and files that carry your host-specific configuration, and it supports both fresh bare-metal installs and `bootc switch` onto a machine already running any bootc image.

## Customization

The server runs with no customization, but leaving it without an API key means the API is **unauthenticated**. That is fine while only this machine (or a local reverse proxy) reaches it; set a key before publishing the port beyond loopback. When no key is configured, a short reminder appears at login.

The [installation customizer](https://bryanconradhart.github.io/strix-halo-server/install/lemonade.html) builds the files for the common scenarios — supplying your own API key in a root-only env file, publishing the API on a different port, keeping models on a host directory or external drive, and extra volume mounts.

To customize beyond the customizer's scenarios, write drop-ins by hand following the [customization guide](../../README.md#customizing-services-with-quadlet-drop-ins) — merge rules, list resets, and env-file handling are covered there. Never copy the whole shipped unit into `/etc` to edit it: the copy blocks all future updates to the service.

If you would rather the customization live in the image itself, so every host is configured identically and nothing is reapplied per machine, build your own image on top of this one and bake it in; see [Customizing by extending an image](../../README.md#customizing-by-extending-an-image). That is the better choice when you have a registry you control.

To change the configuration later, regenerate the bundle and run its `apply.sh` again; it backs up any file it replaces (timestamped `.bak`) and keeps anything outside the bundle untouched. Keep those backups private because they contain the API key.

## API key

The API key lands in `/etc/lemonade/server-user.env` with root-only access and is not included in the image. Clients connect to `http://<host>:13305` and provide the key as their API key. If you replace the key, update clients to use it. Model and server data persist across operating-system updates.

## Updates

For updating the OS image, pinning a build, automatic OS updates, and rollback, see [Updates](../../README.md#updates). The shipped server container follows the upstream stable image and is updated by Podman's automatic update service. This image's service unit follows the official [Lemonade container installation guide](https://lemonade-server.ai/docs/guide/install/docker/); consult the [Lemonade Server documentation](https://lemonade-server.ai/docs/) for API use and model setup. See the [published image page](https://github.com/BryanConradHart/strix-halo-server/pkgs/container/strix-halo-server-lemonade) for available tags.
