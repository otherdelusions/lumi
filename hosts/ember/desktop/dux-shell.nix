{ pkgs, ... }:
{
  programs.dux-shell = {
    enable = true;
    excludePackages = with pkgs; [
      matugen
      cava
    ];
  };

  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "niri";
    logs.save = true;
  };
}
