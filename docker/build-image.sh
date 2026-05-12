#!/usr/bin/env bash
# Build the llvm-dev:nvptx image, passing the host user info so bind mounts
# keep correct ownership.
set -euo pipefail

cd "$(dirname "$0")"

IMAGE=${IMAGE:-llvm-dev:nvptx}

docker build \
  --build-arg USER_NAME="$(id -un)" \
  --build-arg USER_UID="$(id -u)" \
  --build-arg USER_GID="$(id -g)" \
  -t "${IMAGE}" \
  .

echo
echo "Built ${IMAGE}"
echo "Next: ./start.sh"
