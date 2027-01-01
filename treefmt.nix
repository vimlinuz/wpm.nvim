{
  settings.global.excludes = [
    ".agents/skills/find-skills/**"
    ".agents/skills/git-commit/**"
  ];
  projectRootFile = "flake.nix";
  programs = {
    stylua.enable = true;
    nixfmt.enable = true;
    prettier.enable = true;
  };
}
