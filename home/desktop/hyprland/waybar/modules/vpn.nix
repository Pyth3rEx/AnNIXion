# VPN status, read from the same source of truth as the killswitch and network-info.nix.
{ signal }:
{
  "custom/vpn" = {
    exec = ''
      if tunnels=$(annixion-vpn-tunnels 2>/dev/null) && [ -n "$tunnels" ]; then
        count=$(printf '%s\n' "$tunnels" | grep -c .)
        tooltip=$(annixion-vpn-status 2>&1)
        jq -nc --arg c "$count" --arg tip "$tooltip" \
          '{text: "󰌾 \($c)", class: "connected", tooltip: $tip}'
      else
        tooltip=$(annixion-vpn-status 2>&1)
        jq -nc --arg tip "$tooltip" '{text: "󰌿", class: "disconnected", tooltip: $tip}'
      fi
    '';
    return-type = "json";
    interval = 15;
    inherit signal;
    on-click = "annixion-cc";
    # Only a refresh, not a killswitch toggle — too consequential for a misclick.
    on-click-right = "pkill -RTMIN+${toString signal} waybar";
  };
}
