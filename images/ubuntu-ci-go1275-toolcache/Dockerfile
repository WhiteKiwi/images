# syntax=docker/dockerfile:1
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

USER root
ARG BASE_IMAGE
ARG SOURCE_REVISION=local
LABEL org.opencontainers.image.source="https://github.com/WhiteKiwi/images" \
      org.opencontainers.image.revision="${SOURCE_REVISION}" \
      org.opencontainers.image.base.name="${BASE_IMAGE}" \
      org.opencontainers.image.description="Non-root Ubuntu Actions runner with immutable Go 1.27.5 hosted toolcache"

COPY images/ubuntu-ci-go1275-toolcache/toolchain.lock /usr/local/share/whitekiwi/go1275-toolchain.lock
RUN set -eu; \
    scratch=$(mktemp -d); \
    trap 'rm -rf "$scratch"' EXIT; \
    root=/opt/hostedtoolcache; \
    version="$root/go/1.27.5"; \
    target="$version/x64"; \
    test "$RUNNER_TOOL_CACHE" = "$root"; \
    test ! -e "$version"; \
    read -r kind sha name url < /usr/local/share/whitekiwi/go1275-toolchain.lock; \
    test "$kind" = go; \
    test "$name" = go1.27.5.linux-amd64.tar.gz; \
    test "$url" = "https://go.dev/dl/$name"; \
    curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --retry 3 "$url" -o "$scratch/$name"; \
    printf '%s  %s\n' "$sha" "$scratch/$name" | sha256sum --check --quiet; \
    mkdir -p "$target"; \
    tar -xzf "$scratch/$name" --strip-components=1 -C "$target"; \
    test -s "$target/LICENSE"; \
    test "$(GOTOOLCHAIN=local "$target/bin/go" version)" = 'go version go1.27.5 linux/amd64'; \
    touch "$target.complete"; \
    chown -R root:root "$version"; \
    chmod -R go-w "$version"; \
    chmod 0444 "$target.complete" /usr/local/share/whitekiwi/go1275-toolchain.lock; \
    chown root:runner "$root" "$root/go"; \
    chmod 1775 "$root" "$root/go"

# The sticky, group-writable cache parents let ordinary setup actions install
# other tool/version directories without allowing the runner to replace the
# root-owned preinstalled Go version. Inherited PATH and runner contract stay.
USER runner
