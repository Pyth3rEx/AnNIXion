# annixion-cc — a zenity control center for Wi-Fi, Bluetooth and the
# network killswitch — plus a D-Bus handler (org.annixion.MetaKey) that
# splits single from double Meta presses at 400 ms. Nothing calls the
# handler today: kwinrc binds bare Meta straight to plasmashell's
# launcher, in home/desktop/plasma.nix.
{
  pkgs,
  osConfig,
  lib,
  ...
}:

let
  offensiveEnabled = osConfig.annixion.offensiveNet.enable or false;

  py = pkgs.python3.withPackages (
    p: with p; [
      dbus-python
      pygobject3
    ]
  );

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
      ${lib.optionalString offensiveEnabled "        \"offensive\"  \"Offensive Net [$OFFENSIVE]\" \\\n"}        2>/dev/null) || exit 0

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
            esac
    '';
  };

  # ── Meta key D-Bus handler ────────────────────────────────────────────
  metaKeyHandler = pkgs.writeScript "annixion-meta-key-handler" ''
    #!${py}/bin/python3
    import dbus
    import dbus.service
    import dbus.mainloop.glib
    from gi.repository import GLib
    import subprocess
    import time

    DOUBLE_PRESS_MS = 400

    class MetaKeyHandler(dbus.service.Object):
        def __init__(self, bus_name, path):
            super().__init__(bus_name, path)
            self._last  = 0.0
            self._timer = None

        @dbus.service.method("org.annixion.MetaKey",
                             in_signature="", out_signature="")
        def Press(self):
            now        = time.monotonic()
            elapsed_ms = (now - self._last) * 1000

            if self._timer is not None and elapsed_ms < DOUBLE_PRESS_MS:
                # Double press → open kickoff
                GLib.source_remove(self._timer)
                self._timer = None
                self._last  = 0.0
                try:
                    bus   = dbus.SessionBus()
                    shell = bus.get_object("org.kde.plasmashell", "/PlasmaShell")
                    dbus.Interface(shell, "org.kde.PlasmaShell").activateLauncherMenu()
                except Exception:
                    pass
            else:
                # First press — start timer; fire control center if no second press
                self._last = now
                if self._timer is not None:
                    GLib.source_remove(self._timer)
                self._timer = GLib.timeout_add(DOUBLE_PRESS_MS, self._single_press)

        def _single_press(self):
            self._timer = None
            self._last  = 0.0
            subprocess.Popen(["${controlCenter}/bin/annixion-cc"])
            return False   # don't repeat the GLib timeout

    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    session_bus = dbus.SessionBus()
    bus_name    = dbus.service.BusName("org.annixion.MetaKey", session_bus)
    MetaKeyHandler(bus_name, "/MetaKey")
    GLib.MainLoop().run()
  '';

in
{
  home.packages = [ controlCenter ];

  systemd.user.services.annixion-meta-key = {
    Unit = {
      Description = "AnNIXion Meta Key Handler";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${metaKeyHandler}";
      Restart = "on-failure";
      RestartSec = "3s";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
