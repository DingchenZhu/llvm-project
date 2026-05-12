# LLVM dev container with NVPTX backend + CUDA toolchain.
#
# Build:   ./docker/build-image.sh
# Start:   ./docker/start.sh
# Enter:   ./docker/enter.sh
# Configure LLVM inside the container:  /work/llvm-project/docker/configure-llvm.sh

ARG CUDA_VERSION=12.6.0
ARG UBUNTU_VERSION=24.04
FROM nvidia/cuda:${CUDA_VERSION}-devel-ubuntu${UBUNTU_VERSION}

ARG DEBIAN_FRONTEND=noninteractive

# Tooling needed to build LLVM/Clang, run lit tests, and develop comfortably.
# - build-essential, cmake, ninja-build, ccache  : build system
# - clang, lld                                    : faster self-host & link
# - python3 + venv + pip                          : lit, update_*_test_checks.py
# - libxml2/edit/ffi/tinfo/ncurses/zlib/zstd-dev : LLVM optional deps
# - git, gdb, file, less, vim-tiny, sudo          : day-to-day
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential \
      cmake \
      ninja-build \
      ccache \
      clang \
      clang-format \
      lld \
      python3 \
      python3-pip \
      python3-venv \
      git \
      gdb \
      file \
      curl \
      ca-certificates \
      pkg-config \
      vim-tiny \
      less \
      sudo \
      libxml2-dev \
      libedit-dev \
      libffi-dev \
      libtinfo-dev \
      libncurses-dev \
      zlib1g-dev \
      libzstd-dev \
      swig \
    && rm -rf /var/lib/apt/lists/*

# Match host uid/gid so bind-mounted files keep correct ownership.
# Pass real values via --build-arg in build-image.sh.
ARG USER_NAME=dev
ARG USER_UID=1000
ARG USER_GID=1000
RUN set -eux; \
    if ! getent group "${USER_GID}" >/dev/null; then \
        groupadd -g "${USER_GID}" "${USER_NAME}"; \
    fi; \
    if getent passwd "${USER_UID}" >/dev/null; then \
        EXISTING_USER=$(getent passwd "${USER_UID}" | cut -d: -f1); \
        if [ "${EXISTING_USER}" != "${USER_NAME}" ]; then \
            usermod -l "${USER_NAME}" -d "/home/${USER_NAME}" -m "${EXISTING_USER}"; \
        fi; \
    else \
        useradd -m -u "${USER_UID}" -g "${USER_GID}" -s /bin/bash "${USER_NAME}"; \
    fi; \
    echo "${USER_NAME} ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/${USER_NAME}; \
    chmod 0440 /etc/sudoers.d/${USER_NAME}; \
    mkdir -p /work /ccache; \
    chown -R "${USER_UID}":"${USER_GID}" /work /ccache

# ccache wrappers come first on PATH so cmake auto-detects them.
ENV CCACHE_DIR=/ccache \
    CCACHE_MAXSIZE=50G \
    PATH=/usr/lib/ccache:${PATH}

USER ${USER_NAME}
WORKDIR /work

CMD ["bash", "-l"]
