{
  description = "mint-iconify: redraw any app icon in the Linux Mint (Mint-Y) style";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs: rec {
        mint-iconify = pkgs.callPackage ./package.nix { };
        default = mint-iconify;
      });

      overlays.default = final: _prev: {
        mint-iconify = final.callPackage ./package.nix { };
      };

      # programs.mint-icons.enable = true;  → the Mint-Custom icon theme, kept up to date at login
      homeManagerModules.default = import ./nix/hm-module.nix;

      checks = forAll (pkgs: {
        shellcheck = pkgs.runCommand "mint-iconify-shellcheck" { nativeBuildInputs = [ pkgs.shellcheck ]; } ''
          shellcheck -S warning ${./bin}/*
          touch $out
        '';
      });

      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [ imagemagick shellcheck ];
        };
      });
    };
}
