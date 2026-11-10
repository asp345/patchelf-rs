{
  description = "Unofficial fork of patchelf, a tool for modifying ELF executables and libraries, rewritten in Rust";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:

    let
      inherit (nixpkgs) lib;

      supportedSystems = [
        "x86_64-linux"
        "i686-linux"
        "aarch64-linux"
      ];
      forAllSystems = lib.genAttrs supportedSystems;

      version = (lib.importTOML ./Cargo.toml).package.version;
      pkgs = nixpkgs.legacyPackages.x86_64-linux;

      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.unions [
          ./COPYING
          ./Cargo.lock
          ./Cargo.toml
          ./README.md
          ./completions
          ./patchelf.1
          ./src
          ./tests
        ];
      };

      patchelfFor = pkgs: pkgs.callPackage ./package.nix { inherit version src; };

    in

    {
      overlays.default = final: prev: {
        patchelf-new-musl = patchelfFor final.pkgsMusl;
        patchelf-new = patchelfFor final;
      };

      hydraJobs = {
        tarball = pkgs.runCommand "patchelf-rs-tarball-${version}" { } ''
          mkdir -p $out/tarballs $out/nix-support
          cp -r ${src} patchelf-rs-${version}
          chmod -R u+w patchelf-rs-${version}
          tar -czf $out/tarballs/patchelf-rs-${version}.tar.gz patchelf-rs-${version}
          tar -cjf $out/tarballs/patchelf-rs-${version}.tar.bz2 patchelf-rs-${version}
          cp ${./README.md} $out/README.md
          for f in $out/tarballs/*; do echo "file source-dist $f" >> $out/nix-support/hydra-build-products; done
          echo "doc readme $out/README.md" >> $out/nix-support/hydra-build-products
        '';

        build = forAllSystems (system: self.packages.${system}.patchelf-rs);

        # To get the mingw compiler from the hydra cache
        inherit (self.packages.x86_64-linux) patchelf-rs-win64;

        release = pkgs.releaseTools.aggregate {
          name = "patchelf-rs-${version}";
          constituents = [
            self.hydraJobs.tarball
            self.hydraJobs.build.x86_64-linux
            self.hydraJobs.build.i686-linux
            # FIXME: add aarch64 emulation to our github action...
            #self.hydraJobs.build.aarch64-linux
          ];
          meta.description = "Release-critical builds";
        };
      };

      checks = forAllSystems (system: {
        build = self.hydraJobs.build.${system};
      });

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            inputsFrom = [ self.packages.${system}.patchelf-rs ];
            packages = [
              pkgs.clippy
              pkgs.rustfmt
              pkgs.lld
              pkgs.mold
            ];
          };
        }
      );

      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          patchelf-rs = patchelfFor pkgs;
          default = self.packages.${system}.patchelf-rs;

          # Statically linked, for use outside Nix.
          patchelf-rs-static = patchelfFor pkgs.pkgsStatic;

          # Tests whether the package cross-compiles.
          patchelf-rs-musl-cross = patchelfFor pkgs.pkgsCross.musl64;
          patchelf-rs-win64 = patchelfFor pkgs.pkgsCross.mingwW64;
        }
        // lib.optionalAttrs (system != "i686-linux") {
          patchelf-rs-musl = patchelfFor pkgs.pkgsMusl;
        }
      );

    };
}
