#!/usr/bin/env bash

set -euo pipefail

readonly ROOT="$(cd -- "$(dirname -- "$BASH_SOURCE")/.." && pwd)"
readonly ENTRYPOINT="$ROOT/rootfs/dream/usr/local/bin/dream-entrypoint"
readonly TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

readonly SKEL="$TMP/skel"
readonly EMPTY_HOME="$TMP/empty-home"
readonly EXISTING_HOME="$TMP/existing-home"

mkdir -p "$SKEL/.config" "$EMPTY_HOME" "$EXISTING_HOME"
: > "$SKEL/.bashrc"
cp "$ROOT/rootfs/dream/etc/dream/skel/.bash_logout" "$SKEL/.bash_logout"
printf 'keep me\n' > "$EXISTING_HOME/sentinel"

HOME="$EMPTY_HOME" DREAM_SKEL_DIR="$SKEL" bash "$ENTRYPOINT" /bin/true

[[ -f "$EMPTY_HOME/.bashrc" ]]
[[ ! -s "$EMPTY_HOME/.bashrc" ]]
[[ -f "$EMPTY_HOME/.bash_logout" ]]
[[ -d "$EMPTY_HOME/.config" ]]
[[ -z "$(find "$EMPTY_HOME/.config" -mindepth 1 -print -quit)" ]]

HOME="$EXISTING_HOME" DREAM_SKEL_DIR="$SKEL" bash "$ENTRYPOINT" /bin/true

[[ -f "$EXISTING_HOME/sentinel" ]]
[[ ! -e "$EXISTING_HOME/.bashrc" ]]
[[ ! -e "$EXISTING_HOME/.bash_logout" ]]
[[ ! -e "$EXISTING_HOME/.config" ]]

printf 'PASS: empty home initialized; existing home left untouched.\n'
