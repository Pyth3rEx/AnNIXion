# Hyper-V guest support — drivers and firmware. Split out of system/xrdp.nix.
{ lib, ... }:

{
  virtualisation.hypervGuest.enable = lib.mkDefault true;

  # Blacklisted so the modern hyperv_drm driver is used instead.
  boot.blacklistedKernelModules = lib.mkDefault [ "hyperv_fb" ];
}
