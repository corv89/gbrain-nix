# gbrain-nix — reproducible build environment for GBrain (garrytan/gbrain).
#
# GBrain ships pre-built binaries for linux-x64 and darwin-arm64 only. This
# repo builds from source so linux-arm64 (CM5, Orion) is covered too.
#
# The flake provides a devShell with pinned Bun and build tools. The CI
# workflow (.github/workflows/build.yml) enters the shell, compiles the
# self-contained binary, and packages it as an OCI image pushed to GHCR.
#
# Local build:
#   nix develop --command bash scripts/build.sh
#   podman build -t gbrain:local -f Containerfile .
#
# Bump GBrain version: edit GBRAIN_VERSION in scripts/build.sh.

{
  description = "Reproducible build environment for GBrain OCI images";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" ] (system:
      let
        pkgs = import nixpkgs { inherit system; };
      in
      {
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            bun
            git
            podman
            skopeo
            cacert
          ];

          shellHook = ''
            export SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
            echo "gbrain-nix dev shell — run scripts/build.sh to compile"
          '';
        };
      }
    );
}
