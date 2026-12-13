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

# Make is the main interface: every command must appear in make help and the README.
read -ra commands <<<"$(sed -n 's/^commands := //p' Makefile)"
(( ${#commands[@]} > 0 )) || { echo 'Makefile: no "commands :=" list found.' >&2; exit 1; }
help=$(make --no-print-directory help)
for command in "${commands[@]}"; do
    grep -qE "(^|[^a-z])make $command([^a-z]|$)" <<<"$help" \
        || { echo "make help does not document 'make $command'." >&2; exit 1; }
    grep -qF "\`make $command" README.md \
        || { echo "README.md does not document 'make $command'." >&2; exit 1; }
done
printf 'Static checks passed.\n'
