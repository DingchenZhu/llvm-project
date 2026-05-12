#!/usr/bin/env bash
# Open an interactive shell in the running llvm-dev container.
set -euo pipefail

CONTAINER=${CONTAINER:-llvm-dev}

if ! docker ps --format '{{.Names}}' | grep -qx "${CONTAINER}"; then
  echo "Container '${CONTAINER}' is not running. Start it with ./docker/start.sh" >&2
  exit 1
fi

exec docker exec -it -e TERM="${TERM:-xterm-256color}" "${CONTAINER}" bash -l
