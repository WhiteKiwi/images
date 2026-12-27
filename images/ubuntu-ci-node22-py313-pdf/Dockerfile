# syntax=docker/dockerfile:1
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

USER root
ARG BASE_IMAGE
ARG SOURCE_REVISION=local
LABEL org.opencontainers.image.source="https://github.com/WhiteKiwi/images" \
      org.opencontainers.image.revision="${SOURCE_REVISION}" \
      org.opencontainers.image.base.name="${BASE_IMAGE}" \
      org.opencontainers.image.description="Non-root Ubuntu Actions runner with pinned Node/Python/PDF tools"

COPY images/ubuntu-ci-node22-py313-pdf/packages.txt /tmp/image-packages.txt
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

# Keep checksum-pinned public runtime archives in build-only scratch. The
# installed tools are root-owned, read-only to jobs and outside writable caches.
COPY images/ubuntu-ci-node22-py313-pdf/toolchain.lock /opt/regline-ci/toolchain.lock
RUN set -eu; \
    scratch=$(mktemp -d); \
    trap 'rm -rf "$scratch"' EXIT; \
    root=/opt/regline-ci; \
    mkdir -p "$root/node" "$root/python" "$root/poppler/fs" "$root/poppler/bin"; \
    while read -r kind sha name url; do \
      case "$kind" in node|python|pip|deb) ;; *) exit 1;; esac; \
      case "$name" in */*|.*|'') exit 1;; esac; \
      case "$url" in https://*) ;; *) exit 1;; esac; \
      test ! -e "$scratch/$name"; \
      curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' --retry 3 "$url" -o "$scratch/$name"; \
      printf '%s  %s\n' "$sha" "$scratch/$name" | sha256sum --check --quiet; \
      case "$kind" in \
        node) tar -xzf "$scratch/$name" --strip-components=1 -C "$root/node";; \
        python) tar -xzf "$scratch/$name" --strip-components=1 -C "$root/python";; \
        pip) "$root/python/bin/python3" -m pip install --no-deps --no-index --no-cache-dir --no-compile "$scratch/$name";; \
        deb) dpkg-deb -x "$scratch/$name" "$root/poppler/fs";; \
      esac; \
      rm -f "$scratch/$name"; \
    done < "$root/toolchain.lock"; \
    for tool in pdftotext pdfinfo; do \
      printf '#!/bin/sh\nLD_LIBRARY_PATH=/opt/regline-ci/poppler/fs/usr/lib/x86_64-linux-gnu exec /opt/regline-ci/poppler/fs/usr/bin/%s "$@"\n' "$tool" > "$root/poppler/bin/$tool"; \
      chmod 0755 "$root/poppler/bin/$tool"; \
    done; \
    if [ ! -e "$root/python/bin/python" ]; then ln -s python3 "$root/python/bin/python"; fi; \
    chown -R root:root "$root"; \
    chmod -R go-w "$root"; \
    chmod 0444 "$root/toolchain.lock"; \
    test "$("$root/node/bin/node" --version)" = v22.24.0; \
    test "$("$root/python/bin/python3" --version)" = 'Python 3.13.18'; \
    "$root/python/bin/python3" -c 'import pip; assert pip.__version__ == "26.2.1"'; \
    "$root/poppler/bin/pdftotext" -v 2>&1 | grep -Fx 'pdftotext version 24.02.0'

ENV PATH=/opt/regline-ci/node/bin:/opt/regline-ci/python/bin:/opt/regline-ci/poppler/bin:${PATH}

ENV HOME=/home/runner \
    LANG=C.UTF-8 \
    RUNNER_TOOL_CACHE=/opt/hostedtoolcache \
    AGENT_TOOLSDIRECTORY=/opt/hostedtoolcache
WORKDIR /home/runner
USER runner
