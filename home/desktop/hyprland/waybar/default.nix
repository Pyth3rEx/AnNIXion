# Status bar ported from haikal-hakim/athena's waybar rice, adapted to this catalog.
# Waybar stacks same-edge bars rather than overlapping them, so mainBar and centralBar are two separate bars, not one merged by height.
{
  lib,
  pkgs,
  config,
  osConfig,
  annixionCssPrelude,
  ...
}:
let
  keyboardName = config.annixion.desktop.hyprland.waybar.keyboardName;
  keyboardFallbackName = config.annixion.desktop.hyprland.waybar.keyboardFallbackName;
  offensiveEnabled = osConfig.annixion.offensiveNet.enable or false;
  vpnEnabled = osConfig.annixion.vpnEnforcement.enable or false;
  powerProfilesEnabled = osConfig.services.power-profiles-daemon.enable or false;
  compositing = osConfig.annixion.desktop.compositing;

  # Every RT signal a waybar custom module uses, allocated once; launcher.nix's trap list derives from this.
  waybarSignals = {
    offensiveMode = 8;
    networkInfo = 9;
    vpn = 10;
    idleInhibitor = 11;
  };

  powerProfilesDaemonModule = import ./modules/power-profiles-daemon.nix;
  workspaceModule = import ./modules/workspace.nix;
  idleInhibitorModule = import ./modules/idle-inhibitor.nix { signal = waybarSignals.idleInhibitor; };
  offensiveModeModule = import ./modules/offensive-mode.nix { signal = waybarSignals.offensiveMode; };
  groupsModule = import ./modules/groups.nix;
  distroModule = import ./modules/distro.nix;
  storageModule = import ./modules/storage.nix;
  systemModule = import ./modules/system.nix;
  audioModule = import ./modules/audio.nix;
  mprisModule = import ./modules/mpris.nix;
  connectionsModule = import ./modules/connections.nix;
  networkInfoModule = import ./modules/network-info.nix { signal = waybarSignals.networkInfo; };
  vpnModule = import ./modules/vpn.nix { signal = waybarSignals.vpn; };
  batteryModule = import ./modules/battery.nix;
  languageModule =
    (import ./modules/language.nix {
      inherit pkgs;
      preferred = if keyboardName != null then keyboardName else "";
      fallback = if keyboardFallbackName != null then keyboardFallbackName else "";
    }).module;
  clockModule = import ./modules/clock.nix;
  trayNotifModule = import ./modules/tray-notif.nix;

  centerModules =
    lib.optionalAttrs powerProfilesEnabled powerProfilesDaemonModule
    // workspaceModule
    // idleInhibitorModule
    // lib.optionalAttrs offensiveEnabled offensiveModeModule;

  centerModulesOrder =
    lib.optional offensiveEnabled "custom/offensive-mode"
    ++ lib.optional powerProfilesEnabled "power-profiles-daemon"
    ++ [
      "hyprland/workspaces"
      "custom/idle-inhibitor"
    ];

  launcher = import ./launcher.nix {
    inherit pkgs lib;
    signals = waybarSignals;
  };
in

{
  options.annixion.desktop.hyprland.waybar.keyboardName = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    example = "logitech-gaming-keyboard-g213-keyboard";
    description = ''
      Preferred device name (from `hyprctl devices -j`, under "keyboards")
      for the custom/language module (modules/language.nix) to read the
      active layout from and switch on click.

      Hyprland reports every HID as a "keyboard" (power button, hotkey
      rails, video-bus, …). Left unset here deliberately — this catalog
      stays keyboard-agnostic (nothing hardcoded, so a fresh machine or a
      CI run with no user/home.nix still resolves to whatever device
      Hyprland itself flags "main"); pin your real keyboard's name in
      user/home.nix once you know it.
    '';
  };

  options.annixion.desktop.hyprland.waybar.keyboardFallbackName = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    example = "at-translated-set-2-keyboard";
    description = ''
      Second-choice device name, used when keyboardName above is set but
      not currently connected — e.g. an external keyboard that isn't
      always plugged in, falling back to the laptop's built-in one. Same
      keyboard-agnostic reasoning as keyboardName: left unset here, set in
      user/home.nix.
    '';
  };

  config = {
    home.packages = [
      pkgs.pavucontrol
      pkgs.jq
      pkgs.wl-clipboard
      launcher
    ];

    # Backs the mpris module below: "playerctld" (its default `player`)
    services.playerctld.enable = true;

    # Blur-behind for the same glass look as the windows (workspace.nix)
    wayland.windowManager.hyprland.settings.layerrule = lib.optionals compositing [
      {
        name = "waybar-blur";
        blur = "on";
        ignore_alpha = 0;
        "match:namespace" = "waybar";
      }
    ];

    programs.waybar = {
      enable = lib.mkDefault true;
      systemd.enable = false;

      settings = {
        centralBar = lib.mkDefault (
          centerModules
          // networkInfoModule
          // {
            name = "centralBar";
            layer = "top";
            height = 42;
            spacing = 6;
            modules-left = [ "custom/network-info" ];
            modules-center = centerModulesOrder;
          }
        );

        mainBar = lib.mkDefault (
          centerModules
          // groupsModule
          // distroModule
          // storageModule
          // systemModule
          // audioModule
          // mprisModule
          // connectionsModule
          // networkInfoModule
          // lib.optionalAttrs vpnEnabled vpnModule
          // batteryModule
          // languageModule
          // clockModule
          // trayNotifModule
          // {
            name = "mainBar";
            layer = "top";
            height = 42;
            spacing = 6;

            modules-left = [
              "group/distro-group"
              "group/storage"
              "group/system"
              "group/connections"
              "custom/network-info"
            ];
            modules-center = centerModulesOrder;
            modules-right = [
              "mpris"
              "group/audio"
              "battery"
            ]
            ++ lib.optional vpnEnabled "custom/vpn"
            ++ [
              "custom/language"
              "clock"
              "group/tray-group"
            ];
          }
        );
      };

      style = lib.mkDefault (
        annixionCssPrelude
        + "@define-color surface_glass alpha(@surface, 0.55);\n"
        + builtins.readFile ./tokens/state.css
        + builtins.readFile ./tokens/workspace.css
        + builtins.readFile ./tokens/widget.css
        + builtins.readFile ./tokens/batt-clock.css
        + builtins.readFile ./tokens/slider.css
        + builtins.readFile ./tokens/glass.css
        + builtins.readFile ./style.css
      );
    };

    systemd.user.services.waybar = {
      Unit = {
        Description = "AnNIXion waybar — one process per connected output, resolved at runtime";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Install.WantedBy = [ "graphical-session.target" ];
      Service = {
        ExecStart = "${launcher}/bin/annixion-waybar-launch";
        Restart = "on-failure";
      };
    };
  };
}
