{
  pkgs,
  preferred,
  fallback,
}:
let
  script = pkgs.writeShellApplication {
    name = "annixion-waybar-language";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.jq
    ];
    text = ''
      # Overridable for tests/shell/waybar-language.sh, which points this at
      # a mocked hyprctl — writeShellApplication pins PATH to its own
      # runtimeInputs ahead of anything a caller sets, so a plain PATH
      # override from outside the script can't reach a real session anyway.
      hyprctl="''${HYPRCTL:-hyprctl}"

      preferred="${preferred}"
      fallback="${fallback}"

      devices="$("$hyprctl" devices -j)"

      has_device() {
        [ -n "$1" ] && echo "$devices" | jq -e --arg n "$1" '.keyboards[] | select(.name == $n)' >/dev/null
      }

      if has_device "$preferred"; then
        device="$preferred"
      elif has_device "$fallback"; then
        device="$fallback"
      else
        device="$(echo "$devices" | jq -r '[.keyboards[] | select(.main == true)] | .[0].name // empty')"
      fi

      if [ "''${1:-}" = switch ]; then
        if [ -n "$device" ]; then
          "$hyprctl" switchxkblayout "$device" next
        fi
        exit 0
      fi

      if [ -z "$device" ]; then
        echo "??"
        exit 0
      fi

      layout="$(echo "$devices" | jq -r --arg n "$device" '.keyboards[] | select(.name == $n) | .active_keymap // empty')"

      case "$layout" in
        English*) echo "EN" ;;
        French*) echo "FR" ;;
        "") echo "??" ;;
        *) echo "$layout" ;;
      esac
    '';
  };
in
{
  inherit script;
  module = {
    "custom/language" = {
      exec = "${script}/bin/annixion-waybar-language";
      interval = 3;
      on-click = "${script}/bin/annixion-waybar-language switch";
      tooltip = false;
    };
  };
}
