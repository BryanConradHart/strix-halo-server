# Specification

This repository defines easy-to-maintain, easy-to-deploy bootable images for AMD Strix Halo systems, with 128 GB memory configurations as the primary target. It publishes a clean base image and a small set of optional, targeted image variants. The root [README.md](README.md) catalogs the images and links to variant-specific installation and administration instructions. The *why* behind these requirements lives in [DECISIONS.md](DECISIONS.md).

Requirements are grouped by topic; keep closely related requirements together when adding or editing.

## Functional requirements

### Images and variants

- Provide a reproducible, bootable system suited to local AI, inference, development, and self-hosted compute workloads on Strix Halo hardware.
- Keep the base image lightweight, clean, predictable, and maintainable over time. Do not turn it into a workload-specific appliance; workload toolchains and custom services should remain optional variants.
- Build every image variant from the published [single-purpose-os-base](https://github.com/BryanConradHart/single-purpose-os) image (directly, or through a published single-purpose-os variant) plus the shared Strix configuration; build variants in parallel from the same source revision, never making one variant in this repository a build prerequisite for another. The Arcane variants extend the published [single-purpose-os](https://github.com/BryanConradHart/single-purpose-os) Arcane images and add only the shared Strix hardware configuration ([decision 0002](DECISIONS.md)).
- Keep variant-specific recipes, assets, and documentation together under `variants/<name>/`. Keep configuration common to all variants in a shared location, with one source of truth.
- Give each published image a distinct, identifiable name and provide a variant-specific README linked from the root README.
- Provide assets optimized for 128 GB Strix Halo systems. Support for other Strix Halo memory configurations is not a requirement.

### Service deployment

- Enable uCore's rootful `podman-restart.service` in shared configuration so rootful Podman containers with an `always` restart policy restart at boot in every variant.
- For rootful Quadlet services intended to track registry tags, set `AutoUpdate=registry` and enable `podman-auto-update.timer` in the variant; container image updates are separate from bootc OS updates.
- Arcane variants inherit headless rootless-service startup from single-purpose-os; preserve its boot-time linger provisioning there rather than duplicating it in this repository.
- Prefer deploying application workloads as Podman Quadlet units shipped in the image at `/usr/share/containers/systemd/`.
- Base each container unit on the upstream application's official Podman installation instructions (for example, Arcane's Podman setup guide) and express them as a Quadlet following `podman-systemd.unit(5)`; keep the unit in sync with upstream changes and link to them from the variant README.
- systemd should be what starts services. Prefer Quadlet over compose runtimes (docker-compose, podman-compose) and other container lifecycle managers; when Quadlet is a poor fit, podman-compose or docker compose is acceptable (a Quadlet `.compose` unit preferred), started by systemd at boot with its restart policy honored.
- Image-shipped services with a restart policy set `RestartSec=10s` so failures across services use a consistent retry delay.
- Image-backed Quadlet services set `TimeoutStartSec=600` to allow an uncached image to be pulled during startup without relying on systemd's shorter default timeout.
- Design image-shipped units to be customizable via official Quadlet drop-ins without editing the image unit. Bake non-secret stable defaults as `Environment=` (drop-ins override per variable); keep secrets and machine-specific values in an `EnvironmentFile` ([decision 0001](DECISIONS.md)). Keep machine-specific settings (bind mounts, extra devices, non-default ports, tunable resource limits) out of image units where a reasonable default exists, and document each supported customization's drop-in path and contents in the variant README.
- Host-directory customizations bind the configured path as-is; the customizer does not mount local disks. NFS/SMB-backed Podman volumes rely on the service's existing restart policy and retry delay; Greenboot still fails its bounded service check if the container remains down. On an update boot this may trigger rollback; on an ordinary boot, Greenboot retries and reports failure without rolling back when no rollback trigger is armed ([decision 0007](DECISIONS.md)).
- Quadlet list keys like `Volume=` accumulate across drop-ins and an empty value resets them; `Environment=` merges per variable. Never instruct users to copy a whole image unit into `/etc` as an override: the copy shadows the image unit and blocks its future updates.
- Aim for every variant to work with no customization and no interactive setup step, using baked defaults. Where a service needs a machine-specific secret to start, prefer generating a usable default at first boot (for example a randomly generated encryption key written once to a root-only env file) over prompting for it; only when no sensible default exists (for example an enrollment token that only exists after enrolling with another system) may the service require a value from the customizer, and then it must stay cleanly stopped with a non-interactive login hint rather than a broken start.
- Machine-specific values and credentials are applied through Quadlet drop-ins and env files, not interactive setup: the installation customizer generates them and they can be applied during a bare-metal install or dropped onto a running system ([decision 0001](DECISIONS.md)). Where a required value has no sensible default (for example an enrollment token that only exists after enrolling with another system), the unit may gate on its credential file and the login shell may print a short non-interactive hint pointing at the customizer; it must never run a setup program or prompt.

### Installation

- Make the installation customizer the paved install path: each variant's bundle drives the complete flow — a fresh-install script that runs `bootc install to-disk` onto the target disk and places the generated files in the installed deployment before the first boot, and a bootc-switch script that places the files, switches the machine onto the image with `bootc switch`, and reboots into it ([decision 0003](DECISIONS.md)). Each script is complete on its own: with no customization enabled it still installs or switches onto the image's baked defaults, so the generated scripts are visible and usable before any scenario is turned on. Any bare-metal path must leave a usable login account on first boot.
- After a bare-metal install the machine boots straight into working services using baked defaults; the installation customizer is how users supply machine-specific values and credentials, either at install time or on the running system ([decision 0001](DECISIONS.md), [decision 0003](DECISIONS.md)). Do not require a provisioning service or pre-authored configuration files.
- Let users add Quadlet drop-ins during installation: the docs show how to place a drop-in file into the installed system's `/etc` before the first reboot so it is active from first boot. The generated install script operates on the mounted deployment directories offline, without booting or chrooting into them ([decision 0003](DECISIONS.md): the mechanism is defined in single-purpose-os decisions 0006/0007).
- Do not generate or publish installer ISOs or create GitHub Releases in CI; publish identifiable container image tags instead.
- Document the installation and update paths in the root README and link to them from every variant README. The raw `bootc switch` / `bootc install to-disk` commands stay documented as after-the-fact reference — so users can extend a variant or roll their own install — with the customizer presented as the paved path. Baking customization into a user-built image (a BlueBuild image extending one of ours) is an explicitly supported alternative to drop-ins, not merely an advanced option, and the docs present it as such. Do not present WSL as a tested bare-metal installation environment.

### Updates and lifecycle

- Make routine updates reliable and low-effort, without requiring users to repeat the initial installation process.
- Verify every post-update boot with greenboot health checks and roll back automatically when a required check keeps failing. The greenboot mechanism is defined in [single-purpose-os](https://github.com/BryanConradHart/single-purpose-os) (SPEC "Installation and updates", [decision 0004](https://github.com/BryanConradHart/single-purpose-os/blob/main/DECISIONS.md)) and inherited through the base images; every variant with a boot-time service additionally ships a required check that its purpose service reaches running state within a bounded wait ([decision 0005](DECISIONS.md)). Variants whose purpose is a user-launched tool (AI Toolbox Cockpit) ship no service check.
- Keep automatic OS updates disabled by default exactly as upstream defines them: opt-in per machine via the `bootc-fetch-apply-updates` timer with a quiet maintenance window, conditioned on greenboot presence ([decision 0005](DECISIONS.md)); document the manual update flow (user decides when to stage and apply) as the default.
- To the extent feasible and without introducing an anti-pattern, make host changes owned solely by an image lifecycle-bound: when switching away from that image, its configuration, service enablement, accounts, and runtime markers should disappear or be safely reconciled. Use bootc's image-managed `/usr` and three-way `/etc` merge where suitable; provide explicit, safe reconciliation for unavoidable persistent effects, especially under `/var`, rather than assuming bootc removes them.
- Preserve user-owned state across image switches. Service data and downloads, along with user-authored service settings and customizations, belong in clearly separated user-owned persistent storage (normally the service user's home) and must never be removed by image cleanup.
- User-authored Quadlet drop-ins and other machine-local configuration under `/etc` must survive `bootc upgrade` and `bootc switch`; keep them distinct from image-owned defaults so switching images can replace those defaults. Do not rely on anything written under `/usr` persisting across an image update, and do not write machine-specific state into image units.
- Keep deployment and update behavior consistent across supported installation paths, and update the README and this specification when those user-facing workflows change.

## Non-functional requirements

### Ease of adoption and maintenance

- Installing and keeping this image updated must be easier than manually reproducing its kernel arguments, hardware configuration, and software setup on an existing Linux homelab server. Provide at least one documented, repeatable installation path that applies the image's configuration without asking users to recreate recipe steps by hand, and support routine updates without repeating installation. Keep workload-specific additions optional.
- Prefer changes that reduce operational complexity and keep the base image and variants maintainable. Keep additions aligned with the base-platform scope; avoid adding optional workload stacks to the default image.

### Security

- Never bake machine-specific credentials into the image. Keep credentials and machine-specific secrets out of recipes, source files, image builds, and published images; provision secrets on the installed host.

### Reproducibility

- Make container image tags reproducible and identifiable for every variant. Users should be able to follow the latest image or select a specific version for repeatable deployment.

### Validation

- Validate every image recipe in CI and publish all variants from the build workflow. Keep builds independent and parallel; CI must not generate installer ISOs. Stage shared BlueBuild file assets into each variant's build context before validation and publishing.
- Validate changes against the requirements they affect, especially hardware compatibility, installation, updates, and reproducibility.
- Update root and variant-specific documentation when behavior or supported workflows change.
