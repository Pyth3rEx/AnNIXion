# GUI monitor arrangement (nwg-displays)
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.annixion.desktop.hyprland.monitors;
  wallpapers = config.annixion.desktop.hyprland.wallpapers;
  monitorsConf = "${config.home.homeDirectory}/.config/hypr/monitors.conf";

  declaredLines = config.wayland.windowManager.hyprland.settings.monitor;
  monitorsConfText = lib.concatMapStringsSep "\n" (line: "monitor = ${line}") declaredLines + "\n";
  monitorsConfSeed = pkgs.writeText "annixion-hypr-monitors.conf" monitorsConfText;

  monitorRoles = pkgs.writeShellApplication {
    name = "annixion-monitor-roles";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.jq
    ];
    text = ''
      primary_wallpaper="${lib.optionalString (wallpapers.primary != null) wallpapers.primary}"
      secondary_wallpapers=(
        ${lib.concatMapStringsSep "\n        " (p: "\"${p}\"") wallpapers.secondaries}
      )

      # exec-once can fire before every output finishes its EDID/mode handshake.
      # Wait for two consecutive reads to agree on the connected count.
      prev_count=""
      tries=10
      while [ "$tries" -gt 0 ]; do
        cur_count=$(hyprctl monitors -j | jq 'length')
        if [ -n "$cur_count" ] && [ "$cur_count" = "$prev_count" ]; then
          break
        fi
        prev_count="$cur_count"
        tries=$((tries - 1))
        sleep 0.5
      done

      names=$(hyprctl monitors -j | jq -r '.[].name' | sort)
      [ -z "$names" ] && exit 0

      primary=""
      while IFS= read -r name; do
        case "$name" in
          eDP-*)
            primary="$name"
            break
            ;;
        esac
      done <<<"$names"
      [ -z "$primary" ] && primary=$(printf '%s\n' "$names" | head -n1)

      hyprctl keyword workspace "1,monitor:$primary" || true

      # hyprpaper is a separate systemd service that may still be starting
      # when exec-once fires this at login — give it a few seconds before
      # giving up on a wallpaper call.
      set_wallpaper() {
        local mon="$1" path="$2" tries=5
        while [ "$tries" -gt 0 ]; do
          hyprctl hyprpaper wallpaper "$mon,$path" 2>/dev/null && return 0
          tries=$((tries - 1))
          sleep 1
        done
        return 1
      }

      if [ -n "$primary_wallpaper" ]; then
        set_wallpaper "$primary" "$primary_wallpaper" || true
      fi

      workspace_n=2
      secondary_idx=0
      while IFS= read -r name; do
        [ "$name" = "$primary" ] && continue
        hyprctl keyword workspace "$workspace_n,monitor:$name" || true
        if [ "$secondary_idx" -lt "''${#secondary_wallpapers[@]}" ] \
          && [ -n "''${secondary_wallpapers[$secondary_idx]}" ]; then
          set_wallpaper "$name" "''${secondary_wallpapers[$secondary_idx]}" || true
        fi
        workspace_n=$((workspace_n + 1))
        secondary_idx=$((secondary_idx + 1))
      done <<<"$names"
    '';
  };
in
{
  options.annixion.desktop.hyprland.monitors.forceReapply = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = ''
      Whether `home-manager switch` always overwrites
      `~/.config/hypr/monitors.conf` with `settings.monitor` from Nix (the
      default), or only seeds that file once and leaves it alone after —
      so a layout dragged into place with nwg-displays (`$mod SHIFT, D`)
      and saved there survives future rebuilds instead of snapping back.

      monitors.conf is sourced after the rest of the config, so whichever
      lines land there win over `settings.monitor` for the same output.
    '';
  };

  options.annixion.desktop.hyprland.wallpapers.primary = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = ''
      Wallpaper path for the primary monitor — the eDP-* laptop panel if
      one is connected, else whichever connector sorts first. Applied by
      role at session start (and on `$mod SHIFT, M`), not by connector
      name, so it survives DP-N renumbering. Unset leaves hyprpaper's own
      default in place.
    '';
  };

  options.annixion.desktop.hyprland.wallpapers.secondaries = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = ''
      Wallpaper paths for every other connected monitor, assigned in
      sorted-connector order (same order workspace 2, 3, … get pinned in).
      Fewer entries than secondary monitors just leaves the rest on
      hyprpaper's default.
    '';
  };

  config = {
    home.packages = [
      pkgs.nwg-displays
      monitorRoles
    ];

    wayland.windowManager.hyprland.settings = {
      bind = [
        "$mod SHIFT, D, exec, nwg-displays"
        "$mod SHIFT, M, exec, annixion-monitor-roles"
      ];

      exec-once = [ "annixion-monitor-roles" ];
    };

    wayland.windowManager.hyprland.extraConfig = ''
      source = ${monitorsConf}
    '';

    home.activation.annixionHyprMonitors = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      $DRY_RUN_CMD mkdir -p "$(dirname "${monitorsConf}")"
      ${
        if cfg.forceReapply then
          ''$DRY_RUN_CMD cp -f "${monitorsConfSeed}" "${monitorsConf}"''
        else
          ''[ -e "${monitorsConf}" ] || $DRY_RUN_CMD cp "${monitorsConfSeed}" "${monitorsConf}"''
      }
    '';
  };
}
