{ self, ... }:
{
  imports = [
    self.homeManagerModules.dux-shell
    ./settings.nix
    ./niri.nix
    ./lock.nix
  ];

  programs.dux-shell.enable = true;
}
