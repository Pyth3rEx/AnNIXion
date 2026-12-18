# Desktop session: Hyprland, SDDM.
{
  lib,
  pkgs,
  ...
}:

{
  options.annixion.desktop.compositing = lib.mkOption {
    type = lib.types.bool;
    default = false;
    example = true;
    description = ''
      Let Hyprland composite the desktop.

      Off by default because the deployment target is a Hyper-V guest,
      where `hyperv_drm` gives a KMS display device and no render node:
      every frame is then rasterized by llvmpipe, which costs about
      three quarters of a core continuously (#167). Check for a node with
      `ls /dev/dri/renderD*` — if one exists, the GPU does that work
      instead and there is no reason to leave this off.

      On buys back blur, desktop animations and tear-free output. Off
      loses those; Hyprland's own dwindle tiling and the waybar panel are
      unaffected, and the panel's adaptive opacity renders opaque.

      Read by home/desktop/hyprland/workspace.nix, which writes the
      generated hyprland.conf.
    '';
  };

  config = {
    # ── Display & desktop — Hyprland ────────────────────────────────────
    services = {
      xserver.enable = lib.mkDefault true;
      displayManager.sddm.enable = lib.mkDefault true;
      displayManager.defaultSession = "hyprland";

      # A Wayland greeter handing off to an X11 session is never reaped, and
      # its scope holds a second compositor for the whole uptime (#165) —
      # moot now that Hyprland (Wayland-only) is the only session, but left
      # explicit rather than reverting to the SDDM default.
      displayManager.sddm.wayland.enable = false;

      # desktopManager.plasma6 used to default all three of these on;
      # Hyprland's own NixOS module carries no such default, so without
      # this, USB mounting (through Thunar), the waybar battery module and
      # Thunar's removable-device sidebar all silently stop working.
      udisks2.enable = lib.mkDefault true;
      upower.enable = lib.mkDefault true;
      gvfs.enable = lib.mkDefault true;
    };

    # ── Extras not pulled in automatically ─────────────────────────────────
    environment.systemPackages = with pkgs; [
      xarchiver
      galculator
      qdirstat
    ];

    # ── Default applications ──────────────────────────────────────────────
    xdg.mime.defaultApplications = {
      "text/html" = "firefox-osint.desktop";
      "x-scheme-handler/http" = "firefox-osint.desktop";
      "x-scheme-handler/https" = "firefox-osint.desktop";
      "x-scheme-handler/about" = "firefox-osint.desktop";
      "x-scheme-handler/unknown" = "firefox-osint.desktop";
      "text/markdown" = "annixion-glow.desktop";
    };
  };
}
