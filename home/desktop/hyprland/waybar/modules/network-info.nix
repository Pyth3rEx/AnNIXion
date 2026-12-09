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
  # Resolved before addrRowsAwk runs so it can sort the default-route
  defaultIfaceSh = ''
    default_iface=$(ip -4 route show default 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="dev") { print $(i+1); exit }}')
  '';
  addrRowsAwk = ''
    addr_rows=$(ip -4 addr show scope global 2>/dev/null | awk -v tunnels="$tunnels" -v def="$default_iface" '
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
        prio = (iface == def) ? 0 : (type !~ /^VPN/ ? 1 : 2)
        print prio "\t" type "\t" cidr "\t" iface "\t" NR
      }
    ' | sort -t "$(printf '\t')" -k1,1n -k5,5n | cut -f2-4)
  '';
  tunnelsSh = ''
    tunnels=""
    if command -v annixion-vpn-tunnels >/dev/null 2>&1; then
      tunnels=" $(annixion-vpn-tunnels 2>/dev/null | tr '\n' ' ') "
    fi
  '';
in
{
  "${moduleName}" = {
    exec = ''
      ${tunnelsSh}
      ${defaultIfaceSh}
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

      if [ "$count" -eq 0 ]; then
        text="${icon}"
      else
        slots=$((count + 1))
        pos=$((idx % slots))
        if [ "$pos" -eq 0 ]; then
          text="${icon}"
        else
          local_ip=$(printf '%s\n' "$addr_rows" | awk -F'\t' -v want="$((pos - 1))" 'NR-1==want{print $2; exit}' | cut -d/ -f1)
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
      ${defaultIfaceSh}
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
      pos=$((idx % slots))
      row=$pos
      [ "$row" -gt 0 ] && row=$((row - 1))
      local_ip=$(printf '%s\n' "$addr_rows" | awk -F'\t' -v want="$row" 'NR-1==want{print $2; exit}' | cut -d/ -f1)

      [ -n "$local_ip" ] && printf '%s' "$local_ip" | wl-copy
    '';
    on-middle-click = "nm-connection-editor";
  };
}
