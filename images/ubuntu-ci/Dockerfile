# syntax=docker/dockerfile:1
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

USER root
ARG BASE_IMAGE
ARG SOURCE_REVISION=local
LABEL org.opencontainers.image.source="https://github.com/WhiteKiwi/images" \
      org.opencontainers.image.revision="${SOURCE_REVISION}" \
      org.opencontainers.image.base.name="${BASE_IMAGE}" \
      org.opencontainers.image.description="General-purpose non-root Ubuntu Actions runner"

COPY images/ubuntu-ci/packages.txt /tmp/image-packages.txt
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

# Keep the reviewed static suite outside PATH and the mutable hosted tool cache.
RUN set -eu; \
    scratch=$(mktemp -d); \
    trap 'rm -rf "$scratch"' EXIT; \
    root=/opt/whitekiwi/static-v1; \
    mkdir -p "$root/bin"; \
    cd "$scratch"; \
    curl -fsSL --proto '=https' --proto-redir '=https' --retry 3 \
      https://releases.hashicorp.com/terraform/1.15.8/terraform_1.15.8_linux_amd64.zip -o terraform.zip; \
    echo 'd25ce7b6902013ad905db3d2eab0be4cd905887fe88b81a6171b8d5503c31f3d  terraform.zip' | sha256sum -c -; \
    unzip -q terraform.zip -d "$root/bin"; \
    curl -fsSL --proto '=https' --proto-redir '=https' --retry 3 \
      https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_amd64.tar.gz -o lint.tar.gz; \
    echo '8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8  lint.tar.gz' | sha256sum -c -; \
    mkdir "$root/actionlint"; \
    tar -xzf lint.tar.gz -C "$root/actionlint"; \
    ln -s ../actionlint/actionlint "$root/bin/actionlint"; \
    python3 -m venv "$root/venv"; \
    echo 'pip==26.2.1 --hash=sha256:71138adf1f4ca900cdb7d289c21b7494329f2332b6d85f0e1c42108c0384ed3e' > pip.txt; \
    echo 'PyYAML==6.0.3 --hash=sha256:ba1cc08a7ccde2d2ec775841541641e4548226580ab850948cbfda66a1befcdc' > yaml.txt; \
    for lock in pip.txt yaml.txt; do \
      "$root/venv/bin/python" -m pip install --disable-pip-version-check --no-cache-dir --only-binary=:all: --require-hashes -r "$lock"; \
    done; \
    chown -R root:root /opt/whitekiwi; \
    chmod -R go-w /opt/whitekiwi

ENV HOME=/home/runner \
    LANG=C.UTF-8 \
    RUNNER_TOOL_CACHE=/opt/hostedtoolcache \
    AGENT_TOOLSDIRECTORY=/opt/hostedtoolcache
WORKDIR /home/runner
USER runner
