{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";
    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";
  };
  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
    }:
    let
      lint =
        pkgs:
        pkgs.writeShellApplication {
          name = "wpm-lint";
          runtimeInputs = with pkgs; [
            lua51Packages.luacheck
            statix
            deadnix
            jq
            markdownlint-cli
          ];
          text = ''
            luacheck lua tests --std luajit --read-globals vim --globals vim.o vim.env
            statix check .
            deadnix --fail .
            for file in flake.lock skills-lock.json; do
              jq -e 'type == "object"' "$file" >/dev/null
            done
            # Prettier preserves long paragraphs and aligns tables.
            markdownlint README.md --disable MD013
          '';
        };
      each =
        f:
        nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ] (
          system:
          let
            pkgs = nixpkgs.legacyPackages.${system};
            fmt = treefmt-nix.lib.evalModule pkgs ./treefmt.nix;
          in
          f pkgs fmt
        );
    in
    {
      devShells = each (
        pkgs: fmt: {
          default = pkgs.mkShell {
            inputsFrom = [ fmt.config.build.devShell ];
            packages = with pkgs; [
              git
              neovim
              skills
              (lint pkgs)
            ];
          };
        }
      );
      formatter = each (_: fmt: fmt.config.build.wrapper);
      checks = each (
        pkgs: fmt: {
          formatting = fmt.config.build.check self;
          lint = pkgs.runCommand "wpm-lint" { } ''
            cd ${self}
            ${lint pkgs}/bin/wpm-lint
            touch "$out"
          '';
        }
      );
    };
}
