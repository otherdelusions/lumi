{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./dux-shell.nix
    ./helium
  ];

  programs = {
    niri.enable = true;
    nautilus-open-any-terminal = {
      enable = true;
      terminal = "foot";
    };
  };

  services = {
    gnome.gcr-ssh-agent.enable = false;

    pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };

    gvfs.enable = true;
  };

  security.rtkit.enable = lib.mkDefault config.services.pipewire.enable;

  nixpkgs.config.allowUnfreePackages = [
    "corefonts"
    "stealthsurf"
    "vista-fonts"
  ];

  fonts.enableDefaultPackages = true;
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    corefonts
    vista-fonts
  ];

  environment.systemPackages = with pkgs; [
    nautilus
    ffmpegthumbnailer
    wl-clipboard
    transmission_4-gtk
  ];
}
