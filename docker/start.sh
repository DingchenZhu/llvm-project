#!/usr/bin/env bash
# Start the llvm-dev container detached, idempotent.
# - bind-mounts source / build / ccache from the host
# - exposes all GPUs (works because nvidia-container-toolkit is installed)
#
# Path resolution (highest precedence first):
#   1. Env vars: LLVM_DOCKER_SRC / LLVM_DOCKER_BUILD / LLVM_DOCKER_CCACHE
#   2. docker/local.env (gitignored, per-machine config)
#   3. Built-in defaults derived from the script location
#
# On NFS hosts where the dockerd traverses through a root_squashed home,
# point these at a 777 / world-traversable scratch volume via local.env.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)

# Optional per-machine overrides — not committed to git.
if [ -f "${SCRIPT_DIR}/local.env" ]; then
  # shellcheck disable=SC1091
  source "${SCRIPT_DIR}/local.env"
fi

IMAGE=${IMAGE:-llvm-dev:nvptx}
CONTAINER=${CONTAINER:-llvm-dev}
SRC_DIR=${LLVM_DOCKER_SRC:-${REPO_DIR}}
BUILD_DIR=${LLVM_DOCKER_BUILD:-${REPO_DIR}/build}
CCACHE_DIR=${LLVM_DOCKER_CCACHE:-${HOME}/.ccache}

mkdir -p "${BUILD_DIR}" "${CCACHE_DIR}"

if docker ps -a --format '{{.Names}}' | grep -qx "${CONTAINER}"; then
  if [ "$(docker inspect -f '{{.State.Running}}' "${CONTAINER}")" = "true" ]; then
    echo "Container '${CONTAINER}' already running."
  else
    docker start "${CONTAINER}" >/dev/null
    echo "Started existing container '${CONTAINER}'."
  fi
  echo "Enter with:  ${SCRIPT_DIR}/enter.sh"
  exit 0
fi

GPU_FLAG=()
if command -v nvidia-container-toolkit >/dev/null 2>&1 || [ -e /var/run/nvidia-container-runtime ]; then
  GPU_FLAG=(--gpus all)
fi

docker run -d \
  --name "${CONTAINER}" \
  --hostname llvm-dev \
  "${GPU_FLAG[@]}" \
  --shm-size=8g \
  --ulimit nofile=65536:65536 \
  -v "${SRC_DIR}":/work/llvm-project \
  -v "${BUILD_DIR}":/work/build \
  -v "${CCACHE_DIR}":/ccache \
  -w /work \
  "${IMAGE}" \
  sleep infinity >/dev/null

echo "Started container '${CONTAINER}'."
echo "  source : ${SRC_DIR}  ->  /work/llvm-project"
echo "  build  : ${BUILD_DIR}  ->  /work/build"
echo "  ccache : ${CCACHE_DIR}  ->  /ccache"
echo
echo "Enter with:  ${SCRIPT_DIR}/enter.sh"
