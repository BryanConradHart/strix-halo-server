# Strix Halo Server (Lemonade)

This image packages [Lemonade Server](https://lemonade-server.ai/), an upstream local AI server providing APIs for chat, coding, speech, image generation, and embeddings. It uses the AMD GPU devices and publishes the API on TCP port `13305`.

Image: `ghcr.io/bryanconradhart/strix-halo-server-lemonade`

An optional Docker image, `ghcr.io/bryanconradhart/lemonade-server-halo`, runs Lemonade with [container backends](#container-backends) through the host's Podman socket. It is published by CI and is separate from the bootc OS image above.

## Install

Use the [installation customizer](https://bryanconradhart.github.io/strix-halo-server/install/lemonade.html): the paved path onto this image. It generates the install script and files that carry your host-specific configuration, and it supports both fresh bare-metal installs and `bootc switch` onto a machine already running any bootc image.

## Customization

The server runs with no customization, but leaving it without an API key means the API is **unauthenticated**. That is fine while only this machine (or a local reverse proxy) reaches it; set a key before publishing the port beyond loopback. When no key is configured, a short reminder appears at login.

The [installation customizer](https://bryanconradhart.github.io/strix-halo-server/install/lemonade.html) builds the files for the common scenarios — supplying your own API key in a root-only env file, publishing the API on a different port, keeping models on a host directory or external drive, and extra volume mounts.

To customize beyond the customizer's scenarios, write drop-ins by hand following the [customization guide](../../README.md#customizing-services-with-quadlet-drop-ins) — merge rules, list resets, and env-file handling are covered there. Never copy the whole shipped unit into `/etc` to edit it: the copy blocks all future updates to the service.

If you would rather the customization live in the image itself, so every host is configured identically and nothing is reapplied per machine, build your own image on top of this one and bake it in; see [Customizing by extending an image](../../README.md#customizing-by-extending-an-image). That is the better choice when you have a registry you control.

To change the configuration later, regenerate the bundle and run its `apply.sh` again; it backs up any file it replaces (timestamped `.bak`) and keeps anything outside the bundle untouched. Keep those backups private because they contain the API key.

## Container backends

Lemonade's container backends run through a Podman socket on the **host**, not a runtime inside the server container. The shipped Quadlet unit does not enable them; these steps are for running the [custom Docker image](https://github.com/BryanConradHart/strix-halo-server/pkgs/container/lemonade-server-halo) yourself (for example with `podman-compose`) with container backends enabled. This is a separate package from the bootc OS image (`strix-halo-server-lemonade`) linked elsewhere in this README. The setup uses the host user's **rootless** Podman, matching the upstream container-backends guide. To enable them:

1. On the host, enable the user's rootless Podman socket. This needs lingering so the user manager (and its `podman.socket`) runs at boot without a login, and a subuid/subgid range so rootless Podman can map users. As the host user (or with `sudo` for the system-wide parts):

   ```bash
   # Lingering + subuid/subgid (skip if your user already has them; the
   # Arcane and Pangolin variants bake these in for `core`).
   sudo loginctl enable-linger "$USER"
   grep -q "^$USER:" /etc/subuid || echo "$USER:100000:65536" | sudo tee -a /etc/subuid
   grep -q "^$USER:" /etc/subgid || echo "$USER:100000:65536" | sudo tee -a /etc/subgid

   # Start the user Podman socket now and at every boot.
   systemctl --user enable --now podman.socket
   podman info --format '{{.Host.Security.Rootless}} {{.Host.OCIRuntime.Name}}'
   ```

   The expected result is `true crun`. Rootless backends must run under crun: under runc the backend container cannot keep the `render` group and silently falls back to the CPU with no error. The host's rootless Podman must be able to open the GPU devices (`/dev/kfd`, `/dev/dri/*`) and use the netavark network backend; if you plan to run GPU (ROCm) backends on an SELinux-enforcing host, also run `sudo setsebool -P container_use_devices 1` so backend containers can map the GPU. See the [upstream container-backends guide](https://lemonade-server.ai/docs/guide/configuration/container-backends/) for details.

2. Prepare a host state directory and the models directory. The host's Podman resolves mount paths on the host, so these must exist at the same absolute path inside and outside the container, and be owned by the user running the container. The state directory holds lemond's `HOME` and runtime files; the models directory holds downloads. Replace `$USER`/the UID with your host user (the examples use `/var/home/core`, UID 1000):

   ```bash
   state="$HOME/lemonade"
   mkdir -p "$state/run" "$state/huggingface"
   chmod 700 "$state" "$state/run"
   state="$(realpath "$state")"
   ```

   Use that same absolute path (for example `/var/home/core/lemonade`) inside and outside the container in the next step.

3. When starting the server container, give it the socket, host networking, the state directory, and the models directory at the same path inside and out. Run it as the **same host user** that owns the rootless Podman socket, and point `HOME`/`XDG_RUNTIME_DIR` at the state directory so lemond can write its files. The snippet below is a compose file; the same setup can be expressed as a Quadlet `.compose` unit (preferred on these images, and it keeps `AutoUpdate=registry` working), or run with [`podman-compose`](https://github.com/containers/podman-compose):

   ```yaml
   services:
     lemonade-server:
       image: ghcr.io/bryanconradhart/lemonade-server-halo:latest
       container_name: lemonade-server
       restart: always
       network_mode: host
       user: "<uid>:<gid>"                        # your host user, e.g. 1000:1000
       group_add:
         - "<GID of render>"                      # output of: getent group render | cut -d: -f3
         - "39"                                    # video GID on Fedora CoreOS
       devices:
         - /dev/kfd:/dev/kfd
         - /dev/dri:/dev/dri
       volumes:
         - /run/user/<uid>/podman/podman.sock:/run/host-podman/podman.sock
         - /var/home/<user>/lemonade:/var/home/<user>/lemonade:z
       environment:
         - HOME=/var/home/<user>/lemonade
         - XDG_RUNTIME_DIR=/var/home/<user>/lemonade/run
         - CONTAINER_HOST=unix:///run/host-podman/podman.sock
         - LEMONADE_DEFAULTS_PATH=/etc/lemonade/defaults.json
         - HF_HOME=/var/home/<user>/lemonade/huggingface
   ```

   Replace `<uid>`/`<gid>`/`<user>` with your host user's values. The state directory (`/var/home/<user>/lemonade`) is mounted at the same path inside and out and is lemond's `HOME`, so its cache (`$HOME/.cache/lemonade`), config (`$HOME/.config/lemonade`), downloaded backend binaries, and models (`HF_HOME` points at its `huggingface` subdirectory) all live under it and persist across container recreation — no named volumes are needed. `XDG_RUNTIME_DIR` points at the state directory's `run` subdirectory. Because this deployment uses host networking, the API is at `http://<host>:13305` with no port mapping, and lemond reaches rootless backends through their published loopback port. `HF_HOME` and `LEMONADE_DEFAULTS_PATH` are set here (or in the `env_file`) rather than baked into the image, so the custom image behaves identically to the upstream base.

   > The image's own `/opt/lemonade` cache and config directories are owned by UID 10001 and are not used here: setting `HOME` to the host state directory makes lemond resolve every directory under it instead, which is also what lets the container run as your host user rather than UID 10001.

   Verify with `podman exec lemonade-server podman-remote info` (as the host user); backend containers then appear in `podman ps --filter label=ai.lemonade`.

   On SELinux-enforcing hosts, the state directory mount above carries `:z`, which gives it the shared container label both the Lemonade container and the host-launched backend containers need. The rootless socket mount is owned by your user, so no extra labeling is needed for it.

> **Security note:** access to the Podman socket permits arbitrary container operations as the host user. Only grant it to a trusted Lemonade container, and never expose the socket over unauthenticated TCP.

## API key

The API key lands in `/etc/lemonade/server-user.env` with root-only access and is not included in the image. Clients connect to `http://<host>:13305` and provide the key as their API key. If you replace the key, update clients to use it. Model and server data persist across operating-system updates.

## Updates

For updating the OS image, pinning a build, automatic OS updates, and rollback, see [Updates](../../README.md#updates). The shipped server container follows the upstream stable image and is updated by Podman's automatic update service; if you run the custom image yourself (see [Container backends](#container-backends)), update it yourself — see its [published image page](https://github.com/BryanConradHart/strix-halo-server/pkgs/container/lemonade-server-halo) for available tags, including an immutable per-build tag for repeatable deployments. This image's service unit follows the official [Lemonade container installation guide](https://lemonade-server.ai/docs/guide/install/docker/); consult the [Lemonade Server documentation](https://lemonade-server.ai/docs/) for API use and model setup. See the [published image page](https://github.com/BryanConradHart/strix-halo-server/pkgs/container/strix-halo-server-lemonade) for available tags.
