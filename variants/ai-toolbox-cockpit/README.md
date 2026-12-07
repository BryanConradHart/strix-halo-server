# Strix Halo Server (AI Toolbox Cockpit)

This image packages [AI Toolbox Cockpit](https://github.com/kyuz0/ai-toolbox-cockpit), an interactive terminal app authored by [kyuz0](https://github.com/kyuz0) for managing AI toolboxes, models, and local inference servers. The app supports Strix Halo in its platform catalog and uses Podman and Distrobox for its container workflows.

Image: `ghcr.io/bryanconradhart/strix-halo-server-ai-toolbox-cockpit`

## Install

Use the [installation customizer](https://bryanconradhart.github.io/strix-halo-server/install/ai-toolbox-cockpit.html): the paved path onto this image. It generates the install script and files that carry your host-specific configuration, and it supports both fresh bare-metal installs and `bootc switch` onto a machine already running any bootc image.

Once the machine is running, start the app from the signed-in user's shell as shown in [Use](#use) — there is no host-wide service to configure.

## Customization

The [installation customizer](https://bryanconradhart.github.io/strix-halo-server/install/ai-toolbox-cockpit.html) builds an install bundle for the two things worth deciding before first boot: authorizing your SSH keys for headless login, and turning on automatic OS updates.

If you would rather the customization live in the image itself, so every host is configured identically and nothing is reapplied per machine, build your own image on top of this one and bake it in; see [Customizing by extending an image](../../README.md#customizing-by-extending-an-image). That is the better choice when you have a registry you control.

To change the configuration later, regenerate the bundle and run its `apply.sh` again — it backs up any file it replaces and keeps anything outside the bundle untouched.

## Use

After signing in, run:

```bash
ai-toolbox-cockpit
```

The app is installed from the latest upstream revision available when the image is built and uses the signed-in user's Podman account to create and run toolboxes. Run `ai-toolbox-cockpit` again whenever you want to reopen it; no setup script needs to be rerun. Each published image tag identifies the app version included in that build. See the [upstream AI Toolbox Cockpit project](https://github.com/kyuz0/ai-toolbox-cockpit), authored by [kyuz0](https://github.com/kyuz0), for supported backends, models, and controls.

## Updates

For updating the OS image, pinning a build, automatic OS updates, and rollback, see [Updates](../../README.md#updates). New image builds install the latest upstream Cockpit revision available at build time. See the [published image page](https://github.com/BryanConradHart/strix-halo-server/pkgs/container/strix-halo-server-ai-toolbox-cockpit) for available tags.
