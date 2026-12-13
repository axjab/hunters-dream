#!/usr/bin/env bash
# Exercise built images on ordinary Docker. Set TEST_RUNTIME=kata for a capable host.
# Usage: tests/smoke-images.sh [outpost|forge]... (default: both)
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
roles=("$@")
if (( ${#roles[@]} == 0 )); then
    roles=(outpost forge)
fi
for role in "${roles[@]}"; do
    if [[ $role != outpost && $role != forge ]]; then
        echo "Unknown image '$role'. Usage: tests/smoke-images.sh [outpost|forge]..." >&2
        exit 2
    fi
done
version=$(< "$ROOT/VERSION")
work=$(mktemp -d)
prefix="image-test-$$"
containers=()
volumes=()
cleanup() {
    local status=$? item
    for item in "${containers[@]}"; do
        if (( status != 0 )); then docker logs "$item" >&2 || :; fi
        docker rm -f "$item" >/dev/null 2>&1 || :
    done
    for item in "${volumes[@]}"; do docker volume rm "$item" >/dev/null 2>&1 || :; done
    rm -rf -- "$work"
    exit "$status"
}
trap cleanup EXIT
ssh-keygen -q -t ed25519 -N '' -f "$work/client"
ssh-keygen -q -t ed25519 -N '' -f "$work/admin"
runtime=()
if [[ -n ${TEST_RUNTIME:-} ]]; then
    runtime=(--runtime "$TEST_RUNTIME" --mount "type=bind,src=$ROOT/compose/kata-resolv.conf,dst=/etc/resolv.conf,readonly")
fi
wait_healthy() {
    local name=$1 attempt state
    for ((attempt=0; attempt<60; attempt++)); do
        state=$(docker inspect -f '{{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{end}}' "$name")
        case $state in 'running healthy') return 0;; exited*|*unhealthy) return 1;; esac
        sleep 1
    done
    echo "Timed out waiting for $name" >&2
    return 1
}
start() {
    local name=$1 image=$2 home=$3 keys=$4 workspace=$5
    local admin_mount=()
    if [[ ${6:-} == admin ]]; then
        admin_mount=(--mount "type=bind,src=$work/admin.pub,dst=/run/secrets/admin_authorized_keys,readonly")
    fi
    docker run -d --name "$name" "${runtime[@]}" "${admin_mount[@]}" \
        -p 127.0.0.1::22 \
        --mount "type=bind,src=$work/client.pub,dst=/run/secrets/authorized_keys,readonly" \
        --mount "type=volume,src=$home,dst=/home/agent" \
        --mount "type=volume,src=$keys,dst=/var/lib/ssh" \
        --mount "type=volume,src=$workspace,dst=/workspace" "$image" >/dev/null
    wait_healthy "$name"
}
connect_to() {
    local name=$1 port public_key
    port=$(docker port "$name" 22/tcp); port=${port##*:}
    public_key=$(docker exec "$name" cat /var/lib/ssh/ssh_host_ed25519_key.pub)
    printf '[127.0.0.1]:%s %s\n' "$port" "$public_key" > "$work/known_hosts"
    ssh_options=(-p "$port" -o BatchMode=yes -o IdentitiesOnly=yes -o IdentityAgent=none
        -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=$work/known_hosts")
}
expect_key_rejected() {
    local key=$1 user=$2 message
    if message=$(ssh "${ssh_options[@]}" -i "$key" "$user@127.0.0.1" true 2>&1); then
        echo "Unexpected SSH access for $user" >&2
        return 1
    fi
    [[ $message == *'Permission denied (publickey)'* ]] || { echo "$message" >&2; return 1; }
}
for role in "${roles[@]}"; do
    image="ghcr.io/axjab/$role:$version"
    name="$prefix-$role"
    home="$name-home"; keys="$name-ssh"; workspace="$name-workspace"
    containers+=("$name" "$name-other")
    volumes+=("$home" "$keys" "$workspace" "$name-other-home" "$name-other-ssh" "$name-other-workspace")
    start "$name" "$image" "$home" "$keys" "$workspace" admin
    docker exec --user agent "$name" bash -ec '
        test "$(id -un)" = agent
        test "$HOME" = /home/agent
        test "$(getent passwd agent | cut -d: -f7)" = /bin/bash
        test -r "$HOME/.bashrc"
        test "$(command -v claude)" = /usr/local/bin/claude
        test "$(command -v opencode)" = /usr/local/bin/opencode
        claude --version; opencode --version
        if [ "$IMAGE_ROLE" = forge ]; then
            test "$(command -v codex)" = /usr/local/bin/codex
            codex --version
            grep -q "^codex-cli " /usr/share/environments/agents.txt
        fi
        locale -a | grep -qi en_CA.utf8
        test "$(stat -c %a /tmp)" = 1777
        getent hosts deb.debian.org
        curl -fsSL --connect-timeout 10 --max-time 30 https://deb.debian.org/ -o /dev/null
        printf preserve > "$HOME/persistence-test"
        printf workspace > /workspace/persistence-test
        mkdir -p "$HOME/.local/bin"
        printf "#!/bin/sh\necho local-tool\n" > "$HOME/.local/bin/test-local-tool"
        chmod +x "$HOME/.local/bin/test-local-tool"
    '
    docker exec "$name" bash -ec '
        /usr/sbin/sshd -T | grep -qx "passwordauthentication no"
        /usr/sbin/sshd -T | grep -qx "permitrootlogin no"
        dpkg-query -W core
        if [ "$IMAGE_ROLE" = forge ]; then
            dpkg-query -W core-dev
            hx --version; gh --version; glab --version; node --version; npm --version
            runuser -u agent -- test "$(runuser -u agent -- npm config get prefix)" = /home/agent/.local
        elif dpkg-query -W -f="\${db:Status-Status}" core-dev 2>/dev/null | grep -qx installed; then
            exit 1
        fi
    '
    connect_to "$name"
    result=$(ssh "${ssh_options[@]}" -i "$work/client" agent@127.0.0.1 'printf "%s|%s|%s" "$(id -un)" "$HOME" "$SHELL"')
    [[ $result == 'agent|/home/agent|/bin/bash' ]]
    result=$(ssh "${ssh_options[@]}" -i "$work/admin" admin@127.0.0.1 'printf "%s|%s|%s" "$(id -un)" "$HOME" "$(sudo -n id -u)"')
    [[ $result == 'admin|/home/admin|0' ]]
    expect_key_rejected "$work/client" admin
    expect_key_rejected "$work/admin" agent
    ssh "${ssh_options[@]}" -i "$work/client" agent@127.0.0.1 '! sudo -n /usr/bin/id -u'
    # Interactive login must show IP exactly once; noninteractive SSH above was quiet.
    ssh -tt "${ssh_options[@]}" -i "$work/client" agent@127.0.0.1 'bash --login -ic "exit"' > "$work/login" 2>&1
    [[ $(grep -c '^IP:' "$work/login") == 1 ]]
    if grep -q 'cannot change locale' "$work/login"; then cat "$work/login"; exit 1; fi
    original=$(docker exec "$name" ssh-keygen -lf /var/lib/ssh/ssh_host_ed25519_key.pub)
    start "$name-other" "$image" "$name-other-home" "$name-other-ssh" "$name-other-workspace"
    other=$(docker exec "$name-other" ssh-keygen -lf /var/lib/ssh/ssh_host_ed25519_key.pub)
    [[ ${original%% *} == "${other%% *}" && $original != "$other" ]]
    docker stop -t 10 "$name" >/dev/null
    [[ $(docker inspect -f '{{.State.ExitCode}}' "$name") != 137 ]]
    docker rm "$name" >/dev/null
    start "$name" "$image" "$home" "$keys" "$workspace"
    connect_to "$name"
    expect_key_rejected "$work/admin" admin
    [[ $(docker exec "$name" ssh-keygen -lf /var/lib/ssh/ssh_host_ed25519_key.pub) == "$original" ]]
    docker exec --user agent "$name" bash -lc '
        test "$(cat ~/persistence-test)" = preserve
        test "$(cat /workspace/persistence-test)" = workspace
        test "$(test-local-tool)" = local-tool
        claude --version; opencode --version
        if [ "$IMAGE_ROLE" = forge ]; then
            codex --version
        fi
    '
    printf '%s: SSH, DNS/HTTPS, locale, mounted tools, distinct identity, recreation and shutdown passed.\n' "$role"
done
