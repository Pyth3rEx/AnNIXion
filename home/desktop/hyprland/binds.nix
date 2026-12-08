# Hyprland's own default chords — share/hypr/hyprland.lua in the package

{
  wayland.windowManager.hyprland.settings = {
    "$mod" = "SUPER";
    "$term" = "konsole";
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

      # Win + L style lock
      "$mod, L, exec, hyprlock"

      # Ends the compositor back to SDDM — switching to Plasma is a logout, not a reboot.
      "$mod, M, exit"
    ];

    bindm = [
      "$mod, mouse:272, movewindow"
      "$mod, mouse:273, resizewindow"
    ];
  };
}
