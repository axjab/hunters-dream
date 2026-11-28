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
        '
    done
    docker run --rm --network none "ghcr.io/axjab/dream:$(< "$ROOT/versions/dream")" bash -ec '
        ! command -v claude
        ! command -v opencode
        ! command -v outpost-kindling-status
    '
    docker run --rm --network none "ghcr.io/axjab/outpost:$(< "$ROOT/versions/outpost")" bash -ec '
        command -v outpost-kindling-status
        node --version
        ! command -v claude
    '
    docker run --rm --network none "ghcr.io/axjab/workshop:$(< "$ROOT/versions/workshop")" bash -ec '
        claude --version
        opencode --version
        go version
        python3 --version
        node --version
        ! command -v outpost-kindling-status
        ! sudo -n true 2>/dev/null
        for skill in bash-engineering repository-review; do
            test -r "/etc/claude-code/.claude/skills/$skill/SKILL.md"
            test -r "/etc/opencode/skills/$skill/SKILL.md"
        done
    '
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
