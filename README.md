# Strix Halo Server

Lightweight, reproducible bootc images for AMD Strix Halo systems, tuned for local AI, development, and self-hosted compute. They package the hardware-specific configuration and update through bootc, so you can get started without assembling and maintaining those pieces yourself. Choose the clean base or an optional workload-specific variant; all are published to GHCR.

## Available images

| Variant | Image | Description |
| --- | --- | --- |
| [Base](variants/base/README.md) | `ghcr.io/bryanconradhart/strix-halo-server` | Clean Strix Halo platform based on [single-purpose-os-base](https://github.com/BryanConradHart/single-purpose-os), with shared hardware configuration, Mesa Vulkan drivers, and hardware inspection tools. |
| [Arcane Manager](variants/arcane-manager/README.md) | `ghcr.io/bryanconradhart/strix-halo-server-arcane-manager` | The base platform plus [Arcane](https://github.com/getarcaneapp/arcane) for administering local and remote container environments. Extends [single-purpose-os-arcane-manager](https://github.com/BryanConradHart/single-purpose-os). |
| [Arcane Agent](variants/arcane-agent/README.md) | `ghcr.io/bryanconradhart/strix-halo-server-arcane-agent` | The base platform plus the [Arcane agent](https://github.com/getarcaneapp/arcane) for hosts that connect outbound to Arcane Manager. Extends [single-purpose-os-arcane-agent](https://github.com/BryanConradHart/single-purpose-os). |
| [AI Toolbox Cockpit](variants/ai-toolbox-cockpit/README.md) | `ghcr.io/bryanconradhart/strix-halo-server-ai-toolbox-cockpit` | The base platform plus [AI Toolbox Cockpit](https://github.com/kyuz0/ai-toolbox-cockpit) for managing AI toolboxes, models, and inference servers. |
| [Lemonade Server](variants/lemonade/README.md) | `ghcr.io/bryanconradhart/strix-halo-server-lemonade` | The base platform plus [Lemonade Server](https://github.com/lemonade-sdk/lemonade) for local AI APIs with AMD GPU support. |

## Install

Choose a variant from the [Available images](#available-images) table and open its README. Each variant's README points at its **installation customizer**, which is the paved path onto the image: you fill in the machine-specific values (URLs, tokens, keys) in your browser, pick fresh install or bootc switch, and download a bundle that performs the whole install for you. Even with nothing filled in the bundle installs the image with its built-in defaults. Customization is recommended for every variant and required for some (for example an agent that needs an enrollment token that only exists after you enroll elsewhere).

### Manual install

If you prefer to roll your own install, these raw commands are a starting point: they are exactly what the customizer bundles run.

Switch an existing bootc system onto an image and reboot:

```bash
sudo bootc switch --transport registry IMAGE_FROM_TABLE:latest
sudo systemctl reboot
```

Or install onto a fresh disk from a live environment. Identify the drive with `lsblk -o NAME,SIZE,MODEL,TYPE,MOUNTPOINTS` — the command below erases it, so use the whole drive (for example, `/dev/nvme0n1`), not a partition (such as `/dev/nvme0n1p1`), and do not select the live USB:

```bash
sudo podman run --rm --privileged --pid=host \
  -v /var/lib/containers:/var/lib/containers \
  -v /dev:/dev \
  --security-opt label=type:unconfined_t \
  IMAGE_FROM_TABLE:latest \
  bootc install to-disk --wipe --generic-image /dev/REPLACE_WITH_TARGET_DISK
```

After a fresh install, reboot and remove the live environment. Sign in over SSH as `root` with the key you added during the install. The images ship no other login account and no default password; the `_spos` account is a nologin service account for the rootless workload, not a login (debug it with `sudo runuser -u _spos -- ...`). Place the customization files from the variant's customizer in `/etc` (the customizer names the exact paths), then restart the variant's service. On a bootc system `/etc` survives a switch, so the files may be placed before or after rebooting.

### Customizing services with Quadlet drop-ins

Drop-ins add host customization on top of a baked image — ours or one you built — without rebuilding it. Use them for settings that shouldn't be baked into the image, such as machine-specific values in an image shared across hosts, or secrets. A drop-in is a small configuration file merged into the service definition at boot, so mounts, ports, and environment values can vary per host. Drop-ins live in `/etc/containers/systemd/<service>.container.d/` and survive updates.

Create a drop-in with any editor, for example `20-extra-mount.conf`:

```ini
[Container]
Volume=/srv/shared-data:/srv/shared-data:ro
```

Secrets go in a separate env file referenced from the drop-in, never inline — inline values can be read back with `systemctl show`. Write `service-user.env` with mode 0600:

```ini
# 20-extra-mount.conf
[Container]
EnvironmentFile=/etc/example/service-user.env
```

```ini
SECRET=value
```

Each file you add needs a copy step. To have them active from the first boot, place them on the target system while installing with `bootc install to-disk`: after the installer finishes and before you reboot, mount the installed system's root partition (check with `lsblk`; for example `/dev/nvme0n1p3`) and copy the files into the deployment's `/etc`. The deployment directory contains an unpredictable checksum, so find it with a glob — right after a fresh install there is exactly one:

```bash
sudo mkdir -p /mnt/newroot
sudo mount /dev/REPLACE_WITH_ROOT_PARTITION /mnt/newroot
shopt -s nullglob   # a glob matching nothing expands to nothing, not a literal '*'
DEPLOYS=(/mnt/newroot/sysroot/ostree/deploy/*/deploy/*.[0-9])
shopt -u nullglob
[ ${#DEPLOYS[@]} -eq 1 ] || { echo "expected exactly one deployment - wrong device?" >&2; exit 1; }
DEPLOY="${DEPLOYS[0]}"
sudo install -D -m 0644 20-extra-mount.conf \
  "$DEPLOY/etc/containers/systemd/<service>.container.d/20-extra-mount.conf"
sudo install -D -m 0600 service-user.env \
  "$DEPLOY/etc/example/service-user.env"
sudo umount /mnt/newroot
```

Drop-ins can also be added to a running system, and take effect after `sudo systemctl daemon-reload` and a restart of the affected service. Name your drop-ins `20-` or higher so they sort after any the image ships.

Gotchas:

- Drop-ins are applied in lexicographic (alphabetical) filename order — `aaa` comes before `aab`, `10-` comes before `20-`.
- Single-value settings (`Image=`, `Memory=`): the last assignment wins.
- List settings (`Volume=`, `PublishPort=`): assignments accumulate and entries never collide. Assigning an empty value (`Volume=`) resets the list, so restate anything you want to keep after it.
- Keyed list settings (`Environment=`): assignments accumulate, and re-assigning the same key (`FOO=`) overrides its earlier value. Assigning an empty value (`Environment=`) resets the list.
- `EnvironmentFile=` is a list setting: each entry adds a file. The files are expanded into the same keyed list when the container starts, in the order listed, so a key in a later file overrides the same key from an earlier file.
- Inline `Environment=` entries are applied after all env files, so they override any file value.
- Don't put credentials in inline `Environment=` values; keep them in a file referenced by `EnvironmentFile=`. Inline values can be read back with `systemctl show` or from the process list.
- Write an env file before the drop-in that references it — the service won't start if the file is missing.
- Bring a setting into your own drop-in only when you intend to change it. Re-declaring the shipped unit or another drop-in just to edit one line freezes the rest of that layer against future updates.

Each installable variant README links to an installation customizer page that builds these files for the common scenarios, with commands for a bare-metal install or for applying them to a running system.

### Customizing by extending an image

Drop-ins customize one host at a time. If you have a registry you control, baking your customization into your own image is often the better option: build a [BlueBuild](https://blue-build.org/) image on top of one of ours and your packages, files, units, and settings travel with the image, so every new install arrives already configured and there is nothing to reapply on each host. This is what [strix-halo-server](https://github.com/BryanConradHart/strix-halo-server) itself does on top of [single-purpose-os](https://github.com/BryanConradHart/single-purpose-os). Use the customizer or drop-ins for host-specific values and secrets; bake in anything that should be identical on every machine. The [BlueBuild setup guide](https://blue-build.org/how-to/setup/) covers the CI side.

A minimal recipe (`recipes/home-lab.yml`):

```yaml
name: home-lab
base-image: ghcr.io/bryanconradhart/strix-halo-server
image-version: latest
modules:
  - type: dnf
    install:
      packages:
        - htop
```

Publish to your own registry, then point the host at your image once, and follow the existing installation instructions for the variant you extended:

```bash
sudo bootc switch --transport registry ghcr.io/YOUR_GITHUB_USER/home-lab:latest
sudo systemctl reboot
```

Your image inherits our kernel arguments, hardware configuration, services, and default settings, and picks up our changes whenever you rebuild on a newer `image-version`.

## Updates

Routine updates require no reinstallation. To update now — stage the newest image and reboot into it:

```bash
sudo bootc upgrade --apply
```

To pin a specific build, switch to its versioned tag (`vYYYY.MM.DD-HHMMSS-rRUN_NUMBER`) instead of `latest`:

```bash
sudo bootc switch --transport registry IMAGE_FROM_TABLE:vYYYY.MM.DD-HHMMSS-rRUN_NUMBER
sudo systemctl reboot
```

### Automatic OS updates (optional, off by default)

Turn on the "Automatic OS updates" scenario in your variant's installation customizer to apply new image builds inside a quiet maintenance window you choose (daily or weekly) and reboot when one lands, instead of updating by hand. Updates only apply unattended while rollback protection is present in the image; the same settings can be added to a running system at any time.

### Automatic rollback after a failed update

Every boot after an update is health-checked. If the system boots but the checks keep failing, it reboots a few times and then rolls back to the previous image automatically, so a bad update on a headless machine recovers itself instead of staying broken. You will see `Boot Status is GREEN` at login on a good boot, or `FALLBACK BOOT DETECTED` after an automatic rollback. Rollback only ever arms right after an update — routine reboots of a healthy system can never trigger it.

If the checks are wrong for your setup, you can switch the checks off and update manually:

```bash
sudo systemctl mask greenboot-healthcheck.service
```

To roll back by hand instead, run `sudo bootc rollback` and reboot.

All images are signed with cosign; verify with:

```bash
cosign verify --key cosign.pub IMAGE_FROM_TABLE:latest
```

