# =============================================================================
# Lemonade Server — container backends through the HOST's Podman socket
# =============================================================================
# This image deliberately contains NO container runtime. The upstream base
# image ships podman-remote, and container backends are executed by the
# HOST's Podman through CONTAINER_HOST. The previous nested-podman design
# (full podman inside the container) wedged after crashes: its storage lives
# in a named volume that outlives restarts while its runtime state lives in
# /tmp, so a crash left the two disagreeing ("invalid internal status").
#
# What the deployment must provide (see the variant README for the host
# setup this pairs with):
#
#   * A host Podman socket mounted into the container at
#     /run/host-podman/podman.sock, with CONTAINER_HOST pointing at it. The
#     deployment runs the container as the host user who owns that rootless
#     socket, so socket and model-file access work by UID. The image carries
#     only podman-remote (from the base image); there is no local podman.
#   * Model directories bind-mounted at the SAME absolute path inside and
#     outside the container — the host's Podman resolves mount paths on the
#     host. HF_HOME (set in the deployment's env file) is one such path.
#   * network_mode: host. lemond reaches rootless-engine backends through a
#     published loopback port and publishes none of its own, so lemond must
#     share the host network.
#   * GPU devices (/dev/kfd, /dev/dri) and the device groups for the native
#     ROCm backend, which still runs inside this container.
#
# The base image sets a default user (UID 10001), HOME, XDG_RUNTIME_DIR, and
# ships podman-remote; nothing deployment-specific is baked in, so this image is
# a pass-through of the upstream base. The base now ships podman-remote and
# CONTAINER_HOST support (lemonade-sdk/lemonade #4388, merged); once a released
# base image includes it, this pass-through can be dropped in favor of the base
# directly. The deployment overrides the user, HOME, and XDG_RUNTIME_DIR to run
# as the host user against the rootless socket (see the variant README), and
# lemond finds its defaults file via LEMONADE_DEFAULTS_PATH (set by the
# deployment); the /etc/lemonade directory is created by the config mount.
#
# Build:  podman build -t <registry>/lemonade-server-halo .
# =============================================================================
FROM ghcr.io/lemonade-sdk/lemonade-server

USER 10001

EXPOSE 13305
CMD ["./lemond", "--host", "0.0.0.0"]
