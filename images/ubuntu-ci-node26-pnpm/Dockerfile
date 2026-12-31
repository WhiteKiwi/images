# syntax=docker/dockerfile:1
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

USER root
ARG BASE_IMAGE
ARG SOURCE_REVISION=local
LABEL org.opencontainers.image.source="https://github.com/WhiteKiwi/images" \
      org.opencontainers.image.revision="${SOURCE_REVISION}" \
      org.opencontainers.image.base.name="${BASE_IMAGE}" \
      org.opencontainers.image.description="Non-root Ubuntu Actions runner with pinned Node/pnpm tools"

COPY images/ubuntu-ci-node26-pnpm/packages.txt /tmp/image-packages.txt
RUN apt-get update \
    && xargs -r apt-get install -y --no-install-recommends < /tmp/image-packages.txt \
    && SUDO_FORCE_REMOVE=yes apt-get purge -y sudo \
    && rm -rf /var/lib/apt/lists/* /tmp/image-packages.txt \
    && rm -f /usr/bin/docker /usr/bin/dockerd /usr/bin/docker-init /usr/bin/docker-proxy \
             /usr/bin/containerd /usr/bin/containerd-shim-runc-v2 /usr/bin/ctr /usr/bin/runc \
    && rm -rf /usr/local/lib/docker/cli-plugins \
    && usermod -G '' runner \
    && mkdir -p /home/runner/_work /opt/hostedtoolcache /cache \
    && chown runner:runner /home/runner /home/runner/_work /opt/hostedtoolcache /cache \
    && chmod 0755 /home/runner /home/runner/_work /opt/hostedtoolcache /cache

# Exact public toolchain archives; the job never mutates this installation.
COPY images/ubuntu-ci-node26-pnpm/toolchain.lock /opt/node-pnpm-ci/toolchain.lock
RUN set -eu; \
    scratch=$(mktemp -d); \
    trap 'rm -rf "$scratch"' EXIT; \
    root=/opt/node-pnpm-ci; \
    mkdir -p "$root/node" "$root/bin"; \
    while read -r kind sha name url; do \
      case "$kind" in node|pnpm) ;; *) exit 1;; esac; \
      case "$name" in */*|.*|'') exit 1;; esac; \
      case "$url" in https://*) ;; *) exit 1;; esac; \
      test ! -e "$scratch/$name"; \
      curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --retry 3 "$url" -o "$scratch/$name"; \
      printf '%s  %s\n' "$sha" "$scratch/$name" | sha256sum --check --quiet; \
      case "$kind" in \
        node) tar -xzf "$scratch/$name" --strip-components=1 -C "$root/node";; \
        pnpm) install -m 0755 "$scratch/$name" "$root/bin/pnpm";; \
      esac; \
      rm -f "$scratch/$name"; \
    done < "$root/toolchain.lock"; \
    chown -R root:root "$root"; \
    chmod -R go-w "$root"; \
    chmod 0444 "$root/toolchain.lock"; \
    test "$("$root/node/bin/node" --version)" = v26.15.1; \
    test "$("$root/bin/pnpm" --version)" = 10.34.6

# Additional exact Node version; consumers retain their own pinned selection.
# Keep the full official archive, including its license and npm notices.
COPY images/ubuntu-ci-node26-pnpm/node24.lock /opt/node24-ci/toolchain.lock
RUN set -eu; \
    root=/opt/node24-ci; \
    scratch=$(mktemp -d); \
    trap 'rm -rf "$scratch"' EXIT; \
    mkdir "$root/node"; \
    read -r kind sha name url < "$root/toolchain.lock"; \
    test "$kind" = node; \
    test "$name" = node-v24.21.0-linux-x64.tar.gz; \
    test "$url" = https://nodejs.org/dist/v24.21.0/node-v24.21.0-linux-x64.tar.gz; \
    curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --retry 3 "$url" -o "$scratch/$name"; \
    printf '%s  %s\n' "$sha" "$scratch/$name" | sha256sum --check --quiet; \
    tar -xzf "$scratch/$name" --strip-components=1 -C "$root/node"; \
    test -s "$root/node/LICENSE"; \
    chown -R root:root "$root"; \
    chmod -R go-w "$root"; \
    chmod 0444 "$root/toolchain.lock"; \
    test "$("$root/node/bin/node" --version)" = v24.21.0

# Leave the general runner PATH unchanged. Only explicitly qualified jobs
# opt into the fixed tool paths.

ENV HOME=/home/runner \
    LANG=C.UTF-8 \
    RUNNER_TOOL_CACHE=/opt/hostedtoolcache \
    AGENT_TOOLSDIRECTORY=/opt/hostedtoolcache
WORKDIR /home/runner
USER runner
