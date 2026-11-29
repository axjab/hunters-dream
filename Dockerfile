# syntax=docker/dockerfile:1
# Hunter's Dream: common foundation, two independent variants.
FROM node:26-slim AS node

FROM debian:trixie-slim AS dream
ENV EDITOR=hx VISUAL=hx DREAM_VARIANT=dream

# Bootstrap the universal APT repository and core exactly once.
# The temporary sudo rules exist only during this build step.
RUN set -eu; \
    export DEBIAN_FRONTEND=noninteractive; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl sudo; \
    useradd --create-home --user-group --shell /bin/bash a; \
    printf '%s\n' 'a ALL=(root) NOPASSWD: /usr/bin/apt, /usr/bin/apt-get' > /etc/sudoers.d/outpost-apt; \
    chmod 0440 /etc/sudoers.d/outpost-apt; \
    installer=$(mktemp); \
    curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --connect-timeout 10 --max-time 60 --output "$installer" https://apt.alj.cx/install; \
    printf '%s  %s\n' '87b6108f3f8ff8d385213fecfe1c4fbb1c3632aa0699f489d5a1a7573f53de6e' "$installer" | sha256sum -c -; \
    chmod 0644 "$installer"; \
    printf '%s\n' 'a ALL=(root) NOPASSWD: /usr/bin/flock -w 30 /run/pkg-cli-install.lock /bin/sh -s -- /tmp/pkg-cli-bootstrap.*' > /etc/sudoers.d/outpost-bootstrap; \
    chmod 0440 /etc/sudoers.d/outpost-bootstrap; \
    visudo -cf /etc/sudoers; \
    runuser -u a -- /bin/sh "$installer"; \
    rm -f "$installer" /etc/sudoers.d/outpost-bootstrap /etc/sudoers.d/outpost-apt /run/pkg-cli-install.lock; \
    apt-get update; \
    apt-get install -y --no-install-recommends core git jq ripgrep less bash-completion fastfetch openssh-client; \
    command -v hx; \
    rm -rf /var/lib/apt/lists/*

# Node and npm are shared by all three images.
COPY --from=node /usr/local/ /usr/local/

COPY rootfs/dream/ /
COPY versions/dream /usr/share/dream/version
RUN set -eu; \
    chmod 0755 / /etc /etc/bash.d /etc/profile.d /etc/dream /etc/dream/skel \
        /usr /usr/local /usr/local/bin; \
    chmod 0755 /usr/local/bin/dream-entrypoint; \
    chmod 0444 /usr/share/dream/version; \
    install -d -m 0755 /etc/dream/skel/.config; \
    printf '\n# Load shared interactive Bash scripts.\nfor script in /etc/bash.d/*.sh; do\n    [ -r "$script" ] && . "$script"\ndone\n' >> /etc/bash.bashrc; \
    find /home/a -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +

USER a
WORKDIR /home/a
ENTRYPOINT ["/usr/local/bin/dream-entrypoint"]
CMD ["/bin/bash", "--login"]

# Outpost: existing managed-node environment, still WIP.
FROM dream AS outpost
USER root
ENV DREAM_VARIANT=outpost SUDO_EDITOR=hx
COPY rootfs/outpost/ /
COPY versions/outpost /usr/share/outpost/version
COPY dep/nb.sh /tmp/nb-install.sh
RUN set -eu; \
    chmod 0755 / /etc /etc/bash.d /etc/outpost /etc/outpost/kindling.d \
        /usr /usr/lib /usr/lib/outpost-kindling /usr/local /usr/local/bin; \
    chmod 0755 /usr/local/bin/outpost-kindling-status; \
    chmod 0444 /usr/share/outpost/version; \
    ln -s /usr/local/bin/dream-entrypoint /usr/local/bin/outpost-entrypoint; \
    ln -s /etc/dream/skel /etc/outpost/skel; \
    export DEBIAN_FRONTEND=noninteractive; \
    printf '%s\n' 'a ALL=(root) NOPASSWD: /usr/bin/apt, /usr/bin/apt-get' > /etc/sudoers.d/outpost-apt; \
    chmod 0440 /etc/sudoers.d/outpost-apt; \
    printf '%s\n' 'a ALL=(root) NOPASSWD: sudoedit' > /etc/sudoers.d/outpost-edit; \
    chmod 0440 /etc/sudoers.d/outpost-edit; \
    visudo -cf /etc/sudoers; \
    /bin/sh /tmp/nb-install.sh; \
    rm -f /tmp/nb-install.sh; \
    rm -rf /var/lib/apt/lists/*; \
    find /home/a -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
USER a

# Workshop: development environment and AI agents.
FROM dream AS workshop
USER root
ENV DREAM_VARIANT=workshop
COPY versions/workshop /usr/share/workshop/version
COPY rootfs/workshop/ /
RUN set -eu; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        build-essential pkg-config python3 python3-venv python3-pip golang-go \
        shellcheck unzip bubblewrap socat; \
    rm -rf /var/lib/apt/lists/*; \
    chmod 0755 /usr/local/bin/workshop-doctor; \
    chmod 0444 /usr/share/workshop/version; \
    find /home/a -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +; \
    install -d -o a -g a /workspace

# Run the upstream installers as a with a temporary home. Copy the executables
# into the image outside /home/a so the Compose home volume cannot hide them.
RUN set -eu; \
    installer_home=$(mktemp -d); \
    trap 'rm -rf -- "$installer_home"' EXIT; \
    chown a:a "$installer_home"; \
    runuser -u a -- env HOME="$installer_home" \
        XDG_DATA_HOME="$installer_home/.local/share" XDG_CACHE_HOME="$installer_home/.cache" \
        XDG_CONFIG_HOME="$installer_home/.config" XDG_STATE_HOME="$installer_home/.local/state" \
        /bin/bash -e -o pipefail -c \
        'curl -fsSL https://claude.ai/install.sh | bash; \
        curl -fsSL https://opencode.ai/v2/install | bash'; \
    install -m 0755 "$installer_home/.local/bin/claude" /usr/local/bin/claude; \
    install -m 0755 "$installer_home/.opencode/bin/opencode" /usr/local/bin/opencode
USER a
WORKDIR /workspace

# Preserve the historical default when docker build has no --target.
FROM outpost AS default
