# Hyprland has no polkit agent of its own; without one, pkexec prompts silently fail.
{ pkgs, ... }:
{
  wayland.windowManager.hyprland.settings.exec-once = [
    "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent"
  ];
}
