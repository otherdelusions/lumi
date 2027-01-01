{ inputs, pkgs, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) system;
in
{
  imports = [
    ./settings.nix
    ./languages.nix
  ];

  programs.helix = {
    enable = true;
    package = pkgs.steelix;
    defaultEditor = true;

    extraPackages = with pkgs; [
      inputs.nib.packages.${system}.default
      nixfmt
      yamlfmt
    ];
  };
}
