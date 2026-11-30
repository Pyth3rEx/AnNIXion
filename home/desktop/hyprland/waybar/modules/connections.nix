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
    on-click = "konsole -e nmtui";
    on-click-right = "nm-connection-editor";
    on-scroll-up = "nmcli radio wifi on";
    on-scroll-down = "nmcli radio wifi off";
  };
  "custom/network-wired" = {
    exec = ''
      rows=$(nmcli -t -f DEVICE,TYPE,STATE device status 2>/dev/null | awk -F: '$2=="ethernet"')
      active=$(printf '%s\n' "$rows" | awk -F: '$3=="connected"{print;exit}')
      pending=$(printf '%s\n' "$rows" | awk -F: '$3 ~ /^connecting/{print;exit}')

      if [ -n "$active" ]; then
        dev=$(printf '%s' "$active" | cut -d: -f1)
        ip=$(ip -4 -o addr show "$dev" scope global 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1)
        jq -nc --arg dev "$dev" --arg ip "''${ip:-no address}" \
          '{text: "󰌗", class: "ethernet", tooltip: "\($dev) (\($ip))"}'
      elif [ -n "$pending" ]; then
        dev=$(printf '%s' "$pending" | cut -d: -f1)
        jq -nc --arg dev "$dev" '{text: "󱘖", class: "linked", tooltip: "\($dev): negotiating"}'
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
    tooltip-format = "{controller_alias} {status}";
    tooltip-format-connected = "󰐻  {num_connections} Connected:\n{device_enumerate}";
    tooltip-format-enumerate-connected-battery = "󰂱  {device_alias} (󰠠  {device_battery_percentage}%)";
    on-click = "blueman-manager";
    on-click-right = "rfkill toggle bluetooth";
  };
}
