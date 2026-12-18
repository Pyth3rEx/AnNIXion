# Hyprland's own default chords — share/hypr/hyprland.lua in the package

{
  lib,
  osConfig,
  ...
}:
let
  raise =
    modsAndKey: pattern: command:
    "${modsAndKey}, exec, annixion-raise \"${pattern}\" ${command}";

  profileCfg = osConfig.annixion.firefox.profiles;

  raiseBinds = [
    # ── Heavy use ───────────────────────────────────────────
    (raise "$mod, F1" "kitty" "kitty")
    (raise "$mod, F2" "kitty-root"
      "kitty --class kitty-root --config $HOME/.config/kitty/root.conf sudo -i"
    )
    (raise "$mod, F3" "thunar" "thunar")
  ]
  ++ lib.optional profileCfg.redteam.enable (raise "$mod, F4" "firefox-red" "annixion-redteam")
  ++ lib.optional profileCfg.osint.enable (
    raise "$mod, F5" "firefox-osint"
      ''env MOZ_APP_REMOTINGNAME=firefox-osint annixion-vpn-browser "OSINT"''
  )
  ++ lib.optional profileCfg.puppet.enable (
    raise "$mod, F6" "firefox-puppet"
      ''env MOZ_APP_REMOTINGNAME=firefox-puppet annixion-vpn-browser "Puppet Master"''
  )
  ++ [
    (raise "$mod, F7" "burp*" "burpsuite")
    (raise "$mod, F8" "kitty-msf" "kitty --class kitty-msf msfconsole")
    (raise "$mod, F9" "wireshark" "wireshark")
    # Java sets both WM_CLASS halves to StartupWMClass; Hyprland folds them into one string.
    (raise "$mod, F10" "ghidra*" "ghidra")

    # ── Work ────────────────────────────────────────────────
    (raise "$mod, F11" "vscodium" "codium")
    (raise "$mod, F12" "obsidian" "obsidian")
  ];
in
{
  wayland.windowManager.hyprland.settings = {
    "$mod" = "SUPER";
    "$term" = "kitty";
    "$launcher" = "vicinae toggle";

    bind = [
      "$mod, 1, exec, hyprctl dispatch moveworkspacetomonitor \"1 current\" ; hyprctl dispatch workspace 1"
      "$mod, 2, exec, hyprctl dispatch moveworkspacetomonitor \"2 current\" ; hyprctl dispatch workspace 2"
      "$mod, 3, exec, hyprctl dispatch moveworkspacetomonitor \"3 current\" ; hyprctl dispatch workspace 3"
      "$mod, 4, exec, hyprctl dispatch moveworkspacetomonitor \"4 current\" ; hyprctl dispatch workspace 4"
      "$mod, 5, exec, hyprctl dispatch moveworkspacetomonitor \"5 current\" ; hyprctl dispatch workspace 5"
      "$mod, 6, exec, hyprctl dispatch moveworkspacetomonitor \"6 current\" ; hyprctl dispatch workspace 6"
      "$mod, 7, exec, hyprctl dispatch moveworkspacetomonitor \"7 current\" ; hyprctl dispatch workspace 7"
      "$mod, 8, exec, hyprctl dispatch moveworkspacetomonitor \"8 current\" ; hyprctl dispatch workspace 8"
      "$mod, 9, exec, hyprctl dispatch moveworkspacetomonitor \"9 current\" ; hyprctl dispatch workspace 9"
      "$mod, 0, exec, hyprctl dispatch moveworkspacetomonitor \"10 current\" ; hyprctl dispatch workspace 10"

      "$mod SHIFT, 1, movetoworkspace, 1"
      "$mod SHIFT, 2, movetoworkspace, 2"
      "$mod SHIFT, 3, movetoworkspace, 3"
      "$mod SHIFT, 4, movetoworkspace, 4"
      "$mod SHIFT, 5, movetoworkspace, 5"
      "$mod SHIFT, 6, movetoworkspace, 6"
      "$mod SHIFT, 7, movetoworkspace, 7"
      "$mod SHIFT, 8, movetoworkspace, 8"
      "$mod SHIFT, 9, movetoworkspace, 9"
      "$mod SHIFT, 0, movetoworkspace, 10"

      # Focus movement
      "$mod, up, movefocus, u"
      "$mod, down, movefocus, d"
      "$mod, left, movefocus, l"
      "$mod, right, movefocus, r"

      # Window controls
      "$mod, C, killactive"
      "$mod, V, togglefloating"

      # Launchers
      "$mod, Q, exec, $term"
      "$mod, R, exec, $launcher"

      # Not a raise: annixion-cc is a toggle dialog, not a window to focus.
      "$mod SHIFT, C, exec, annixion-cc"

      # Win + L style lock
      "$mod, L, exec, hyprlock"

      # Region screenshot, straight to the clipboard.
      ", Print, exec, hyprshot -m region --clipboard-only"

      # Ends the compositor and drops back to SDDM.
      "$mod, M, exit"
    ]
    ++ raiseBinds;

    bindm = [
      "$mod, mouse:272, movewindow"
      "$mod, mouse:273, resizewindow"
    ];
  };
}
