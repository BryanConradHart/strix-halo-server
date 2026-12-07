#!/usr/bin/env bash
# Required check: the Lemonade Server container reaches running state after a
# fresh deployment. Waits for the container, not for model loading or request
# readiness.
set -euo pipefail

exec /usr/libexec/greenboot-check-container ghcr.io/lemonade-sdk/lemonade-server:latest lemonade-server
