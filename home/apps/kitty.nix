# Replaces Konsole. No "default profile" option like Konsole had — this file only owns the look.
_: {
  programs.kitty = {
    enable = true;
    font = {
      name = "JetBrainsMono Nerd Font";
      size = 10;
    };
    settings = {
      background_opacity = "0.85";
      confirm_os_window_close = 0;
      # kitty caches the last OS window state across launches; without this one fullscreen window infects every new one.
      remember_window_size = "no";

      foreground = "#fcfcfc";
      background = "#232627";
      selection_foreground = "#fcfcfc";
      selection_background = "#1d99f3";
      cursor = "#fcfcfc";

      color0 = "#232627";
      color8 = "#7f8c8d";
      # Breeze's scheme set red == bright-black (#7f8c8d); kitty has no bold-only tier to separate them.
      color1 = "#c0392b";
      color9 = "#c0392b";
      color2 = "#11d116";
      color10 = "#1cdc9a";
      color3 = "#f67400";
      color11 = "#fdbc4b";
      color4 = "#1d99f3";
      color12 = "#3daee9";
      color5 = "#9b59b6";
      color13 = "#8e44ad";
      color6 = "#1abc9c";
      color14 = "#16a085";
      color7 = "#fcfcfc";
      color15 = "#ffffff";
    };
  };

  # Loaded explicitly via --config (binds.nix); kitty has no --profile auto-pickup like Konsole did.
  home.file.".config/kitty/root.conf".text = ''
    include kitty.conf

    foreground #fcecec
    background #301212
    color0    #301212
    color8    #7f8c8d
  '';
}
