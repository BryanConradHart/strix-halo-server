# Strix Halo Server (AI Toolbox Cockpit)

This image packages [AI Toolbox Cockpit](https://github.com/kyuz0/ai-toolbox-cockpit), an interactive terminal app authored by [kyuz0](https://github.com/kyuz0) for managing AI toolboxes, models, and local inference servers. The app supports Strix Halo in its platform catalog and uses Podman and Distrobox for its container workflows.

Image: `ghcr.io/bryanconradhart/strix-halo-server-ai-toolbox-cockpit`

## Install

On a system already managed by bootc, switch to this image and reboot:

```bash
sudo bootc switch --transport registry ghcr.io/bryanconradhart/strix-halo-server-ai-toolbox-cockpit:latest
sudo systemctl reboot
```

For a clean installation on new hardware, boot a live environment such as the [Fedora Workstation Live image](https://fedoraproject.org), connect to the network, and install the image directly onto the target drive. Identify the drive with `lsblk -o NAME,SIZE,MODEL,TYPE,MOUNTPOINTS` — the command below erases it, so double-check the device path and do not select the live USB:

```bash
sudo podman run --rm --privileged --pid=host \
  -v /var/lib/containers:/var/lib/containers \
  -v /dev:/dev \
  --security-opt label=type:unconfined_t \
  ghcr.io/bryanconradhart/strix-halo-server-ai-toolbox-cockpit:latest \
  bootc install to-disk --wipe --generic-image /dev/REPLACE_WITH_TARGET_DISK
```

Reboot, then sign in as `core` with the temporary password `core` and choose a new password. For a headless install, mount your public key into the container with `-v "$HOME/.ssh/id_ed25519.pub:/tmp/key.pub:ro"` and add `--root-ssh-authorized-keys /tmp/key.pub` to the install command; the key authorizes root, and first boot also installs it for `core`. See the root [installation instructions](../../README.md) for the full details.

There is no first-boot enrollment or host-wide setup; start the app from the signed-in user's shell as shown in [Use](#use).

## Install with customization

The [installation customizer](https://bryanconradhart.github.io/strix-halo-server/install/ai-toolbox-cockpit.html) generates an install bundle for the two things worth deciding before first boot: authorizing your SSH keys for headless login, and turning on automatic OS updates. It shows the exact commands and works during a bare-metal install or later on a running system.

## Use

After signing in, run:

```bash
ai-toolbox-cockpit
```

The app is installed from the latest upstream revision available when the image is built and uses the signed-in user's Podman account to create and run toolboxes. Run `ai-toolbox-cockpit` again whenever you want to reopen it; no setup script needs to be rerun. Each published image tag identifies the app version included in that build. See the [upstream AI Toolbox Cockpit project](https://github.com/kyuz0/ai-toolbox-cockpit), authored by [kyuz0](https://github.com/kyuz0), for supported backends, models, and controls.

## Updates

Update the operating system image with bootc:

```bash
sudo bootc upgrade --apply
```

To pin a specific build, switch to its versioned image tag:

```bash
sudo bootc switch --transport registry ghcr.io/bryanconradhart/strix-halo-server-ai-toolbox-cockpit:vYYYY.MM.DD-HHMMSS-rRUN_NUMBER
sudo systemctl reboot
```

See the [published image page](https://github.com/BryanConradHart/strix-halo-server/pkgs/container/strix-halo-server-ai-toolbox-cockpit) for available tags. New image builds install the latest upstream Cockpit revision available at build time.

The image health-checks each boot after an update and rolls back automatically if the update turns out to be broken — see [Automatic rollback after a failed update](../../README.md#automatic-rollback-after-a-failed-update). To have updates apply themselves inside a quiet window instead of running `bootc upgrade` by hand, enable the "Automatic OS updates" scenario in the [installation customizer](https://bryanconradhart.github.io/strix-halo-server/install/ai-toolbox-cockpit.html).
