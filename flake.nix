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

      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.unions [
          ./COPYING
          ./Cargo.lock
          ./Cargo.toml
          ./ChangeLog.md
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
      overlays.default = final: _prev: {
        patchelf-rs = patchelfFor final;
        patchelf-rs-musl = patchelfFor final.pkgsMusl;
      };

      checks = forAllSystems (system: {
        build = self.packages.${system}.patchelf-rs;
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

          patchelf-rs-tarball = pkgs.runCommand "patchelf-rs-tarball-${version}" { } ''
            mkdir -p $out/tarballs
            cp -r ${src} patchelf-rs-${version}
            chmod -R u+w patchelf-rs-${version}
            tar -czf $out/tarballs/patchelf-rs-${version}.tar.gz patchelf-rs-${version}
            tar -cjf $out/tarballs/patchelf-rs-${version}.tar.bz2 patchelf-rs-${version}
          '';

          # Statically linked, for use outside Nix.
          patchelf-rs-static = patchelfFor pkgs.pkgsStatic;

          # Tests whether the package cross-compiles.
          patchelf-rs-musl-cross = patchelfFor pkgs.pkgsCross.musl64;
          patchelf-rs-win64 = patchelfFor pkgs.pkgsCross.mingw-msvcrt-x86_64;
        }
        // lib.optionalAttrs (system != "i686-linux") {
          patchelf-rs-musl = patchelfFor pkgs.pkgsMusl;
        }
      );

    };
}
