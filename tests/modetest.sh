#!/usr/bin/env bash
set -eu

baseline=$(mktemp)
trap 'rm -f "$baseline"' EXIT

docker run --rm \
    --entrypoint /bin/sh \
    debian:trixie-slim@sha256:a72b4433de1cf7d6bae0c4cee74d0547f58601a643b3375f070c51600d63b6b2 \
    -c 'find / -type d -printf "%P\t%m\n"' > "$baseline"

printf '%-35s %-12s %-12s %s\n' \
    DIRECTORY ROOTFS DEBIAN RESULT

for overlay in rootfs/dream rootfs/outpost rootfs/workshop; do
printf '\nOverlay: %s\n' "$overlay"
find "$overlay" -type d -printf '%P\t%m\n' |
awk -F '\t' '
    NR == FNR {
        debian[$1] = $2
        next
    }
    {
        path = $1
        mode = $2

        if (path in debian) {
            expected = debian[path]
            result = (mode == expected) ? "MATCH" : "MISMATCH"
        } else {
            expected = "N/A"
            result = "CUSTOM"
        }

        printf "%-35s %-12s %-12s %s\n",
            "/" path, mode, expected, result
    }
' "$baseline" -
done
