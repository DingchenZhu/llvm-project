#!/usr/bin/env bash
# Symlink docker/skills/llvm-docker into .claude/skills/ so Claude Code can
# pick it up as a project-level skill.
#
# We can't ship the skill directly under .claude/skills/ because upstream
# llvm-project's .gitignore excludes the whole .claude/ tree. The skill's
# source-of-truth lives in docker/skills/, and this script just installs the
# symlink on this checkout.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO_DIR=$(cd "${SCRIPT_DIR}/.." && pwd)

SRC="${SCRIPT_DIR}/skills/llvm-docker"
DEST_DIR="${REPO_DIR}/.claude/skills"
DEST="${DEST_DIR}/llvm-docker"

if [ ! -d "${SRC}" ]; then
  echo "Cannot find skill source at ${SRC}" >&2
  exit 1
fi

mkdir -p "${DEST_DIR}"

if [ -L "${DEST}" ] || [ -e "${DEST}" ]; then
  if [ "$(readlink -f "${DEST}")" = "$(readlink -f "${SRC}")" ]; then
    echo "Skill already installed at ${DEST}"
    exit 0
  fi
  echo "Refusing to overwrite existing ${DEST}." >&2
  echo "Remove it manually if you want to reinstall." >&2
  exit 1
fi

ln -s "../../docker/skills/llvm-docker" "${DEST}"
echo "Installed skill: ${DEST}  ->  ${SRC}"
