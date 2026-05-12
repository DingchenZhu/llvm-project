# LLVM dev container (NVPTX-focused)

Containerized build environment for studying LLVM optimization passes and the
NVPTX backend. Source, build directory, and ccache live on the host so they
survive container rebuilds.

## Host layout

| Purpose | Default                                           | Override via              |
|---------|---------------------------------------------------|---------------------------|
| source  | `<repo root>`                                      | `LLVM_DOCKER_SRC`         |
| build   | `<repo root>/build`                                | `LLVM_DOCKER_BUILD`       |
| ccache  | `$HOME/.ccache`                                    | `LLVM_DOCKER_CCACHE`      |

In the container they are always mounted at `/work/llvm-project`, `/work/build`,
and `/ccache`.

Set machine-specific values in `docker/local.env` (gitignored). Start from
`local.env.example`. Typical reason to override: your `$HOME` is on an NFS
share that the docker daemon (running as root, often root_squashed) cannot
traverse — put the build and ccache somewhere world-traversable instead.

## Quick start

```bash
cd <your-llvm-project-checkout>

# Optional: copy and edit the per-machine config
cp docker/local.env.example docker/local.env
$EDITOR docker/local.env

./docker/build-image.sh       # builds llvm-dev:nvptx (~8 GB, ~10 min first time)
./docker/start.sh             # launches detached container, --gpus all if available
./docker/enter.sh             # interactive shell

# Optional, one-time: install the Claude Code skill that wraps these commands.
./docker/install-skill.sh

# inside the container:
/work/llvm-project/docker/configure-llvm.sh
ninja -C /work/build opt llc clang FileCheck llvm-as llvm-dis count not
```

## Useful commands inside the container

```bash
# verify toolchain
nvcc --version
ptxas --version
clang --version
ccache -s

# IR -> PTX one-liner
clang -x cuda --cuda-gpu-arch=sm_80 --cuda-device-only \
      -S -emit-llvm foo.cu -o foo.dev.ll
/work/build/bin/llc -mcpu=sm_80 foo.dev.ll -o foo.ptx

# pass pipeline inspection
/work/build/bin/opt -print-pipeline-passes -passes='default<O2>' \
  /dev/null -disable-output
```

## Pulling a pre-built image

A pre-built image lives on GHCR:
`https://github.com/users/DingchenZhu/packages/container/package/llvm-dev`

To skip `build-image.sh` and pull directly:

```bash
docker pull ghcr.io/dingchenzhu/llvm-dev:nvptx
docker tag  ghcr.io/dingchenzhu/llvm-dev:nvptx llvm-dev:nvptx
./docker/start.sh
```

If the package is private (the default for newly-pushed images on GHCR), the
owner must flip it to public in the package settings page, or consumers must
`docker login ghcr.io` with a PAT that has `read:packages`.

Caveat: the pulled image was built with a specific host uid/gid baked in
(matched to the original builder). If your host uid/gid differs, bind-mounted
files will appear owned by a UID the container's user doesn't know. Either:

- rebuild locally via `./docker/build-image.sh` (passes your uid/gid), or
- run the container with `--user "$(id -u):$(id -g)"` and drop the
  pre-created user, or
- live with the cosmetic ownership mismatch — read/write usually still works
  because the host paths are world-writable scratch.

## Image contents

* base: `nvidia/cuda:12.6.0-devel-ubuntu24.04` (nvcc, ptxas, cuobjdump)
* build tools: cmake, ninja, ccache, clang, lld, gdb, python3
* LLVM optional deps: libxml2/edit/ffi/tinfo/ncurses/zlib/zstd, swig
* non-root user matching host uid/gid (so bind-mounted files keep ownership)

## Resetting

```bash
docker stop llvm-dev && docker rm llvm-dev   # kill container
docker rmi llvm-dev:nvptx                    # remove image
rm -rf "${LLVM_DOCKER_BUILD:-<repo root>/build}"   # nuke build (keeps source, ccache)
```
