# syntax=docker/dockerfile:1
ARG BASE_IMAGE
# Single-platform digest of the official MySQL 26.10.0 linux/amd64 runtime.
# Copy only the files needed by a disposable server, not a data directory.
FROM mysql@sha256:5e60d95b45a56d030c67afb4510ab8d22cd8f6d2e6c8acb1b514db6b235163d7 AS mysql-tools
USER root
RUN set -eu; \
    mkdir -p /opt/mysql-ci/usr/sbin /opt/mysql-ci/usr/share; \
    cp -a /usr/sbin/mysqld /opt/mysql-ci/usr/sbin/; \
    cp -a /usr/lib64 /opt/mysql-ci/usr/; \
    cp -a /usr/share/mysql* /opt/mysql-ci/usr/share/; \
    printf '%s\n' 'sha256:5e60d95b45a56d030c67afb4510ab8d22cd8f6d2e6c8acb1b514db6b235163d7' > /opt/mysql-ci/source-digest; \
    chown -R root:root /opt/mysql-ci; \
    chmod -R go-w /opt/mysql-ci; \
    chmod 0444 /opt/mysql-ci/source-digest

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

# Immutable optional MySQL binaries. Test data and server processes are always job-local.
COPY --from=mysql-tools /opt/mysql-ci/ /opt/mysql-ci/
RUN set -eu; \
    /opt/mysql-ci/usr/lib64/ld-linux-x86-64.so.2 \
      --library-path /opt/mysql-ci/usr/lib64:/opt/mysql-ci/usr/lib64/mysql/private \
      /opt/mysql-ci/usr/sbin/mysqld --no-defaults --version | grep -F '26.10.0'

# Leave the general runner PATH unchanged. Only explicitly qualified jobs
# opt into the fixed tool paths.

ENV HOME=/home/runner \
    LANG=C.UTF-8 \
    RUNNER_TOOL_CACHE=/opt/hostedtoolcache \
    AGENT_TOOLSDIRECTORY=/opt/hostedtoolcache
WORKDIR /home/runner
USER runner
