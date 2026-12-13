#!/usr/bin/env bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get --error-on=any update
apt-get install -y --no-install-recommends ca-certificates curl sudo
# The published bootstrap deliberately requires an unprivileged caller.
useradd --create-home --user-group --shell /bin/bash image-builder
installer=$(mktemp)
trap 'rm -f "$installer"' EXIT
curl -q -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 10 --max-time 120 \
    https://apt.alj.cx/install -o "$installer"
printf '%s  %s\n' '87b6108f3f8ff8d385213fecfe1c4fbb1c3632aa0699f489d5a1a7573f53de6e' "$installer" | sha256sum -c -
chmod 0644 "$installer"
printf '%s\n' 'image-builder ALL=(root) NOPASSWD: /usr/bin/flock -w 30 /run/pkg-cli-install.lock /bin/sh -s -- /tmp/pkg-cli-bootstrap.*' > /etc/sudoers.d/image-bootstrap
chmod 0440 /etc/sudoers.d/image-bootstrap
visudo -cf /etc/sudoers
runuser -u image-builder -- env HOME=/home/image-builder /bin/sh "$installer"
rm /etc/sudoers.d/image-bootstrap
rm -f /run/pkg-cli-install.lock
userdel --remove image-builder
# No permanent sudo privileges: admin maintenance uses exec --user root.
rm -rf /var/lib/apt/lists/*
