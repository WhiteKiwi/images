# syntax=docker/dockerfile:1
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

USER root
ARG BASE_IMAGE
ARG SOURCE_REVISION=local
LABEL org.opencontainers.image.source="https://github.com/WhiteKiwi/images" \
      org.opencontainers.image.revision="${SOURCE_REVISION}" \
      org.opencontainers.image.base.name="${BASE_IMAGE}" \
      org.opencontainers.image.description="Non-root Ubuntu Actions runner with pinned Go, Gitleaks, Node and pnpm tools"

COPY images/ubuntu-ci-go127/packages.txt /tmp/image-packages.txt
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

# Fixed official toolchain archives, no project dependencies or mutable caches.
# Jobs opt in after checking the marker, versions and non-writable paths, leaving
# the inherited general runner PATH and environment unchanged.
COPY images/ubuntu-ci-go127/toolchain.lock /opt/go-ci/toolchain.lock
RUN set -eu; \
    scratch=$(mktemp -d); \
    trap 'rm -rf "$scratch"' EXIT; \
    root=/opt/go-ci; \
    mkdir -p "$root/bin" "$root/licenses/gitleaks"; \
    while read -r kind sha name url; do \
      case "$kind" in go|gitleaks) ;; *) exit 1;; esac; \
      case "$name" in */*|.*|'') exit 1;; esac; \
      case "$url" in https://*) ;; *) exit 1;; esac; \
      test ! -e "$scratch/$name"; \
      curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --retry 3 "$url" -o "$scratch/$name"; \
      printf '%s  %s\n' "$sha" "$scratch/$name" | sha256sum --check --quiet; \
      case "$kind" in \
        go) tar -xzf "$scratch/$name" -C "$root";; \
        gitleaks) tar -xzf "$scratch/$name" -C "$root/bin" gitleaks; \
          tar -xzf "$scratch/$name" -C "$root/licenses/gitleaks" LICENSE;; \
      esac; \
      rm -f "$scratch/$name"; \
    done < "$root/toolchain.lock"; \
    chown -R root:root "$root"; \
    chmod -R go-w "$root"; \
    chmod 0444 "$root/toolchain.lock"; \
    test "$(GOTOOLCHAIN=local "$root/go/bin/go" version)" = 'go version go1.27.0 linux/amd64'; \
    test "$("$root/bin/gitleaks" version)" = 8.30.1

# Exact Node and pnpm for the same pool's JavaScript jobs, under the same rules.
COPY images/ubuntu-ci-go127/node24.lock /opt/node24-ci/toolchain.lock
RUN set -eu; \
    root=/opt/node24-ci; \
    scratch=$(mktemp -d); \
    trap 'rm -rf "$scratch"' EXIT; \
    mkdir "$root/node" "$root/bin"; \
    while read -r kind sha name url; do \
      curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --retry 3 "$url" -o "$scratch/$name"; \
      printf '%s  %s\n' "$sha" "$scratch/$name" | sha256sum --check --quiet; \
      case "$kind" in \
        node) tar -xzf "$scratch/$name" --strip-components=1 -C "$root/node";; \
        pnpm) install -m 0755 "$scratch/$name" "$root/bin/pnpm";; \
        *) exit 1;; \
      esac; \
    done < "$root/toolchain.lock"; \
    test -s "$root/node/LICENSE"; \
    chown -R root:root "$root"; \
    chmod -R go-w "$root"; \
    chmod 0444 "$root/toolchain.lock"; \
    test "$("$root/node/bin/node" --version)" = v24.21.0; \
    test "$("$root/bin/pnpm" --version)" = 10.34.6

ENV HOME=/home/runner \
    LANG=C.UTF-8 \
    RUNNER_TOOL_CACHE=/opt/hostedtoolcache \
    AGENT_TOOLSDIRECTORY=/opt/hostedtoolcache
WORKDIR /home/runner
USER runner
