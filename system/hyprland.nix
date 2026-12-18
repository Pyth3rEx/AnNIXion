# Hyprland: the only desktop session (#223 — originally offered alongside Plasma, now Plasma itself is gone).
{
  lib,
  ...
}:

{
  programs.hyprland.enable = lib.mkDefault true;

  # home-manager only ships hyprlock's config; the PAM stack behind it is a system concern.
  security.pam.services.hyprlock = { };
}
