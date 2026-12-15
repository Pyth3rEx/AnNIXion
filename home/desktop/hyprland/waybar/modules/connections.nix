{
  "custom/network" = {
    format = "󰑩";
    tooltip = false;
  };
  "network#wifi" = {
    interface = "wl*";
    format-wifi = "{icon}";
    format-disconnected = "󰤣";
    format-disabled = "󰤮";
    format-icons = [
      "󰤯"
      "󰤟"
      "󰤢"
      "󰤥"
      "󰤨"
    ];
    tooltip-format-disconnected = "No Connection";
    tooltip-format-disabled = "Wi-Fi is OFF";
    tooltip-format-wifi = "󱄙  {essid} ({signalStrength}%)\n\n󰐻  Freq: {frequency}GHz\n  {bandwidthDownBytes}   {bandwidthUpBytes}";
    # nm-connection-editor only lists saved profiles, not a live scan — nmtui's
    on-click = "kitty nmtui";
    on-click-right = "nm-connection-editor";
    on-scroll-up = "nmcli radio wifi on";
    on-scroll-down = "nmcli radio wifi off";
  };
  "custom/network-wired" = {
    exec = ''
      # Three single-field queries, correlated by position: nmcli -t's colon-escaping breaks awk -F:.
      devs=$(nmcli -g DEVICE device status 2>/dev/null)
      types=$(nmcli -g TYPE device status 2>/dev/null)
      states=$(nmcli -g STATE device status 2>/dev/null)

      active=""
      pending=""
      i=0
      while IFS= read -r dev; do
        i=$((i + 1))
        [ -z "$dev" ] && continue
        type=$(printf '%s\n' "$types" | sed -n "''${i}p")
        [ "$type" = "ethernet" ] || continue
        state=$(printf '%s\n' "$states" | sed -n "''${i}p")
        case "$state" in
          connected)
            active="$dev"
            break
            ;;
          connecting*)
            [ -z "$pending" ] && pending="$dev"
            ;;
        esac
      done <<EOF
      $devs
      EOF

      if [ -n "$active" ]; then
        ip=$(ip -4 -o addr show "$active" scope global 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1)
        jq -nc --arg dev "$active" --arg ip "''${ip:-no address}" \
          '{text: "󰌗", class: "ethernet", tooltip: "\($dev) (\($ip))"}'
      elif [ -n "$pending" ]; then
        jq -nc --arg dev "$pending" '{text: "󱘖", class: "linked", tooltip: "\($dev): negotiating"}'
      else
        printf '{"text":"󰈂","class":"disconnected","tooltip":"No ethernet link"}'
      fi
    '';
    return-type = "json";
    interval = 5;
    on-click = "nm-connection-editor";
  };
  bluetooth = {
    format = "󰂯";
    format-connected = "󰂱";
    format-disabled = "󰂲";
    # Without this, no adapter fell through to plain `format` — reading as "connected" (green).
    format-no-controller = "󰂲";
    tooltip-format = "{controller_alias} {status}";
    tooltip-format-connected = "󰐻  {num_connections} Connected:\n{device_enumerate}";
    tooltip-format-enumerate-connected-battery = "󰂱  {device_alias} (󰠠  {device_battery_percentage}%)";
    tooltip-format-no-controller = "No Bluetooth adapter";
    on-click = "blueman-manager";
    on-click-right = "rfkill toggle bluetooth";
  };
}
