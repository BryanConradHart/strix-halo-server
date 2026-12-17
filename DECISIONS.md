# Decisions

The reasoning behind choices in [SPEC.md](SPEC.md). When editing the spec, do not violate these decisions; when a spec change conflicts with one, ask the user whether to change the spec or the decision.

Decisions are numbered and grouped by the spec topic they support; keep related decisions adjacent and reference them from the requirements they justify.

Record only non-obvious choices: the alternatives considered, the tradeoffs, and why the rejected options were rejected — the things someone would get wrong or undo without this file. Obvious choices and routine design decisions don't belong here.

## 0001. Machine-specific values and secrets use `EnvironmentFile`, not `Environment=`

### Context

Quadlet `Environment=` keys merge per variable across drop-ins, which makes them look like a convenient place for any value: a drop-in could override a single variable without touching the rest. We still keep secrets and machine-specific values out of image units and drop-ins, in a root-only `EnvironmentFile` instead.

### Decision

Image units bake only non-secret stable defaults as `Environment=`. The installation customizer writes machine-specific values (URLs, tokens, API keys, encryption keys) to a `0600` root-only `EnvironmentFile` referenced by the image unit; where a service cannot start without a secret that the user did not supply, a small first-boot unit generates one into the env file once (and never overwrites an existing file).

### Rationale

- The Quadlet generator translates `Environment=NAME=VALUE` into `--env NAME=VALUE` arguments on the generated service's `ExecStart`. Those values are visible to any local user via `systemctl cat`, `systemctl show -p ExecStart`, `ps`, and `/proc/<pid>/cmdline`. `EnvironmentFile=` puts only the file path on the command line; values stay in the root-only file.
- The env file stays the natural home for machine-specific values even without interactive setup: it is a clean boolean for gating (units that genuinely cannot run without a credential gate on `ConditionPathExists=`), it keeps values out of `ExecStart`, and the customizer writes its contents the same way for a fresh install and for a running system.
- Ownership separation: the env file holds only generated or customizer-written values, so it is safe to regenerate; user overrides use the systemd layering mechanism instead. A non-secret override is a single `Environment=` line in a `20-` drop-in, since podman applies `--env` after `--env-file` and inline values therefore win per variable. Only secret overrides need the heavier form — a user-owned env file referenced by the drop-in, where later-`EnvironmentFile` precedence makes it win. The env-file indirection exists solely to keep values out of `ExecStart`, so it is not applied to values with no confidentiality requirement.
- The same reasoning covers SMB share credentials in a generated `.volume` file: Quadlet turns `[Volume] Options=` into `--opt o=...` on the volume service's `ExecStart`, so an inline `password=` would be readable with `systemctl cat`, `ps`, and `podman volume inspect`. The customizer writes a `0600` root-only `credentials=` file instead, which also sidesteps `mount.cifs`'s inability to parse a password containing a comma on the command line.

## 0002. Arcane variants build on the published single-purpose-os images

### Context

The repository rule is that every variant builds from a published base in parallel, with no variant depending on another build in the same repository. The Arcane manager/agent variants need both the Arcane service stack and the Strix hardware configuration, and the same service stack is useful on non-Strix hardware.

### Decision

The Arcane variants extend the published [single-purpose-os](https://github.com/BryanConradHart/single-purpose-os) images (`single-purpose-os-arcane-manager`, `single-purpose-os-arcane-agent`) and add only the shared Strix hardware configuration.

### Rationale

- The base images are published by a different repository, so this does not create an intra-repository build prerequisite or ordering problem; the strix build pipeline never has to build them first.
- The service definitions live once, in single-purpose-os; the strix variants add hardware configuration only, avoiding drift between two copies of the same Quadlet units.

## 0003. Installation uses bootc only; no Butane/Ignition path

### Context

Bare-metal installation previously ran through a uCore Fedora CoreOS bootstrap configured with Butane/Ignition, including a graphical utility that generated Butane files and could provision variant setup values during install.

### Decision

Installation uses bootc alone: `bootc switch` on an existing bootc system, and `bootc install to-disk` from a live environment for bare metal. The Butane/Ignition path, the graphical builder utility, and its template are no longer documented or referenced. CI publishes container tags only; no installer ISOs or disk images are generated.

### Rationale

- `bootc install` applies the image's own configuration (kernel arguments, files) directly; installing via an ostree/Butane bootstrap and switching later did not reliably apply image-declared kargs.
- One installation mechanism removes the parallel provisioning surface: the builder utility duplicated what the installation customizer and Quadlet drop-ins already do, and it required its own credential-handling requirements.
- Machine-local customization during install is covered by placing drop-in files into the installed system's `/etc` before first reboot; secrets never go into drop-ins, only into root-only env files, and they can be supplied either at install time through the installation customizer or later on the running system.
- The GitHub Pages site that once hosted the Butane builder now hosts per-variant installation customizers, which assemble a `20-custom.conf` (and a root-only env file for secrets) for the same install-time placement; they run entirely in the browser and transmit nothing. The generated `install.sh` obeys the offline-install constraints recorded in single-purpose-os ([decision 0006](https://github.com/BryanConradHart/single-purpose-os/blob/main/DECISIONS.md), [decision 0007](https://github.com/BryanConradHart/single-purpose-os/blob/main/DECISIONS.md)).
- Fedora's bootc docs treat bootc-image-builder disk images (ISO/raw/qcow2) as the more common provisioning path, but uCore has no interactive installer to boot, so a forked installer would be ours to build and maintain. Users who need machine images can run bootc-image-builder themselves; we don't publish or maintain those artifacts.

## 0004. No default login account; root is the only login, `_spos` is a service account

### Context

Fedora bootc base images ship no default credentials: root exists with no password, and access is expected via injected SSH keys. `bootc install --root-ssh-authorized-keys` can only write root's `authorized_keys` (it runs before any user exists).

### Decision

The images ship no default login account and no default password. Root is the only login account, reached with the SSH key supplied at install. The `_spos` account is a nologin service account for the rootless workload, not a login (single-purpose-os decision 0013); debug it with `sudo runuser -u _spos -- ...`.

### Rationale

- A dedicated default login account with a well-known temporary password is a standing credential and a liability; requiring the installer to supply an SSH key (which the paved path already does) is cleaner and matches how headless servers are actually accessed.
- The rootless workload does not need a login account; it needs a UID with a home directory and linger, which `_spos` provides without being loggable-in.

## 0005. Greenboot mechanism and auto-update are inherited from single-purpose-os

### Context

Automatic rollback after a failed update and opt-in automatic OS updates are hardware-neutral platform behaviors, and every image in this repository already builds on a published [single-purpose-os](https://github.com/BryanConradHart/single-purpose-os) image. Defining them here instead would duplicate them across two repositories that both publish images.

### Decision

The greenboot packages, enabled health-check service, tiered checks, and the disabled-by-default `bootc-fetch-apply-updates` timer are defined once in single-purpose-os ([decision 0004](https://github.com/BryanConradHart/single-purpose-os/blob/main/DECISIONS.md), [decision 0005](https://github.com/BryanConradHart/single-purpose-os/blob/main/DECISIONS.md)) and inherited by every image here. This repository adds only the variant-specific required check for Lemonade under its `files/`; the Arcane variants inherit their service checks through the spos Arcane images they extend, and AI Toolbox Cockpit is a user-launched tool with no boot-time service to check.

### Rationale

- One definition of the mechanism means spos users and strix users get identical rollback semantics and any fix lands in both without drift, following the same inheritance pattern as decision 0002 for the Arcane service stack.
- Service checks are the only Strix-specific piece because "the purpose is running" differs per variant; shipping them per variant keeps each check next to the unit it checks.

## 0006. Rootless project support is inherited from single-purpose-os, not redefined here

### Context

The Arcane variants in this repository are thin overlays on the published single-purpose-os Arcane images (decision 0002): they add Strix Halo hardware configuration and nothing else. single-purpose-os [decision 0010](https://github.com/BryanConradHart/single-purpose-os/blob/main/DECISIONS.md) adds rootless project support to those Arcane images by baking in linger, a subuid/subgid range, and the user `podman.socket` for `_spos`, and mounting the rootless socket into the agent and manager.

### Decision

The Strix Halo Arcane variants inherit rootless project support entirely through the single-purpose-os images they extend; no linger, socket, or unit changes are made in this repository. single-purpose-os provisions the `_spos` account at boot (a `systemd-sysusers` drop-in pinned to UID/GID 5680, its decision 0013) and ensures the `_spos` linger marker at boot so it survives upgrades that preserve host `/var`. The Strix-specific `accelerator-groups.rules` already place `/dev/kfd`, `/dev/dri/renderD*`, and `/dev/accel/*` in the `video` group at mode `0660`, and `_spos` is a member of `video` (granted by the single-purpose-os sysusers drop-in), so rootless `_spos` containers can reach the GPU and NPU devices without further change.

### Rationale

- Redefining rootless support here would duplicate the single-purpose-os mechanism across two repositories and risk drift, the same reason greenboot and auto-update are inherited (decision 0005).
- The device-group rules are already correct for rootless access, so no Strix-specific addition is needed; recording this so a future reader does not mistake the absence of rootless config here for an omission.

## 0007. Retry unavailable network-backed Podman volumes

### Context

Variant installation customizers can add host-path directories or NFS/SMB-backed Podman volumes. A network share may be unavailable when the host boots. systemd's short default restart delay can quickly exhaust the start-rate limit after fast failures, potentially leaving the service stopped. Restartable services need a paced retry delay, while Greenboot must still report a persistent startup failure: unavailable storage during an update boot may indicate a bad deployment, while ordinary boots have no rollback trigger.

### Decision

Lemonade and Arcane Manager currently expose the shared NFS/SMB volume customizer; any future variant using remote volumes inherits the same retry behavior ([decision 0011](https://github.com/BryanConradHart/single-purpose-os/blob/main/DECISIONS.md)). All image-shipped services that restart set `RestartSec=10s`; the customizers do not override the service's restart mode, delay, start-rate limit, or finite startup timeout. A failed start is retried after the delay; a blocked mount remains subject to the service's startup timeout. Greenboot uses its normal bounded service check and fails if the container remains down. On update boots this may trigger rollback; on ordinary boots, Greenboot retries and reports failure but cannot roll back without an armed trigger. Host-directory customizations only bind the specified path; they do not manage host disk mounts.

### Rationale

- The customizer does not identify or mount local drives because their device IDs and filesystems are host-specific; those mounts belong in host configuration or an image extension.
- Network shares are normally available during an OS update; if the new deployment cannot use one, rolling back may restore the working configuration. After an outage, systemd continues retrying the service independently, and Greenboot's finite retries provide a warning without rolling back the unchanged deployment.
- The volume customizers are kept aligned across the repositories, so future variants receive the same network-volume retry behavior whichever customizer generates their configuration.

## 0008. Allow image pulls to finish during service startup

### Context

Quadlet starts an uncached container image by running Podman, which pulls the image inline. systemd supervises that process and applies its startup timeout without understanding pull progress; its default timeout can terminate a slow but active pull.

### Decision

Every image-backed Quadlet service sets `TimeoutStartSec=600`. User-provided drop-ins may override the timeout for environments that need more or less time.

### Rationale

- Ten minutes accommodates a slow initial registry pull while keeping startup bounded; this matches the existing Greenboot pull deadline.
- A common timeout avoids services behaving differently solely because one variant already documented a slow first pull.
