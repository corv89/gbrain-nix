# gbrain-nix

Reproducible build of [GBrain](https://github.com/garrytan/gbrain) as a multi-arch OCI container image.

GBrain upstream ships pre-built binaries for `linux-x64` and `darwin-arm64` only. This repo builds from source so **`linux-arm64`** (Raspberry Pi CM5, Orion, Apple Silicon VMs) is covered too.

## Images

| Tag | Platforms |
|-----|-----------|
| `ghcr.io/corv89/gbrain:latest` | `linux/amd64`, `linux/arm64` (manifest list) |
| `ghcr.io/corv89/gbrain:latest-amd64` | `linux/amd64` |
| `ghcr.io/corv89/gbrain:latest-arm64` | `linux/arm64` |
| `ghcr.io/corv89/gbrain:<version>-<arch>` | Pinned version per arch |

## Usage

```bash
# Pull and run (defaults to `gbrain --help`)
podman pull ghcr.io/corv89/gbrain:latest
podman run --rm ghcr.io/corv89/gbrain:latest --version

# Run as MCP HTTP server (port 8000)
podman run -d --name gbrain \
  -p 127.0.0.1:8000:8000 \
  -v gbrain-data:/data \
  -e DATABASE_URL=postgresql://gbrain:password@postgres:5432/gbrain \
  ghcr.io/corv89/gbrain:latest serve --http
```

## Building locally

```bash
# Enter the Nix dev shell (pinned Bun, podman, tools)
nix develop

# Compile the binary from upstream source
bash scripts/build.sh

# Package as OCI image
podman build -t gbrain:local -f Containerfile .
```

Or without Nix (needs Bun >= 1.3 and podman):

```bash
bash scripts/build.sh
podman build -t gbrain:local -f Containerfile .
```

## Bumping GBrain version

Edit `GBRAIN_VERSION` in `scripts/build.sh` and push. CI builds and publishes the new image.

## How it works

1. **`flake.nix`** — provides a `devShell` with pinned Bun, podman, skopeo, and CA certs via `nixpkgs/nixos-unstable`.
2. **`scripts/build.sh`** — clones `garrytan/gbrain` at a pinned tag, runs `bun install --frozen-lockfile --production`, then `bun build --compile` to produce a self-contained binary (no Bun runtime needed at runtime).
3. **`Containerfile`** — packages the binary into a minimal Fedora-based image with CA certs and tzdata, running as UID 65534.
4. **CI** (`.github/workflows/build.yml`) — builds natively on `ubuntu-24.04` (amd64) and `ubuntu-24.04-arm` (arm64) runners, pushes arch-specific tags, then combines them into a multi-arch manifest.

## License

GBrain itself is MIT-licensed (© Garry Tan). This build tooling is provided as-is.
