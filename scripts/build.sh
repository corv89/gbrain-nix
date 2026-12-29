#!/usr/bin/env bash
# Build the self-contained gbrain binary from upstream source.
# Runs inside `nix develop` (provides bun, git, cacert).
# Output: bin/gbrain — a single statically-linked executable.
set -euo pipefail

GBRAIN_VERSION="${GBRAIN_VERSION:-v0.60.893.0}"
GBRAIN_REPO="https://github.com/garrytan/gbrain.git"
BUILD_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/build"
SRC_DIR="${BUILD_DIR}/src"
OUT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/bin"

rm -rf "${BUILD_DIR}" "${OUT_DIR}"
mkdir -p "${BUILD_DIR}" "${OUT_DIR}"

echo "::group::Fetch gbrain ${GBRAIN_VERSION}"
git clone --depth 1 --branch "${GBRAIN_VERSION}" "${GBRAIN_REPO}" "${SRC_DIR}"
cd "${SRC_DIR}"
COMMIT=$(git rev-parse HEAD)
echo "Commit: ${COMMIT}"
echo "::endgroup::"

echo "::group::Install dependencies"
export BUN_INSTALL="${BUILD_DIR}/bun"
export HOME="${BUILD_DIR}"
mkdir -p "${BUN_INSTALL}" "${HOME}"
bun install --frozen-lockfile --production
echo "::endgroup::"

echo "::group::Compile binary"
bun build --compile --bytecode --format=esm \
  --no-compile-autoload-bunfig \
  --no-compile-autoload-dotenv \
  --define GBRAIN_DOTENV_AUTOLOAD_OFF=true \
  --define "GBRAIN_BUILD_COMMIT=\"${COMMIT}\"" \
  --outfile "${OUT_DIR}/gbrain" \
  src/cli.ts src/core/skills/resolver/hook-worker.ts
echo "::endgroup::"

chmod 0755 "${OUT_DIR}/gbrain"
VERSION=$(cat "${SRC_DIR}/VERSION" | tr -d '\n')
echo "${VERSION}" > "${OUT_DIR}/VERSION"
echo "${COMMIT}" > "${OUT_DIR}/COMMIT"

echo "Built gbrain ${VERSION} (${COMMIT:0:12}) → ${OUT_DIR}/gbrain"
"${OUT_DIR}/gbrain" --version 2>/dev/null || true
