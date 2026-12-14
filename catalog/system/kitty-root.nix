# Terminal running a root login shell, on a red background
{ bodies }:
{
  package = null; # ships with home/apps/kitty.nix, not this module
  name = "Kitty (root)";
  genericName = "Root Terminal";
  comment = "Terminal running a root login shell, on a red background";
  description = "A root login shell via `sudo -i`, in a kitty config coloured red so it is never mistaken for an unprivileged terminal.";
  docs = "https://sw.kovidgoyal.net/kitty/";
  # @home@ is menu-lib.nix's substitution; .desktop Exec= isn't shell-interpreted.
  exec = "kitty --class kitty-root --config @home@/.config/kitty/root.conf sudo -i";
  launch = "gui"; # runs directly
  wmClass = "kitty-root";
  mark = {
    class = "elevated";
    body = bodies.terminal;
  };
}
