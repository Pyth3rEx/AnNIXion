# Pipewire, the desktop default.
{
  lib,
  ...
}:

{
  services.pipewire = {
    enable = lib.mkDefault true;
    alsa.enable = lib.mkDefault true;
    alsa.support32Bit = lib.mkDefault true;
    pulse.enable = lib.mkDefault true;
  };

  # Without this, pipewire/wireplumber fall back to nice-level scheduling and log an error every start.
  security.rtkit.enable = lib.mkDefault true;
}
