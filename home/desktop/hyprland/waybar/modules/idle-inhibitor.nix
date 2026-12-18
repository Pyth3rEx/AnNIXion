# Native idle_inhibitor is a per-process toggle; with one waybar per output,
# clicking it on one screen never updated the icon on the others, even
# though Hyprland's own idle-inhibit protocol honours it everywhere.
{ signal }:
{
  "custom/idle-inhibitor" = {
    exec = ''
      if [ -e "''${XDG_RUNTIME_DIR:-/tmp}/annixion-idle-inhibit" ]; then
        printf '{"text":"󰛨","class":"activated","tooltip":"System Focused"}'
      else
        printf '{"text":"󰛩","class":"deactivated","tooltip":"Normal Mode"}'
      fi
    '';
    return-type = "json";
    interval = "once";
    inherit signal;
    on-click = ''
      flag="''${XDG_RUNTIME_DIR:-/tmp}/annixion-idle-inhibit"
      if [ -e "$flag" ]; then rm -f "$flag"; else touch "$flag"; fi
      pkill -RTMIN+${toString signal} waybar
    '';
  };
}
