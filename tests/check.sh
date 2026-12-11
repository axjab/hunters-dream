#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
files=(build/*.sh do/* tests/*.sh rootfs/usr/local/bin/* rootfs/etc/environments/bashrc rootfs/etc/environments/skel/.profile rootfs/etc/environments/skel/.bashrc rootfs/etc/profile.d/*.sh)
for file in "${files[@]}"; do bash -n "$file"; done
if command -v shellcheck >/dev/null 2>&1; then
    shellcheck -x -e SC1091,SC2148 "${files[@]}"
else
    echo 'ShellCheck unavailable; syntax checks only.' >&2
fi
git diff --check
printf 'Static checks passed.\n'
