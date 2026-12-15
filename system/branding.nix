# Identity on the surfaces outside the desktop session: boot splash and greeter.
{
  lib,
  pkgs,
  ...
}:

let
  branding = import ../branding { inherit pkgs; };
in
{
  # ── Boot splash ───────────────────────────────────────────────────────────
  # systemd-boot draws a text menu and takes no theme, so the mark's first
  # appearance is Plymouth, once the kernel hands over.
  boot = {
    plymouth = {
      enable = lib.mkDefault true;
      themePackages = [ branding.plymouthTheme ];
      theme = lib.mkDefault "annixion";
    };

    # Without these the kernel's own log scrolls over the splash.
    kernelParams = [
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
    ];

    # The menu still has to be reachable — a splash that cannot be interrupted
    # is a machine you cannot boot into an older generation.
    loader.timeout = lib.mkDefault 3;
  };

  # ── Greeter ───────────────────────────────────────────────────────────────
  # 900 beats an upstream mkDefault while still yielding to a plain
  # assignment in user/configuration.nix.
  services.displayManager.sddm.theme = lib.mkOverride 900 "annixion";

  # QML modules the reskinned Breeze theme (branding/default.nix) imports at runtime.
  services.displayManager.sddm.extraPackages =
    with pkgs.kdePackages;
    [
      plasma-workspace
      libplasma
      kirigami
      qqc2-desktop-style
    ]
    ++ [ pkgs.qt6.qt5compat ]; # Qt5Compat.GraphicalEffects

  environment.systemPackages = [ branding.sddmTheme ];
}
