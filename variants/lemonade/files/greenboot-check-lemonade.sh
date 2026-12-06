#!/usr/bin/env bash
# Required check: the Lemonade Server container reaches running state after a
# fresh deployment. Waits for the container, not for model loading or request
# readiness.
set -euo pipefail

# The unit is gated on setup completion; before enrollment there is no
# purpose service to check.
[[ -f /etc/lemonade/server.env ]] || exit 0

exec /usr/libexec/greenboot-check-container ghcr.io/lemonade-sdk/lemonade-server:latest lemonade-server
