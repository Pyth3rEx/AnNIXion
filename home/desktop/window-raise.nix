# annixion-raise, the launch-or-focus helper. hyprctl's IPC replaces wmctrl/xprop, which only saw X11 windows.
{ pkgs, ... }:

let
  raise = pkgs.writeShellApplication {
    name = "annixion-raise";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.jq
    ];
    text = ''
      usage() {
        cat >&2 <<'USAGE'
      usage: annixion-raise <class-glob> <command> [args...]

      Focuses a running window instead of starting a second copy. The glob is
      matched, case-insensitively, against a window's current and initial
      Hyprland class (hyprctl clients -j's "class"/"initialClass" — the
      WM_CLASS for an XWayland client, the app_id for a native Wayland one).
      Repeated calls cycle through the matches; with no match at all, the
      command runs.

        -h, --help  show this help
      USAGE
      }

      case "''${1:-}" in
        -h | --help)
          usage
          exit 0
          ;;
      esac

      if [ $# -lt 2 ]; then
        usage
        exit 64
      fi

      PATTERN="$1"
      shift

      ACTIVE="$(hyprctl activewindow -j 2>/dev/null | jq -r '.address // empty')"
      ACTIVE="''${ACTIVE:-0x0}"

      MATCHES=()
      while IFS=$'\t' read -r addr class initial_class; do
        [ -z "$addr" ] && continue
        shopt -s nocasematch
        # shellcheck disable=SC2053 # unquoted RHS is the glob match, on purpose
        if [[ "$class" == $PATTERN || "$initial_class" == $PATTERN ]]; then
          MATCHES+=("$addr")
        fi
        shopt -u nocasematch
      done < <(hyprctl clients -j | jq -r '.[] | [.address, (.class // ""), (.initialClass // "")] | @tsv')

      if [ ''${#MATCHES[@]} -eq 0 ]; then
        exec "$@"
      fi

      NEXT="''${MATCHES[0]}"
      for i in "''${!MATCHES[@]}"; do
        if [ "''${MATCHES[$i]}" = "$ACTIVE" ]; then
          NEXT="''${MATCHES[$(((i + 1) % ''${#MATCHES[@]}))]}"
          break
        fi
      done

      exec hyprctl dispatch focuswindow "address:$NEXT"
    '';
  };
in
{
  home.packages = [ raise ];
}
