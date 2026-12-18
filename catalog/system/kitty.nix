# Terminal Emulator
{ bodies }:
{
  package = null; # ships with home/apps/kitty.nix, not this module
  name = "Kitty";
  genericName = "Terminal Emulator";
  description = "Kitty is a GPU-accelerated, Wayland-native terminal emulator — tabs, split views and the zsh login shell this desktop defaults to.";
  docs = "https://sw.kovidgoyal.net/kitty/";
  exec = "kitty";
  launch = "gui"; # runs directly
  # Ships its own .desktop, which asks for the stock icon name;
  # the mark is installed under that name too or the launcher
  # falls through to an inherited theme.
  aliases = [
    "utilities-terminal" # generic
    "kitty"
  ];
  mark = {
    class = "utility";
    body = bodies.terminal;
  };
}
