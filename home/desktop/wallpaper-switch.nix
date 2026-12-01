# home/desktop/wallpaper-switch.nix — annixion-wallpaper, per-monitor hyprpaper cycling.
{ pkgs, ... }:

let
  wallpaperSwitch = pkgs.writeShellApplication {
    name = "annixion-wallpaper";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.jq
      pkgs.findutils
    ];
    text = ''
      usage() {
        cat >&2 <<'USAGE'
      usage: annixion-wallpaper [monitor] [--prev]

      Cycles the given monitor (default: the focused one) to the next image
      in ~/.dotfiles/user/wallpapers, via hyprpaper. --prev goes backward.
      Each monitor tracks its own position independently.

        -h, --help  show this help
      USAGE
      }

      case "''${1:-}" in
        -h | --help)
          usage
          exit 0
          ;;
      esac

      DIR="''${ANNIXION_WALLPAPER_DIR:-$HOME/.dotfiles/user/wallpapers}"
      STATE_DIR="''${XDG_STATE_HOME:-$HOME/.local/state}/annixion-wallpaper"
      mkdir -p "$STATE_DIR"

      MONITOR=""
      STEP=1
      for arg in "$@"; do
        case "$arg" in
          --prev) STEP=-1 ;;
          *) MONITOR="$arg" ;;
        esac
      done

      if [ -z "$MONITOR" ]; then
        MONITOR="$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')"
      fi

      if [ -z "$MONITOR" ]; then
        echo "annixion-wallpaper: could not determine the focused monitor" >&2
        exit 1
      fi

      mapfile -t IMAGES < <(find "$DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) | sort)

      if [ ''${#IMAGES[@]} -eq 0 ]; then
        echo "annixion-wallpaper: no images in $DIR" >&2
        exit 1
      fi

      STATE_FILE="$STATE_DIR/$MONITOR"
      CURRENT="$(cat "$STATE_FILE" 2>/dev/null || true)"
      if [ -z "$CURRENT" ]; then
        # `hyprctl hyprpaper listactive` prints "MONITOR: /path" per line.
        CURRENT="$(hyprctl hyprpaper listactive 2>/dev/null | awk -F ': ' -v m="$MONITOR" '$1 == m { print $2 }')"
      fi

      NEXT_IDX=0
      if [ -n "$CURRENT" ]; then
        for i in "''${!IMAGES[@]}"; do
          if [ "''${IMAGES[$i]}" = "$CURRENT" ]; then
            NEXT_IDX=$(( (i + STEP + ''${#IMAGES[@]}) % ''${#IMAGES[@]} ))
            break
          fi
        done
      fi

      NEXT="''${IMAGES[$NEXT_IDX]}"

      # Recent hyprpaper dropped preload/unload from its IPC entirely: images
      # load on demand, `wallpaper "mon,path"` is the only mutating request.
      hyprctl hyprpaper wallpaper "$MONITOR,$NEXT" >/dev/null

      echo "$NEXT" > "$STATE_FILE"
      echo "annixion-wallpaper: $MONITOR -> $(basename "$NEXT")"
    '';
  };
in
{
  home.packages = [ wallpaperSwitch ];
}
