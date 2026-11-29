#!/usr/bin/env bash
# Local acceptance test: builds all images; never pushes or enrolls anything.
set -euo pipefail
readonly ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

main() {
    local image tag
    for image in dream outpost workshop; do
        "$ROOT/do/build" "$image"
        tag="ghcr.io/axjab/$image:$(< "$ROOT/versions/$image")"
        docker run --rm --network none "$tag" bash -ec '
            test "$(id -un)" = a
            test -r "$HOME/.bashrc"
            test -r "/usr/share/$DREAM_VARIANT/version"
            command -v hx
            command -v git
            command -v ssh
            test "$(dpkg-query -W -f="\${db:Status-Status}" core)" = installed
            node --version
            npm --version
        '
    done
    docker run --rm --network none "ghcr.io/axjab/dream:$(< "$ROOT/versions/dream")" bash -ec '
        if sudo -n -l >/dev/null 2>&1; then exit 1; fi
        if command -v claude; then exit 1; fi
        if command -v opencode; then exit 1; fi
        if command -v outpost-kindling-status; then exit 1; fi
    '
    docker run --rm --network none "ghcr.io/axjab/outpost:$(< "$ROOT/versions/outpost")" bash -ec '
        command -v outpost-kindling-status
        if command -v claude; then exit 1; fi
        if command -v opencode; then exit 1; fi
    '
    # Cover Workshop's Compose layout by masking the image home.
    docker run --rm --network none --tmpfs /home/a:mode=1777 \
        "ghcr.io/axjab/workshop:$(< "$ROOT/versions/workshop")" bash -ec '
        test "$(command -v claude)" = /usr/local/bin/claude
        test "$(command -v opencode)" = /usr/local/bin/opencode
        claude --version
        opencode --version
        test ! -e /etc/claude-code
        test ! -e /etc/opencode
        test ! -e /opt/workshop
        command -v workshop-doctor
        workshop-doctor --help
        go version
        python3 --version
        if command -v outpost-kindling-status; then exit 1; fi
        if sudo -n -l >/dev/null 2>&1; then exit 1; fi
    '
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
