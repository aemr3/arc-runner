ARG RUNNER_BASE=ghcr.io/actions/actions-runner:latest
FROM ${RUNNER_BASE}

USER root

RUN install -m 0755 -d /etc/apt/keyrings \
  && curl --proto '=https' --tlsv1.2 -fsSL --retry 3 \
    https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
  && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
  && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    > /etc/apt/sources.list.d/github-cli.list \
  && apt-get update \
  && apt-get install -y --no-install-recommends \
    build-essential clang git curl gh mold rsync zstd \
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/* \
  && gh --version \
  && rsync --version \
  && zstd --version

RUN install -d -o runner -g runner -m 0700 /opt/forge

USER runner

ENV FORGE_HOME="/opt/forge" \
    PATH="/opt/forge/bin:/home/runner/.cargo/bin:${PATH}"
RUN curl --proto '=https' --tlsv1.2 -fsSL --retry 3 https://sh.rustup.rs -o /tmp/rustup-init.sh \
  && sh /tmp/rustup-init.sh -y --no-modify-path --profile minimal \
    --default-toolchain 1.100.1 --component rustfmt,clippy \
  && rm /tmp/rustup-init.sh \
  && cargo --version && cargo fmt --version && cargo clippy --version

ARG NEXTEST_VERSION=0.9.152
RUN arch="$(uname -m)" \
  && case "$arch" in x86_64) platform=linux ;; aarch64) platform=linux-arm ;; *) echo "unsupported architecture: $arch" >&2; exit 1 ;; esac \
  && curl --proto '=https' --tlsv1.2 -fsSL --retry 3 "https://get.nexte.st/${NEXTEST_VERSION}/${platform}" \
    | tar -xzf - -C /home/runner/.cargo/bin \
  && cargo nextest --version

ARG SCCACHE_VERSION=0.21.0
ARG SCCACHE_SHA256_X86_64=178e37c0b0d48f8f95f72b6ea9e1f2c1327be93822dc98de36d25c851dc65c80
ARG SCCACHE_SHA256_AARCH64=3665b29aa28a6bf40eb13cbc559a0597822d3cf6c868015de1dacd8372266918
RUN arch="$(uname -m)" \
  && case "$arch" in \
    x86_64) target=x86_64-unknown-linux-musl; sha256="${SCCACHE_SHA256_X86_64}" ;; \
    aarch64) target=aarch64-unknown-linux-musl; sha256="${SCCACHE_SHA256_AARCH64}" ;; \
    *) echo "unsupported architecture: $arch" >&2; exit 1 ;; \
  esac \
  && curl --proto '=https' --tlsv1.2 -fsSL --retry 3 \
    "https://github.com/mozilla/sccache/releases/download/v${SCCACHE_VERSION}/sccache-v${SCCACHE_VERSION}-${target}.tar.gz" \
    -o /tmp/sccache.tar.gz \
  && echo "${sha256}  /tmp/sccache.tar.gz" | sha256sum -c - \
  && tar -xzf /tmp/sccache.tar.gz -C /home/runner/.cargo/bin --strip-components=1 "sccache-v${SCCACHE_VERSION}-${target}/sccache" \
  && chmod 0755 /home/runner/.cargo/bin/sccache \
  && rm /tmp/sccache.tar.gz \
  && sccache --version

USER root

ARG JUST_VERSION=1.59.0
ARG JUST_SHA256_X86_64=409044617b6f06517c1035e55ca38c8c856ff8b650e41bc2aa1ef82d5903a23e
ARG JUST_SHA256_AARCH64=23871b1702bfd550fb5f901778fd4290ecf2ee034a45a889fbe96d89b188086d
RUN arch="$(uname -m)" \
  && case "$arch" in \
    x86_64) target=x86_64-unknown-linux-musl; sha256="${JUST_SHA256_X86_64}" ;; \
    aarch64) target=aarch64-unknown-linux-musl; sha256="${JUST_SHA256_AARCH64}" ;; \
    *) echo "unsupported architecture: $arch" >&2; exit 1 ;; \
  esac \
  && curl --proto '=https' --tlsv1.2 -fsSL --retry 3 \
    "https://github.com/casey/just/releases/download/${JUST_VERSION}/just-${JUST_VERSION}-${target}.tar.gz" \
    -o /tmp/just.tar.gz \
  && echo "${sha256}  /tmp/just.tar.gz" | sha256sum -c - \
  && tar --no-same-owner -xzf /tmp/just.tar.gz -C /usr/local/bin just \
  && chmod 0755 /usr/local/bin/just \
  && rm /tmp/just.tar.gz

USER runner

RUN just --version

ARG TARGETARCH
ARG FORGE_VERSION=0.2.3
ARG FORGE_SHA256_X86_64=6939a0acb84feeb51ce298de09a2f07b8b926da27bd9021d62ca0ac027f6b432
ARG FORGE_SHA256_AARCH64=4d71e975668f456607d8bfdfdc415598e4633df59abc3fd3dbc0e37a62ea125a
RUN case "${TARGETARCH}" in \
    amd64) target=x86_64-unknown-linux-gnu; sha256="${FORGE_SHA256_X86_64}" ;; \
    arm64) target=aarch64-unknown-linux-gnu; sha256="${FORGE_SHA256_AARCH64}" ;; \
    *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
  esac \
  && curl --proto '=https' --tlsv1.2 -fsSL --retry 3 \
    "https://github.com/0xtlt/forge/releases/download/v${FORGE_VERSION}/forge-v${FORGE_VERSION}-${target}.tar.gz" \
    -o /tmp/forge.tar.gz \
  && echo "${sha256}  /tmp/forge.tar.gz" | sha256sum -c - \
  && mkdir -p /tmp/forge-release \
  && tar -xzf /tmp/forge.tar.gz -C /tmp/forge-release \
  && /tmp/forge-release/bin/forge setup --no-download --backend /tmp/forge-release/backend/librustc_codegen_forge.so \
  && rm -rf /tmp/forge-release /tmp/forge.tar.gz \
  && forge --version \
  && forge doctor

USER root

ARG DOCKER_COMPOSE_VERSION=5.8.1
ARG DOCKER_COMPOSE_SHA256_X86_64=cf2713394ca63900da5d00e0be12045634cea93a504e1ab2f2ae24eed7f2d359
ARG DOCKER_COMPOSE_SHA256_AARCH64=e169103deb35aa6633a78eca0a2a0658275d573dd689a33c839c71badfa00cce
RUN arch="$(uname -m)" \
  && case "$arch" in \
    x86_64) sha256="${DOCKER_COMPOSE_SHA256_X86_64}" ;; \
    aarch64) sha256="${DOCKER_COMPOSE_SHA256_AARCH64}" ;; \
    *) echo "unsupported architecture: $arch" >&2; exit 1 ;; \
  esac \
  && install -d -m 0755 /usr/local/lib/docker/cli-plugins \
  && curl --proto '=https' --tlsv1.2 -fsSL --retry 3 \
    "https://github.com/docker/compose/releases/download/v${DOCKER_COMPOSE_VERSION}/docker-compose-linux-${arch}" \
    -o /tmp/docker-compose \
  && echo "${sha256}  /tmp/docker-compose" | sha256sum -c - \
  && install -m 0755 /tmp/docker-compose /usr/local/lib/docker/cli-plugins/docker-compose \
  && rm /tmp/docker-compose

ARG GO_VERSION=1.27.5
ARG GO_SHA256_X86_64=174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91
ARG GO_SHA256_AARCH64=6646f0fca41f88090aef3ebbfc2b93a80b33c329f16f8a140302809eea0ebbdb
RUN arch="$(uname -m)" \
  && case "$arch" in \
    x86_64) target=linux-amd64; sha256="${GO_SHA256_X86_64}" ;; \
    aarch64) target=linux-arm64; sha256="${GO_SHA256_AARCH64}" ;; \
    *) echo "unsupported architecture: $arch" >&2; exit 1 ;; \
  esac \
  && curl --proto '=https' --tlsv1.2 -fsSL --retry 3 \
    "https://go.dev/dl/go${GO_VERSION}.${target}.tar.gz" \
    -o /tmp/go.tar.gz \
  && echo "${sha256}  /tmp/go.tar.gz" | sha256sum -c - \
  && tar --no-same-owner -xzf /tmp/go.tar.gz -C /usr/local go \
  && rm /tmp/go.tar.gz
ENV PATH="/usr/local/go/bin:${PATH}"

ARG GOLANGCI_LINT_VERSION=2.16.0
ARG GOLANGCI_LINT_SHA256_X86_64=9bb2f6f4a1d527a30f4dbf185efcb6435e86578f3bef62eb0a476467ca15e758
ARG GOLANGCI_LINT_SHA256_AARCH64=528fd13315d32c624407cbd1f8e0193cbb469c3911ff5c998fbc5a40091e1066
RUN arch="$(uname -m)" \
  && case "$arch" in \
    x86_64) target=linux-amd64; sha256="${GOLANGCI_LINT_SHA256_X86_64}" ;; \
    aarch64) target=linux-arm64; sha256="${GOLANGCI_LINT_SHA256_AARCH64}" ;; \
    *) echo "unsupported architecture: $arch" >&2; exit 1 ;; \
  esac \
  && curl --proto '=https' --tlsv1.2 -fsSL --retry 3 \
    "https://github.com/golangci/golangci-lint/releases/download/v${GOLANGCI_LINT_VERSION}/golangci-lint-${GOLANGCI_LINT_VERSION}-${target}.tar.gz" \
    -o /tmp/golangci-lint.tar.gz \
  && echo "${sha256}  /tmp/golangci-lint.tar.gz" | sha256sum -c - \
  && tar --no-same-owner -xzf /tmp/golangci-lint.tar.gz -C /usr/local/bin --strip-components=1 "golangci-lint-${GOLANGCI_LINT_VERSION}-${target}/golangci-lint" \
  && chmod 0755 /usr/local/bin/golangci-lint \
  && rm /tmp/golangci-lint.tar.gz

USER runner

RUN docker compose version

RUN go version && golangci-lint --version
