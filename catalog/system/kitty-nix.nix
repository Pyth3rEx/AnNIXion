# Terminal inside the flake dev shell, where the checks run
{ bodies }:
{
  package = null; # ships with home/apps/kitty.nix, not this module
  name = "Kitty (Nix shell)";
  genericName = "Nix Dev Shell";
  comment = "Terminal inside the flake dev shell, where the checks run";
  description = "Drops into `nix develop` for this flake — nixfmt, statix, deadnix and nil are on PATH there, the same shell CI's lint check runs.";
  docs = "https://sw.kovidgoyal.net/kitty/";
  exec = "nix develop @home@/.dotfiles";
  launch = "named"; # kitty under its own WM_CLASS/app_id
  wmName = "kitty-nix";
  wmClass = "kitty-nix";
  mark = {
    class = "nixenv";
    body = bodies.terminal;
  };
}
