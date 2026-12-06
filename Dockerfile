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
