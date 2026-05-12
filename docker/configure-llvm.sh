#!/usr/bin/env bash
# Configure an LLVM build inside the container.
# Run as:  /work/llvm-project/docker/configure-llvm.sh
#
# Defaults:
#   - X86 + NVPTX backends
#   - clang + lld enabled (lld speeds up self-linking a lot)
#   - RelWithDebInfo + assertions (good for studying & stepping with gdb)
#   - ccache via LLVM_CCACHE_BUILD
#   - lld as the link driver
set -euo pipefail

SRC=${SRC:-/work/llvm-project}
BUILD=${BUILD:-/work/build}

if [ ! -d "${SRC}/llvm" ]; then
  echo "Cannot find ${SRC}/llvm. Is the source bind-mount in place?" >&2
  exit 1
fi

mkdir -p "${BUILD}"

cmake -S "${SRC}/llvm" -B "${BUILD}" -G Ninja \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DLLVM_ENABLE_ASSERTIONS=ON \
  -DLLVM_ENABLE_PROJECTS="clang;lld" \
  -DLLVM_TARGETS_TO_BUILD="X86;NVPTX" \
  -DLLVM_OPTIMIZED_TABLEGEN=ON \
  -DLLVM_CCACHE_BUILD=ON \
  -DLLVM_USE_LINKER=lld \
  -DLLVM_PARALLEL_LINK_JOBS=4 \
  -DCMAKE_C_COMPILER=clang \
  -DCMAKE_CXX_COMPILER=clang++

cat <<EOF

Configured at ${BUILD}.

Suggested first build (only what you need to study passes + NVPTX):
  ninja -C ${BUILD} opt llc clang FileCheck llvm-as llvm-dis count not

Full build (much longer, links every tool):
  ninja -C ${BUILD}

Run tests:
  ninja -C ${BUILD} check-llvm-codegen-nvptx
  ninja -C ${BUILD} check-llvm-transforms-instcombine
EOF
