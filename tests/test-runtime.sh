#!/usr/bin/env bash
# Filesystem tests do not need root, Docker, or network access.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source "$ROOT/rootfs/usr/local/bin/environment-entrypoint"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/home" "$work/skel"
printf 'default\n' > "$work/skel/.bashrc"
# Replace only privilege operations; actual file copying and detection still run.
chown() { :; }
runuser() {
    [[ $1 == -u && $2 == agent && $3 == -- ]] || return 99
    shift 3
    if [[ ${deny_write:-0} == 1 && $1 == test ]]; then return 1; fi
    "$@"
}
initialize_home "$work/home" "$work/skel"
cmp "$work/home/.bashrc" "$work/skel/.bashrc"
printf 'custom\n' > "$work/home/.bashrc"
initialize_home "$work/home" "$work/skel"
[[ $(< "$work/home/.bashrc") == custom ]]
mkdir "$work/partial"
printf 'preserve\n' > "$work/partial/file"
initialize_home "$work/partial" "$work/skel"
[[ ! -e "$work/partial/.bashrc" && $(< "$work/partial/file") == preserve ]]
ln -s "$work/home" "$work/link"
if initialize_home "$work/link" "$work/skel" 2>/dev/null; then echo 'Accepted symlink home' >&2; exit 1; fi
deny_write=1
if initialize_home "$work/home" "$work/skel" 2>/dev/null; then echo 'Accepted unwritable home' >&2; exit 1; fi
[[ -z $(bash -c 'source "$1"' _ "$ROOT/rootfs/etc/environments/bashrc") ]]
printf 'Home initialization, preservation, failure paths and quiet shell checks passed.\n'
