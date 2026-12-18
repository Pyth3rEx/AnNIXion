# Idle daemon — locks the session and blanks the display; Hyprland has no opinion on this itself.
{ lib, ... }:

{
  services.hypridle = {
    enable = lib.mkDefault true;

    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = ''[ -e "''${XDG_RUNTIME_DIR:-/tmp}/annixion-idle-inhibit" ] || hyprlock'';
        after_sleep_cmd = "hyprctl dispatch dpms on";
      };

      listener = [
        {
          timeout = 600;
          on-timeout = ''[ -e "''${XDG_RUNTIME_DIR:-/tmp}/annixion-idle-inhibit" ] || hyprlock'';
        }
        {
          timeout = 900;
          on-timeout = ''[ -e "''${XDG_RUNTIME_DIR:-/tmp}/annixion-idle-inhibit" ] || hyprctl dispatch dpms off'';
          on-resume = "hyprctl dispatch dpms on";
        }
      ];
    };
  };
}
