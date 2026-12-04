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
  primaryOutput = config.annixion.desktop.hyprland.waybar.primaryOutput;
  extraOutputs = config.annixion.desktop.hyprland.waybar.extraOutputs;
  keyboardName = config.annixion.desktop.hyprland.waybar.keyboardName;
  keyboardFallbackName = config.annixion.desktop.hyprland.waybar.keyboardFallbackName;
  offensiveEnabled = osConfig.annixion.offensiveNet.enable or false;
  compositing = osConfig.annixion.desktop.compositing;

  powerProfilesDaemonModule = import ./modules/power-profiles-daemon.nix;
  workspaceModule = import ./modules/workspace.nix;
  idleInhibitorModule = import ./modules/idle-inhibitor.nix;
  offensiveModeModule = import ./modules/offensive-mode.nix;
  groupsModule = import ./modules/groups.nix;
  distroModule = import ./modules/distro.nix;
  storageModule = import ./modules/storage.nix;
  systemModule = import ./modules/system.nix;
  audioModule = import ./modules/audio.nix;
  mprisModule = import ./modules/mpris.nix;
  connectionsModule = import ./modules/connections.nix;
  networkInfoModule = import ./modules/network-info.nix null;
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
    powerProfilesDaemonModule
    // workspaceModule
    // idleInhibitorModule
    // lib.optionalAttrs offensiveEnabled offensiveModeModule;

  centerModulesOrder = lib.optional offensiveEnabled "custom/offensive-mode" ++ [
    "power-profiles-daemon"
    "hyprland/workspaces"
    "idle_inhibitor"
  ];

  mkExtraIpBar = output: {
    name = "centralBar-${output}";
    value = lib.mkDefault (
      centerModules
      // import ./modules/network-info.nix output
      // {
        layer = "top";
        height = 42;
        spacing = 6;
        inherit output;
        modules-left = [ "custom/network-info-${output}" ];
        modules-center = centerModulesOrder;
      }
    );
  };
  extraIpBars = lib.listToAttrs (map mkExtraIpBar extraOutputs);

  extraNetworkInfoStyle = lib.concatMapStrings (output: ''
    #custom-network-info-${output} {
      margin: 4px 5px;
      padding: 6px 16px;
      background-color: @surface_glass;
      border-radius: 20px;
      color: @text;
      box-shadow:
        inset 0 0 0 1px alpha(@text, 0.12),
        inset 0 1px 0 alpha(@text, 0.32),
        inset 0 2px 3px alpha(@text, 0.08),
        inset 0 -1px 0 alpha(@ground, 0.6);
    }
  '') extraOutputs;
in

{
  options.annixion.desktop.hyprland.waybar.primaryOutput = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    example = "eDP-1";
    description = ''
      Connector name of the output that gets the full waybar (launchers,
      tray, clock, …). Every other connected output falls back to
      centralBar, the lightweight workspaces/idle/power-only bar.

      Hyprland connector names (eDP-1, DP-5, …) are hardware-specific, so
      there's no agnostic default here — left unset, mainBar is shown on
      every output and centralBar is disabled. Set this in user/home.nix
      once you know your panel's name (`hyprctl monitors`).
    '';
  };

  options.annixion.desktop.hyprland.waybar.extraOutputs = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    example = [
      "DP-5"
      "DP-6"
    ];
    description = ''
      Extra output connector names (`hyprctl monitors`) that should each get
      their own independent IP pill with its own click-cycle state, instead
      of the plain centralBar every other output gets.

      Waybar doesn't tell a custom module's exec/on-click subprocess which
      output its bar is running on, so one module definition shared across
      outputs can't tell its copies apart — clicking any one screen's pill
      would cycle every screen's pill together. Each name listed here gets
      its own dedicated bar and its own custom/network-info-<name> module
      instead, baked with a distinct state-file suffix at build time.

      Hardware-specific, so left empty here — set it in user/home.nix once
      you know your monitors' connector names.
    '';
  };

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
      systemd.enable = lib.mkDefault true;

      settings = extraIpBars // {
        centralBar = lib.mkIf (primaryOutput != null) (
          lib.mkDefault (
            centerModules
            // {
              layer = "top";
              height = 42;
              spacing = 6;
              output = [ "!${primaryOutput}" ] ++ map (o: "!${o}") extraOutputs ++ [ "*" ];

              modules-center = centerModulesOrder;
            }
          )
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
          // batteryModule
          // languageModule
          // clockModule
          // trayNotifModule
          // {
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
              "custom/language"
              "clock"
              "group/tray-group"
            ];
          }
          // lib.optionalAttrs (primaryOutput != null) { output = primaryOutput; }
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
        + extraNetworkInfoStyle
      );
    };
  };
}
