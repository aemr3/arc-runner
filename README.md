# arc-runner

Custom GitHub Actions Runner Controller image published as `ghcr.io/aemr3/arc-runner:latest` for linux/amd64 and linux/arm64.

## Available tools

- Git, curl, and zstd
- GitHub CLI (`gh`)
- GCC, binutils, and Make from `build-essential`
- Clang and the mold linker, for faster Rust linking (`-C link-arg=-fuse-ld=mold` with `clang` as the linker)
- Rust 1.100.1 with Cargo, rustfmt, and Clippy, available to the `runner` user
- Forge v0.2.3 (`FORGE_HOME=/opt/forge`)
- cargo-nextest 0.9.152 (`cargo nextest run`)
- Docker Compose v5.8.1 (`docker compose`)
- Go 1.27.5 (`/usr/local/go`)
- golangci-lint v2.16.0

## Image updates

Pushes to `main` and manual runs on `main` build and publish the image. At 04:15 UTC each day, the deployment workflow compares GitHub’s current runner image digest with the base digest recorded on the published image. A changed base triggers a rebuild against that exact digest.

Configure the ARC scale set to pull `ghcr.io/aemr3/arc-runner:latest` with `imagePullPolicy: Always` so new runner pods pick up published updates. If the DinD configuration explicitly sets the image for `init-dind-externals`, use the same runner image there.
