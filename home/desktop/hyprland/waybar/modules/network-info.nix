# Tunnel classification piggybacks on annixion-vpn-tunnels (system/vpn/cli/tunnels.nix)
# instead of re-guessing interface types here — same source of truth the VPN
# killswitch and the shell banner (home/shell/default.nix's annixion-tunnels) use
#
let
  moduleName = "custom/network-info";
  idxSuffixSh = ''
    idx_suffix=""
    [ -n "''${ANNIXION_WAYBAR_OUTPUT:-}" ] && idx_suffix="-$ANNIXION_WAYBAR_OUTPUT"
  '';
  icon = "󰩟";
  addrRowsAwk = ''
    addr_rows=$(ip -4 addr show scope global 2>/dev/null | awk -v tunnels="$tunnels" '
      /inet/ {
        cidr = $2
        split($NF, a, "@")
        iface = a[length(a)]
        type = "LAN"
        if (index(tunnels, " " iface " ")) {
          type = "VPN"
          # Several providers (Mullvad, ProtonVPN, …) name WireGuard
          # interfaces <country>-<city>-wg-<n>, e.g. ie-dub-wg-102 — same
          # naming assumption the shell banner comment notes (home/shell/default.nix).
          if (match(iface, /^[a-z][a-z]-/))
            type = "VPN(" toupper(substr(iface, 1, 2)) ")"
        }
        else if (iface ~ /^wl/) type = "WiFi"
        else if (iface ~ /^(docker|br-|veth|virbr)/) type = "Docker"
        else if (iface ~ /^tailscale/) type = "Tailscale"
        print type "\t" cidr "\t" iface
      }
    ')
  '';
  tunnelsSh = ''
    tunnels=""
    if command -v annixion-vpn-tunnels >/dev/null 2>&1; then
      tunnels=" $(annixion-vpn-tunnels 2>/dev/null | tr '\n' ' ') "
    fi
  '';
  # The smart-default pick used both at idx 0 (never clicked yet) and as the
  # right-click copy's fallback when the pill is currently minimized.
  smartDefaultSh = ''
    default_iface=$(ip -4 route show default 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="dev") { print $(i+1); exit }}')
    local_ip=$(printf '%s\n' "$addr_rows" | awk -F'\t' -v want="$default_iface" '$3==want{print $2; exit}' | cut -d/ -f1)
    [ -z "$local_ip" ] && local_ip=$(printf '%s\n' "$addr_rows" | awk -F'\t' '$1!~/^VPN/{print $2; exit}' | cut -d/ -f1)
    [ -z "$local_ip" ] && local_ip=$(printf '%s\n' "$addr_rows" | awk -F'\t' '{print $2; exit}' | cut -d/ -f1)
  '';
in
{
  "${moduleName}" = {
    exec = ''
      ${tunnelsSh}
      ${addrRowsAwk}

      proxy_rows=""
      for p in http_proxy https_proxy all_proxy; do
        eval "val=\$$p"
        if [ -n "$val" ]; then
          host=$(printf '%s' "$val" | sed -E 's#^[a-zA-Z]+://##; s#/+$##')
          proxy_rows="$proxy_rows$(printf 'Proxy\t%s\n' "$host")"
        fi
      done

      count=$(printf '%s\n' "$addr_rows" | grep -c .)

      # on-click (below) bumps this file so repeated clicks cycle the pill's
      # displayed address; idx 0 (no clicks yet, or a stale/garbage file)
      # falls back to the smart-default pick. One extra slot (count, i.e.
      # one past the last address) is the minimized icon-only state.
      ${idxSuffixSh}
      idx_file="$XDG_RUNTIME_DIR/waybar-network-info-idx$idx_suffix"
      idx=$(cat "$idx_file" 2>/dev/null)
      if [ -z "$idx" ]; then
        idx=0
      else
        case "$idx" in
          *[!0-9]*) idx=0 ;;
        esac
      fi

      slots=$((count + 1))

      if [ "$idx" -eq 0 ] || [ "$count" -eq 0 ]; then
        ${smartDefaultSh}
        text="${icon} $count · $local_ip"
      else
        pos=$(( (idx - 1) % slots ))
        if [ "$pos" -ge "$count" ]; then
          text="${icon}"
        else
          local_ip=$(printf '%s\n' "$addr_rows" | awk -F'\t' -v want="$pos" 'NR-1==want{print $2; exit}' | cut -d/ -f1)
          text="${icon} $count · $local_ip"
        fi
      fi

      tooltip=$(printf '%s%s' "$addr_rows" "$proxy_rows" | awk -F'\t' 'NF>=2{printf "%s / %s\n", $1, $2}')

      jq -nc --arg text "$text" --arg tooltip "$tooltip" '{text: $text, tooltip: $tooltip}'
    '';
    format = "{}";
    return-type = "json";
    interval = 30;
    signal = 9;
    on-click = ''
      ${idxSuffixSh}
      idx_file="$XDG_RUNTIME_DIR/waybar-network-info-idx$idx_suffix"
      idx=$(cat "$idx_file" 2>/dev/null)
      if [ -z "$idx" ]; then
        idx=0
      else
        case "$idx" in
          *[!0-9]*) idx=0 ;;
        esac
      fi
      echo $((idx + 1)) > "$idx_file" 2>/dev/null
      pkill -RTMIN+9 waybar
    '';
    on-click-right = ''
      ${tunnelsSh}
      ${addrRowsAwk}
      count=$(printf '%s\n' "$addr_rows" | grep -c .)
      [ "$count" -eq 0 ] && exit 0

      ${idxSuffixSh}
      idx_file="$XDG_RUNTIME_DIR/waybar-network-info-idx$idx_suffix"
      idx=$(cat "$idx_file" 2>/dev/null)
      if [ -z "$idx" ]; then
        idx=0
      else
        case "$idx" in
          *[!0-9]*) idx=0 ;;
        esac
      fi

      slots=$((count + 1))
      pos=-1
      [ "$idx" -gt 0 ] && pos=$(( (idx - 1) % slots ))

      if [ "$pos" -ge 0 ] && [ "$pos" -lt "$count" ]; then
        local_ip=$(printf '%s\n' "$addr_rows" | awk -F'\t' -v want="$pos" 'NR-1==want{print $2; exit}' | cut -d/ -f1)
      else
        # idx 0 (never clicked) or currently minimized: copy the
        # smart-default address instead of copying nothing.
        ${smartDefaultSh}
      fi

      [ -n "$local_ip" ] && printf '%s' "$local_ip" | wl-copy
    '';
    on-middle-click = "nm-connection-editor";
  };
}
