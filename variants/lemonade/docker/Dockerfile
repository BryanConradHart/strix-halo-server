# =============================================================================
# Lemonade Server — container backends through the HOST's Podman socket
# =============================================================================
# This image deliberately contains NO container engine. Container backends are
# executed by the HOST's Podman through CONTAINER_HOST, using the lightweight
# podman-remote client. The previous nested-podman design (full podman inside
# the container) wedged after crashes: its storage lives in a named volume that
# outlives restarts while its runtime state lives in /tmp, so a crash left the
# two disagreeing ("invalid internal status").
#
# What the deployment must provide (see the variant README for the host
# setup this pairs with):
#
#   * A host Podman socket mounted into the container at
#     /run/host-podman/podman.sock, with CONTAINER_HOST pointing at it. The
#     deployment runs the container as the host user who owns that rootless
#     socket, so socket and model-file access work by UID. The image carries
#     only podman-remote; there is no local podman.
#   * Model directories bind-mounted at the SAME absolute path inside and
#     outside the container — the host's Podman resolves mount paths on the
#     host. HF_HOME (set in the deployment's env file) is one such path.
#   * network_mode: host. lemond reaches rootless-engine backends through a
#     published loopback port and publishes none of its own, so lemond must
#     share the host network.
#   * GPU devices (/dev/kfd, /dev/dri) and the device groups for the native
#     ROCm backend, which still runs inside this container.
#
# podman-remote is installed here because the currently published upstream
# base image (ghcr.io/lemonade-sdk/lemonade-server:latest) does not ship it
# yet. Upstream adds it in lemonade-sdk/lemonade#4388 (merged); once a released
# base image includes podman-remote and CONTAINER_HOST support, this apt-get
# step can be dropped and the image becomes a pure pass-through of the base.
# The deployment overrides the user, HOME, and XDG_RUNTIME_DIR to run as the
# host user against the rootless socket (see the variant README), and lemond
# finds its defaults file via LEMONADE_DEFAULTS_PATH (set by the deployment);
# the /etc/lemonade directory is created by the config mount.
#
# Build:  podman build -t <registry>/lemonade-server-halo .
# =============================================================================
FROM ghcr.io/lemonade-sdk/lemonade-server

USER root

RUN apt-get update && \
    apt-get install -y --no-install-recommends podman-remote && \
    rm -rf /var/lib/apt/lists/*

# Lemonade v2026.50.10 checks for `podman`; route that name to the host client.
RUN printf '%s\n' \
      '#!/bin/sh' \
      'exec /usr/bin/podman-remote "$@"' \
      > /usr/local/bin/podman && \
    chmod 0755 /usr/local/bin/podman

USER 10001

EXPOSE 13305
CMD ["./lemond", "--host", "0.0.0.0"]
