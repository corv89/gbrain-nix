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
# Compile the self-contained binary from upstream source (pure Nix)
nix build .#gbrain

# Stage it for the Containerfile and package as OCI image
mkdir -p bin && cp result/bin/* bin/
podman build -t gbrain:local -f Containerfile .
```

`nix develop` still drops you into a shell with podman, skopeo, and bun if you
want to work interactively.

## Bumping GBrain version

Edit `gbrainVersion`/`gbrainRev` in `flake.nix` (tag → commit sha), set both
hashes to `lib.fakeHash`, run `nix build .#gbrain`, and paste the reported
"got:" hashes. Push — CI builds and publishes the new image.

## How it works

1. **`flake.nix`** — `packages.gbrain` fetches `garrytan/gbrain` at a pinned commit (`fetchFromGitHub`), prefetches production `node_modules` from `bun.lock` in a fixed-output derivation, then runs `bun build --compile` to produce a self-contained binary (no Bun runtime needed at runtime). Toolchain is pinned via `flake.lock`.
2. **`Containerfile`** — packages the binary into a minimal Fedora-based image (digest-pinned base) with CA certs and tzdata, running as UID 65534.
3. **CI** (`.github/workflows/build.yml`) — runs `nix build .#gbrain` natively on `ubuntu-24.04` (amd64) and `ubuntu-24.04-arm` (arm64) runners, pushes arch-specific tags, then combines them into a multi-arch manifest.

## License

GBrain itself is MIT-licensed (© Garry Tan). This build tooling is provided as-is.
