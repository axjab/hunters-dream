#!/usr/bin/env bash
set -euo pipefail
installer_home=$(mktemp -d)
trap 'rm -rf -- "$installer_home"' EXIT
chown agent:agent "$installer_home"
# Official native installers: no Node dependency in outpost.
# shellcheck disable=SC2016
runuser -u agent -- env HOME="$installer_home" \
    XDG_DATA_HOME="$installer_home/.local/share" XDG_CACHE_HOME="$installer_home/.cache" \
    XDG_CONFIG_HOME="$installer_home/.config" XDG_STATE_HOME="$installer_home/.local/state" \
    /bin/bash -e -o pipefail -c '
    curl -q -fsSL --connect-timeout 10 --max-time 120 https://claude.ai/install.sh -o "$HOME/claude-install.sh"
    curl -q -fsSL --connect-timeout 10 --max-time 120 https://opencode.ai/v2/install -o "$HOME/opencode-install.sh"
    bash "$HOME/claude-install.sh" stable
    bash "$HOME/opencode-install.sh" --no-modify-path
    '
# install dereferences Claude's version symlink, so no temporary-home link remains.
install -m 0755 "$installer_home/.local/bin/claude" /usr/local/bin/claude
install -m 0755 "$installer_home/.opencode/bin/opencode" /usr/local/bin/opencode
install -d /usr/share/environments
runuser -u agent -- env HOME="$installer_home" /usr/local/bin/claude --version > /usr/share/environments/agents.txt
runuser -u agent -- env HOME="$installer_home" /usr/local/bin/opencode --version >> /usr/share/environments/agents.txt
sha256sum /usr/local/bin/claude /usr/local/bin/opencode >> /usr/share/environments/agents.txt
