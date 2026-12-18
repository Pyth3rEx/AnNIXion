# Screenshot Utility
_: {
  package = p: p.hyprshot;
  name = "Hyprshot";
  genericName = "Screenshot Utility";
  description = ''
    Hyprshot captures a window, a region or a whole output with the mouse,
    saving to disk and copying to the clipboard at once — built for
    Hyprland specifically, on top of grim/slurp.
  '';
  docs = "https://github.com/Gustash/hyprshot";
  snippets = [
    {
      label = "Select a region";
      command = "hyprshot -m region";
    }
    {
      label = "Capture the active window, clipboard only";
      command = "hyprshot -m window -m active --clipboard-only";
    }
    {
      label = "Capture the whole output";
      command = "hyprshot -m output";
    }
  ];
  exec = "hyprshot -m region";
  launch = "gui"; # runs directly
  mark = {
    class = "utility";
    body = ''
      <path d="M2.4 7.4 7.6 7.2 9.2 4.8h5.6l1.6 2.4 5.2.2c.4 4.4.4 8.8.1 13.2l-19.2.4C2 17.8 2 12.6 2.4 7.4z"/>
      <circle cx="12" cy="13" r="3.6"/>
    '';
  };
}
