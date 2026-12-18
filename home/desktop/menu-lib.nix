# Exec= resolution shared by every surface that lists the kill-chain catalog
# (apps-menu.nix's .desktop entries, hyprland/vicinae.nix's launcher)
let
  # kitty takes the command directly — no "-e" needed.
  term = cmd: "kitty ${cmd}";
  # --class sets kitty's app_id/WM_CLASS so annixion-raise and the task manager can tell this window from a plain kitty.
  termNamed = wmName: cmd: "kitty --class ${wmName} ${cmd}";
  termHold = cmd: ''kitty zsh -c "export ANNIXION_NO_BANNER=1; ${cmd}; exec zsh"'';
in
homeDirectory: tool:
let
  # Catalog is data and can't reach config, so an exec needing the home dir says @home@, substituted here.
  cmd = builtins.replaceStrings [ "@home@" ] [ homeDirectory ] tool.exec;
in
{
  gui = cmd;
  term = term cmd;
  hold = termHold cmd;
  named = termNamed tool.wmName cmd;
}
.${tool.launch}
