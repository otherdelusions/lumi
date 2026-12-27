let
  widget = id: widgetType: config: {
    inherit id widgetType;
    enabled = true;
    config = {
      syncPositionAcrossScreens = true;
    }
    // config;
  };
in
{
  programs.dux-shell = {
    settings.lockScreenWidgetInstances = [
      (widget "lock_clock" "desktopClock" {
        style = "expressive";
        autoPosition = false;
      })
      (widget "lock_date" "lockDate" { format = "short"; })
      (widget "lock_auth" "lockAuth" {
        style = "expressive";
        profileVisibility = "never";
      })
      (widget "lock_notifications" "lockNotifications" { mode = 2; })
      (widget "lock_status" "lockStatus" { })
    ];

    session.desktopWidgetInstancePositions.lock_date._synced = {
      anchorX = "center";
      x = 0;
      y = 0.25;
    };

    # for some reason dux always saves screen dims
    # even if auto placement is off
    session.lockScreenAutoPositions.eDP-1 = {
      width = 1920;
      height = 1080;
      positions = { };
    };
  };
}
