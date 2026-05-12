---
name: llvm-docker
description: Launch, enter, and manage the dockerized LLVM build environment defined in the repo's docker/ directory. Use when the user wants to start the LLVM docker container, build LLVM/Clang/NVPTX inside it, run lit tests in it, or manage the image. Paths are not hardcoded — derived from the repo location and per-machine docker/local.env.
---

# llvm-docker

Manage and use the dockerized LLVM build environment shipped with this repo.
The environment is intended for studying and hacking on LLVM optimization
passes and the NVPTX backend (CUDA toolchain included), but is general-purpose
for any LLVM build.

## Files this skill drives

All under `docker/` at the repo root:

| File                    | Purpose                                              |
|-------------------------|------------------------------------------------------|
| `Dockerfile`            | CUDA devel + Ubuntu base + LLVM build deps          |
| `build-image.sh`        | Build the image with host uid/gid baked in          |
| `start.sh`              | Start detached container (idempotent)               |
| `enter.sh`              | `docker exec -it` into the running container        |
| `configure-llvm.sh`     | One-shot cmake configure (X86 + NVPTX)              |
| `local.env.example`     | Template for per-machine path overrides             |
| `local.env`             | Per-machine config — gitignored                     |
| `README.md`             | Human-readable summary                              |

## Path resolution (no hardcoding)

The scripts derive paths in this order (highest priority first):

1. Env vars: `LLVM_DOCKER_SRC`, `LLVM_DOCKER_BUILD`, `LLVM_DOCKER_CCACHE`
2. `docker/local.env` next to the scripts (if present)
3. Built-in defaults:
   - source : the repo root (parent of `docker/`)
   - build  : `<repo root>/build`
   - ccache : `$HOME/.ccache`

In the container these are always mounted at `/work/llvm-project`,
`/work/build`, and `/ccache`.

## When the user asks something like ...

| Intent                                      | Action                                                                                       |
|---------------------------------------------|----------------------------------------------------------------------------------------------|
| "start / launch / spin up the llvm docker"  | If image missing → run `build-image.sh`. Then `start.sh`. Report mount paths printed.        |
| "enter / attach / shell into the container" | Verify running (`docker ps`), then `enter.sh`. Suggest `start.sh` if not running.            |
| "configure / cmake llvm"                    | Inside container: `/work/llvm-project/docker/configure-llvm.sh`.                             |
| "build llvm / build opt / build llc"        | Inside container: `ninja -C /work/build <targets>`. Default targets for studying: `opt llc clang FileCheck llvm-as llvm-dis count not`. |
| "run NVPTX tests"                           | `ninja -C /work/build check-llvm-codegen-nvptx`                                              |
| "run InstCombine tests"                     | `ninja -C /work/build check-llvm-transforms-instcombine`                                     |
| "rebuild the image"                         | `docker rmi llvm-dev:nvptx`, then `build-image.sh`.                                          |
| "where is my build?"                        | Read `LLVM_DOCKER_BUILD` from `docker/local.env`, or compute default; print host + container paths. |
| "stop / kill the container"                 | `docker stop llvm-dev`. Mention `docker rm` if they want to discard.                         |

## Common pitfalls to watch for

- **NFS root_squash**: when the docker daemon can't traverse a bind-mount
  source path (e.g. mode 700 `$HOME` on NFS), `start.sh` will fail with a
  `mkdir ...: permission denied` message. Fix by setting
  `LLVM_DOCKER_BUILD` / `LLVM_DOCKER_CCACHE` to a world-traversable scratch
  volume in `docker/local.env`.
- **First-time setup without local.env**: if `local.env` is missing and the
  defaults won't work (NFS, slow source disk, etc.), prompt the user for
  alternatives before running `start.sh`. Don't silently fall back.
- **GPU optional**: `start.sh` only passes `--gpus all` when
  `nvidia-container-toolkit` is detected. Don't require GPU for build/study
  workflows.
- **Container is detached** running `sleep infinity`. Use `enter.sh` to get
  shells; closing a shell does NOT stop the container.
- **uid mapping**: `build-image.sh` bakes the host uid/gid into the image so
  bind-mounted files keep correct ownership. If the user runs this skill on
  a new host, they must `build-image.sh` again (or use `--build-arg`
  overrides).

## Operational steps

### Bring the environment up from scratch

1. `cd <repo root>`
2. If `docker/local.env` doesn't exist and the defaults look wrong for this
   host (e.g. `$HOME` on NFS), suggest:
   `cp docker/local.env.example docker/local.env && $EDITOR docker/local.env`
3. `docker images llvm-dev:nvptx` — if missing, run `./docker/build-image.sh`.
4. `./docker/start.sh`
5. Inside: `/work/llvm-project/docker/configure-llvm.sh`
6. Inside: `ninja -C /work/build opt llc clang FileCheck llvm-as llvm-dis count not`

### Re-enter an existing environment

1. `docker ps --filter name=llvm-dev`
2. If absent: `./docker/start.sh`
3. `./docker/enter.sh`

### Verify the environment

Run inside the container:
```bash
nvcc --version
ptxas --version
clang --version
/work/build/bin/opt --version 2>/dev/null || echo "build not done yet"
ccache -s
```

## Non-goals

- This skill does not push or pull images to/from a registry. Use `gh` or
  `docker login` + `docker push` manually for that.
- This skill does not modify the upstream LLVM source tree. It only touches
  `docker/` and the container state.
