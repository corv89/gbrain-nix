# gbrain-nix — reproducible build of GBrain (garrytan/gbrain) as a
# multi-arch OCI container image.
#
# GBrain ships pre-built binaries for linux-x64 and darwin-arm64 only. This
# flake builds from source, so linux-arm64 (CM5, Orion) is covered too.
#
#   nix build .#gbrain   — compile the self-contained binary into ./result
#   nix develop          — shell with podman/skopeo for image builds
#
# CI (.github/workflows/build.yml) runs `nix build` on native amd64/arm64
# runners, packages the binary with the Containerfile, and pushes to GHCR.
#
# Bump GBrain version: edit gbrainVersion/gbrainRev below (tag → commit
# sha), set both hashes to lib.fakeHash, run `nix build .#gbrain`, and
# paste the reported "got:" hashes.

{
  description = "Reproducible build of GBrain as multi-arch OCI images";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    let
      # garrytan/gbrain @ v0.60.893.0 (tag -> commit 7a75cc0)
      gbrainVersion = "0.60.893.0";
      gbrainRev = "7a75cc05bfc7e82435feeac5cd20de68948e4ca4";

      mkGbrain = pkgs:
        let
          src = pkgs.fetchFromGitHub {
            owner = "garrytan";
            repo = "gbrain";
            rev = gbrainRev;
            hash = "sha256-GFkll91T/g4RzkyEP7SAD244Dt6IIwF5uk/uRtby4GM=";
          };
          # Fixed-output derivation for production node_modules from bun.lock.
          # gbrain's deps are pure JS/WASM (no native addons), so the output
          # is platform-independent and one hash serves all systems.
          bunDeps = pkgs.stdenvNoCC.mkDerivation {
            pname = "gbrain-bun-deps";
            version = gbrainVersion;
            inherit src;
            nativeBuildInputs = [ pkgs.bun pkgs.cacert ];
            outputHashMode = "recursive";
            outputHashAlgo = "sha256";
            outputHash = "sha256-vmRz4BwnIpEtZ+kHETb4us4OyuS7bO4WHPa9BHxm7GE=";
            buildPhase = ''
              runHook preBuild
              export HOME="$TMPDIR"
              export SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
              bun install --frozen-lockfile --production
              runHook postBuild
            '';
            installPhase = ''
              runHook preInstall
              mkdir -p "$out"
              cp -rL node_modules "$out/node_modules"
              runHook postInstall
            '';
          };
        in
        pkgs.stdenvNoCC.mkDerivation {
          pname = "gbrain";
          version = gbrainVersion;
          inherit src;
          nativeBuildInputs = [ pkgs.bun ];
          # the compiled binary embeds bytecode as a blob; stripping breaks it
          dontStrip = true;
          buildPhase = ''
            runHook preBuild
            export HOME="$TMPDIR"
            cp -rL ${bunDeps}/node_modules node_modules
            chmod -R u+w node_modules
            bun build --compile --bytecode --format=esm \
              --no-compile-autoload-bunfig \
              --no-compile-autoload-dotenv \
              --define GBRAIN_DOTENV_AUTOLOAD_OFF=true \
              --define "GBRAIN_BUILD_COMMIT=\"${gbrainRev}\"" \
              --outfile gbrain \
              src/cli.ts src/core/skills/resolver/hook-worker.ts
            runHook postBuild
          '';
          installPhase = ''
            runHook preInstall
            mkdir -p "$out/bin"
            install -Dm0755 gbrain "$out/bin/gbrain"
            tr -d '\n' < VERSION > "$out/bin/VERSION"
            echo "${gbrainRev}" > "$out/bin/COMMIT"
            runHook postInstall
          '';
        };
    in
    flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" ] (system:
      let
        pkgs = import nixpkgs { inherit system; };
      in
      {
        packages.gbrain = mkGbrain pkgs;
        packages.default = self.packages.${system}.gbrain;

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
            echo "gbrain-nix dev shell — nix build .#gbrain to compile, then podman build -f Containerfile ."
          '';
        };
      }
    );
}
