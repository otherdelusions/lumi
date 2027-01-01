{
  inputs,
  self,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) system;
in
{
  imports = [
    self.homeManagerModules.helium
    ./preferences.nix
    ./flags.nix
  ];

  programs.helium = {
    enable = true;
    package = inputs.helium.packages.${system}.default;
  };
}
