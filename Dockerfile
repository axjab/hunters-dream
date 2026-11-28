# OUTPOST

# Node.js source
FROM node:26-slim AS node
# Operating system
FROM debian:trixie-slim

ENV EDITOR=hx
ENV VISUAL=hx

# Import Node.js and npm from official image
COPY --from=node /usr/local/ /usr/local/
COPY rootfs/ /
COPY VERSION /usr/share/outpost/version

# Normalize filesystem directory permissions.
RUN set -eu; \
    chmod 0755 / /etc /etc/profile.d /etc/bash.d \
        /etc/outpost /etc/outpost/skel /etc/outpost/kindling.d \
        /usr /usr/lib /usr/lib/outpost-kindling \
        /usr/local /usr/local/bin; \
    chmod 1777 /tmp

# Initialize Outpost user and filesystem
RUN set -eu; \
    useradd --create-home --user-group --shell /bin/bash a; \
    chmod 0755 /usr/local/bin/outpost-entrypoint /usr/local/bin/outpost-kindling-status; \
    install -d -m 0755 /etc/outpost/skel/.config; \
    chmod 0444 /usr/share/outpost/version

# Install system packages and Outpost dependencies.
RUN set -eu; \
    export DEBIAN_FRONTEND=noninteractive; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl sudo; \
    printf '%s\n' 'a ALL=(root) NOPASSWD: /usr/bin/apt, /usr/bin/apt-get' \
        > /etc/sudoers.d/outpost-apt; \
    chmod 0440 /etc/sudoers.d/outpost-apt; \
    installer=$(mktemp); \
    curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --connect-timeout 10 --max-time 60 \
        --output "$installer" https://apt.alj.cx/install; \
    printf '%s  %s\n' '87b6108f3f8ff8d385213fecfe1c4fbb1c3632aa0699f489d5a1a7573f53de6e' "$installer" | sha256sum -c -; \
    chmod 0644 "$installer"; \
    printf '%s\n' 'a ALL=(root) NOPASSWD: /usr/bin/flock -w 30 /run/pkg-cli-install.lock /bin/sh -s -- /tmp/pkg-cli-bootstrap.*' \
        > /etc/sudoers.d/outpost-bootstrap; \
    chmod 0440 /etc/sudoers.d/outpost-bootstrap; \
    visudo -cf /etc/sudoers; \
    runuser -u a -- /bin/sh "$installer"; \
    rm -f "$installer" /etc/sudoers.d/outpost-bootstrap /run/pkg-cli-install.lock; \
    apt-get install -y --no-install-recommends core; \
    /bin/sh /tmp/nb-install.sh; \
    rm -f /tmp/nb-install.sh; \
    printf '\n# Load Outpost interactive Bash scripts.\nfor script in /etc/bash.d/*.sh; do\n    [ -r "$script" ] && . "$script"\ndone\n' >> /etc/bash.bashrc; \
    find /home/a -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +; \
    rm -rf /var/lib/apt/lists/*

USER a
WORKDIR /home/a

ENTRYPOINT ["/usr/local/bin/outpost-entrypoint"]
CMD ["/bin/bash", "--login"]
