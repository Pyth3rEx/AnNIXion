# Replaces home-manager's own waybar.service
{ pkgs }:
pkgs.writeShellApplication {
  name = "annixion-waybar-launch";
  runtimeInputs = [
    pkgs.waybar
    pkgs.hyprland
    pkgs.jq
    pkgs.coreutils
  ];
  text = ''
    # home-manager's waybar module writes a *plain array* of bar objects to
    # ~/.config/waybar/config (no .jsonc extension, and the "mainBar" /
    # "centralBar" names used in programs.waybar.settings only exist on the
    # Nix side — they don't survive into the file as object keys). Each bar
    # carries its own "name" field instead (set in default.nix), which is
    # what selects one out of the array below.
    CONFIG="$HOME/.config/waybar/config"
    STYLE="$HOME/.config/waybar/style.css"
    RUNDIR="''${XDG_RUNTIME_DIR:-/tmp}/annixion-waybar"
    mkdir -p "$RUNDIR"

    declare -A PIDS=()
    SIGNATURE=""

    stop_all() {
      for name in "''${!PIDS[@]}"; do
        kill "''${PIDS[$name]}" 2>/dev/null || true
      done
      wait 2>/dev/null || true
      PIDS=()
    }

    cleanup() {
      stop_all
      exit 0
    }
    trap cleanup TERM INT

    # One "<role> <output>" line per connected monitor: the eDP-* panel (if
    # any) is main, laptop or not; everything else is central. No laptop
    # panel at all (a desktop) just promotes whichever output sorts first.
    desired_layout() {
      local names primary
      names=$(hyprctl monitors -j | jq -r '.[].name' | sort)
      [ -z "$names" ] && return 0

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

      printf 'main %s\n' "$primary"
      while IFS= read -r name; do
        [ "$name" = "$primary" ] && continue
        printf 'central %s\n' "$name"
      done <<<"$names"
    }

    spawn() {
      local bar_id="$1" output="$2" cfg
      cfg="$RUNDIR/$bar_id-$output.json"
      jq --arg bar "$bar_id" --arg out "$output" \
        '(map(select(.name == $bar)) | .[0]) + {output: $out}' "$CONFIG" >"$cfg"
      ANNIXION_WAYBAR_OUTPUT="$output" waybar -c "$cfg" -s "$STYLE" &
      PIDS[$output]=$!
    }

    reconcile() {
      local layout signature role name
      layout=$(desired_layout)
      signature=$(printf '%s\n' "$layout" | sort | tr '\n' ';')
      [ "$signature" = "$SIGNATURE" ] && return 0

      stop_all
      while IFS=' ' read -r role name; do
        [ -z "$name" ] && continue
        case "$role" in
          main) spawn mainBar "$name" ;;
          central) spawn centralBar "$name" ;;
        esac
      done <<<"$layout"
      SIGNATURE="$signature"
    }

    while true; do
      reconcile
      sleep 2
    done
  '';
}
