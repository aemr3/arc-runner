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
    build-essential clang git curl gh mold rsync \
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/* \
  && gh --version \
  && rsync --version

USER runner

ENV PATH="/home/runner/.cargo/bin:${PATH}"
RUN curl --proto '=https' --tlsv1.2 -fsSL --retry 3 https://sh.rustup.rs -o /tmp/rustup-init.sh \
  && sh /tmp/rustup-init.sh -y --no-modify-path --profile minimal \
    --default-toolchain 1.100.0 --component rustfmt,clippy \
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
