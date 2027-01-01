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
            ];
          };
        }
      );
      formatter = each (_: fmt: fmt.config.build.wrapper);
      checks = each (_: fmt: { formatting = fmt.config.build.check self; });
    };
}
