# syntax=docker/dockerfile:1
FROM node:26-trixie-slim AS node
FROM debian:trixie-slim AS common
ARG AGENT_UID=1000
ARG AGENT_GID=1000
ENV LANG=en_CA.UTF-8 HOME=/home/agent \
    NPM_CONFIG_PREFIX=/home/agent/.local \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# Prevent package postinst scripts starting services or creating a shared identity.
RUN printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d && chmod 0755 /usr/sbin/policy-rc.d
COPY build/setup-apt.sh /tmp/setup-apt.sh
RUN /bin/bash /tmp/setup-apt.sh && rm /tmp/setup-apt.sh

# core is authoritative for common dependencies; fail if its version is too old.
RUN apt-get --error-on=any update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends core tini unzip vim-tiny \
    && dpkg --compare-versions "$(dpkg-query -W -f='${Version}' core)" ge 1.2.0 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid "$AGENT_GID" agent \
    && useradd --uid "$AGENT_UID" --gid "$AGENT_GID" --create-home --shell /bin/bash agent \
    && passwd -d agent \
    && useradd --create-home --user-group --shell /bin/bash admin \
    && chmod 0700 /home/admin \
    && printf 'en_CA.UTF-8 UTF-8\nen_US.UTF-8 UTF-8\n' > /etc/locale.gen \
    && locale-gen \
    && rm -f /etc/ssh/ssh_host_* \
    && truncate -s 0 /etc/machine-id \
    && rm -f /var/lib/dbus/machine-id

# The installers use a temporary unprivileged home; only binaries enter the image.
COPY build/install-agents.sh /tmp/install-agents.sh
RUN /bin/bash /tmp/install-agents.sh && rm /tmp/install-agents.sh
COPY rootfs/ /
COPY VERSION /usr/share/environments/version
RUN find /etc/environments /usr/share/environments -type d -exec chmod 0755 {} + \
    && find /etc/environments /usr/share/environments -type f -exec chmod 0644 {} + \
    && chmod 0755 / /etc /etc/default /etc/profile.d /etc/ssh /etc/sudoers.d /usr /usr/local /usr/local/bin /usr/share \
    && chmod 1777 /tmp \
    && chmod 0755 /usr/local/bin/environment-entrypoint /usr/local/bin/environment-health \
    && chmod 0644 /etc/default/locale /etc/npmrc /etc/ssh/sshd_config /etc/profile.d/50-environment.sh \
    && chmod 0440 /etc/sudoers.d/environment-admin \
    && visudo -cf /etc/sudoers \
    && chmod 0444 /usr/share/environments/version \
    && printf '\n. /etc/environments/bashrc\n' >> /etc/bash.bashrc \
    && find /home/agent -mindepth 1 -delete \
    && install -d -o agent -g agent /workspace \
    && install -d -m 0700 /var/lib/ssh
WORKDIR /home/agent
EXPOSE 22 8080
# PID 1 reaps children and forwards termination to sshd and session processes.
ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/usr/local/bin/environment-entrypoint"]
CMD ["sshd"]
HEALTHCHECK --interval=10s --timeout=5s --start-period=10s --retries=3 CMD ["/usr/local/bin/environment-health"]

FROM common AS outpost
ENV IMAGE_ROLE=outpost EDITOR=vi VISUAL=vi

FROM common AS forge
ENV IMAGE_ROLE=forge EDITOR=hx VISUAL=hx
COPY --from=node /usr/local/ /usr/local/
RUN apt-get --error-on=any update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends core-dev \
    && dpkg --compare-versions "$(dpkg-query -W -f='${Version}' core-dev)" ge 0.1.0 \
    && rm -rf /var/lib/apt/lists/* \
    && command -v hx && command -v gh && command -v glab
# Override the per-user npm prefix; keep the package available with a mounted home.
RUN codex_home="$(mktemp -d /run/codex-build.XXXXXX)" \
    && npm install --global --prefix /usr/local --cache "$codex_home/npm-cache" \
        --ignore-scripts --no-audit --no-fund @openai/codex@0.177.4 \
    && chown agent:agent "$codex_home" \
    && runuser -u agent -- env HOME="$codex_home" /usr/local/bin/codex --version \
        >> /usr/share/environments/agents.txt \
    && codex_binary="$(find /usr/local/lib/node_modules/@openai/codex -path '*/vendor/*/bin/codex' -type f)" \
    && sha256sum "$codex_binary" >> /usr/share/environments/agents.txt \
    && rm -rf -- "$codex_home"

# A plain docker build produces the lighter remote image.
FROM outpost AS default
