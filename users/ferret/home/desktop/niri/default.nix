{
  imports = [
    ./base.nix
    ./binds.nix
    ./env.nix
  ];

  wayland.windowManager.niri.enable = true;

  services.xsettingsd = {
    enable = true;
    settings =
      let
        dpi = 96;
      in
      {
        "Xft/Antialias" = true;
        "Xft/Hinting" = true;
        "Xft/HintStyle" = "hintslight";
        "Xft/RGBA" = "none";

        "Xft/DPI" = dpi * 1024;
        "Gdk/UnscaledDPI" = dpi * 1024;
        "Gdk/WindowScalingFactor" = 1;
      };
  };
}
