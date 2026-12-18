# annixion-cc — a zenity control center for Wi-Fi, Bluetooth, the network
# killswitch and VPN connections.
{
  pkgs,
  osConfig,
  lib,
  ...
}:

let
  offensiveEnabled = osConfig.annixion.offensiveNet.enable or false;
  vpnEnabled = osConfig.annixion.vpnEnforcement.enable or false;

  # ── Control center UI ─────────────────────────────────────────────────
  controlCenter = pkgs.writeShellApplication {
    name = "annixion-cc";
    runtimeInputs = with pkgs; [
      networkmanager # nmcli
      bluez # bluetoothctl
      zenity # dialog UI
      procps # pkill
      systemd # systemctl
      coreutils # timeout
    ];
    text = ''
            case "''${1:-}" in
              -h | --help)
                printf '%s\n' 'usage: annixion-cc

            Opens the AnNIXion control center: Wi-Fi, Bluetooth and the network
            killswitch. Running it again closes an open dialog.

              -h, --help  show this help'
                exit 0
                ;;
            esac

            # Toggle: match the command line, not comm — zenity runs wrapped (.zenity-wrapped).
            if pgrep -f zenity > /dev/null 2>&1; then
              pkill -f zenity
              exit 0
            fi

            WIFI=$(nmcli radio wifi 2>/dev/null || echo "unknown")
            BT_RAW=$(timeout 2 bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}' || true)
            BT=$([ "$BT_RAW" = "yes" ] && echo "on" || echo "off")
            ${lib.optionalString offensiveEnabled ''OFF_RAW=$(systemctl is-active annixion-offensive.service 2>/dev/null || echo inactive); OFFENSIVE=$([ "$OFF_RAW" = active ] && echo on || echo off)''}

            # --hide-column + --print-column replicate kdialog --menu's tag/label pairs.
            CHOICE=$(zenity --list \
              --title "Control Center" --text "AnNIXion Control Center" \
              --column "tag" --column "Entry" --hide-column 1 --print-column 1 \
              "wifi"       "Wi-Fi         [$WIFI]" \
              "bt"         "Bluetooth     [$BT]" \
              "killswitch" "Network Killswitch" \
      ${lib.optionalString offensiveEnabled "        \"offensive\"  \"Offensive Net [$OFFENSIVE]\" \\\n"}${lib.optionalString vpnEnabled "        \"vpn\"        \"VPN\"                       \\\n"}        2>/dev/null) || exit 0

            case "$CHOICE" in
              wifi)
                if [ "$WIFI" = "enabled" ]; then
                  nmcli radio wifi off
                else
                  nmcli radio wifi on
                fi
                ;;
              bt)
                if [ "$BT" = "on" ]; then
                  bluetoothctl power off
                else
                  bluetoothctl power on
                fi
                ;;
              killswitch)
                zenity --question \
                  --title "Network Killswitch" \
                  --text "Kill ALL network interfaces?\nManual reconnect required to restore." 2>/dev/null \
                  && nmcli networking off
                ;;
              ${lib.optionalString offensiveEnabled ''
                offensive)
                          if [ "$OFFENSIVE" = "on" ]; then
                            systemctl stop annixion-offensive.service
                          else
                            zenity --question \
                              --title "Offensive Net" \
                              --text "Arm offensive networking?\nOpens inbound on the VPN interface and enables redirect/MITM.\nReboot or disarm to restore the hardened posture." 2>/dev/null \
                              && systemctl start annixion-offensive.service
                          fi
                          ;;''}
              ${lib.optionalString vpnEnabled ''
                    vpn)
                              STATUS=$(annixion-vpn-status 2>&1 || true)
                              PROFILES=$(nmcli -t -f NAME,TYPE connection show 2>/dev/null \
                                | awk -F: '$2 ~ /^(vpn|wireguard|openvpn)$/{print $1}')
                              ACTIVE=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null \
                                | awk -F: '$2 ~ /^(vpn|wireguard|openvpn)$/{print $1}')

                              ARGS=()
                              while IFS= read -r name; do
                                [ -z "$name" ] && continue
                                if printf '%s\n' "$ACTIVE" | grep -qxF "$name"; then
                                  ARGS+=("disconnect:$name" "Disconnect: $name")
                                else
                                  ARGS+=("connect:$name" "Connect: $name")
                                fi
                              done <<<"$PROFILES"

                              if [ "''${#ARGS[@]}" -eq 0 ]; then
                                zenity --info --title "VPN" \
                                  --text "No NetworkManager VPN connections configured.

                $STATUS" 2>/dev/null || true
                              else
                                VSEL=$(zenity --list \
                                  --title "VPN" --text "$STATUS" \
                                  --column "tag" --column "Entry" --hide-column 1 --print-column 1 \
                                  "''${ARGS[@]}" 2>/dev/null) || exit 0
                                VACT="''${VSEL%%:*}"
                                VPROF="''${VSEL#*:}"
                                case "$VACT" in
                                  connect) nmcli connection up "$VPROF" ;;
                                  disconnect) nmcli connection down "$VPROF" ;;
                                esac
                              fi
                              ;;''}
            esac
    '';
  };
in
{
  home.packages = [ controlCenter ];
}
