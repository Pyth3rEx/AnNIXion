# AnNIXion desktop personas: a wallpaper and an accent color, switched live
# (hyprquickpaper -> annixion-persona-apply, no rebuild) via $mod+P.
{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.annixion.desktop.hyprland.personas;
  palette = config.annixion.desktop.hyprland.palette;

  personaWallpapers = import ../../../branding/personas.nix { inherit pkgs; };

  personaModule = types.submodule {
    options = {
      accent = mkOption {
        type = types.str;
        description = "Hex accent (no '#') this persona recolors the active border to.";
      };
      wallpaper = mkOption {
        type = types.path;
        description = "Wallpaper image hyprquickpaper offers for this persona.";
      };
    };
  };

  # Real copies, not a linkFarm of symlinks: hyprquickpaper's cache.sh scans
  # with `find -type f`, which skips symlinks entirely — every persona would
  # otherwise be listed but stuck on a "loading" thumbnail forever.
  personaWallpaperDir = pkgs.runCommand "annixion-persona-wallpapers" { } ''
    mkdir -p $out
    ${lib.concatStrings (
      lib.mapAttrsToList (name: p: ''
        cp ${p.wallpaper} $out/${name}.png
      '') cfg
    )}
  '';

  personaManifest = pkgs.writeText "annixion-persona-manifest.json" (
    builtins.toJSON (lib.mapAttrs (_: p: { inherit (p) accent; }) cfg)
  );

  personaApply = pkgs.writeShellApplication {
    name = "annixion-persona-apply";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.jq
    ];
    text = ''
      usage() {
        cat >&2 <<'USAGE'
      usage: annixion-persona-apply

      Reads $WALLPAPER (exported by hyprquickpaper's post_apply hook),
      matches its basename against a registered persona, and applies that
      persona's accent to Hyprland's active border — live, no rebuild. A
      wallpaper that matches no registered persona (e.g. your personal pool)
      is a silent no-op: the active persona doesn't change.

        -h, --help  show this help
      USAGE
      }

      case "''${1:-}" in
        -h | --help)
          usage
          exit 0
          ;;
      esac

      if [ -z "''${WALLPAPER:-}" ]; then
        echo "annixion-persona-apply: \$WALLPAPER is not set (expected from hyprquickpaper's post_apply)" >&2
        exit 1
      fi

      NAME="$(basename "$WALLPAPER")"
      NAME="''${NAME%.*}"

      ACCENT="$(jq -r --arg k "$NAME" '.[$k].accent // empty' ${personaManifest})"
      if [ -z "$ACCENT" ]; then
        exit 0
      fi

      STATE_DIR="''${XDG_STATE_HOME:-$HOME/.local/state}/annixion-persona"
      mkdir -p "$STATE_DIR"

      printf 'general {\n    col.active_border = rgba(%s33)\n}\n' "$ACCENT" > "$STATE_DIR/hypr-accent.conf"
      hyprctl reload >/dev/null

      echo "$NAME" > "$STATE_DIR/current"
      echo "annixion-persona-apply: $NAME (#$ACCENT)"
    '';
  };
in
{
  options.annixion.desktop.hyprland.personas = mkOption {
    type = types.attrsOf personaModule;
    default = {
      redteam = {
        accent = palette.offensive;
        wallpaper = personaWallpapers.redteam;
      };
      osint = {
        accent = palette.probe;
        wallpaper = personaWallpapers.osint;
      };
      puppet = {
        accent = palette.passive;
        wallpaper = personaWallpapers.puppet;
      };
      blueteam = {
        accent = palette.forensic;
        wallpaper = personaWallpapers.blueteam;
      };
    };
    description = ''
      Desktop personas: a wallpaper and an accent color, picked from
      hyprquickpaper ($mod+P) and applied live via annixion-persona-apply.
      Add your own in user/home.nix in this same shape — name, accent (a hex
      string with no '#', typically one of
      annixion.desktop.hyprland.palette's semantic colors), wallpaper (a
      path to an image).
    '';
  };

  options.annixion.desktop.hyprland.personaWallpaperDir = mkOption {
    type = types.path;
    readOnly = true;
    internal = true;
    description = "Generated directory of persona wallpaper images, named <persona>.png — feeds hyprquickpaper's wallpaper_path.";
  };

  config = {
    annixion.desktop.hyprland.personaWallpaperDir = personaWallpaperDir;

    home.packages = [ personaApply ];

    home.activation.annixionPersonaDefaults = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      _state="$HOME/.local/state/annixion-persona"
      $DRY_RUN_CMD mkdir -p "$_state"
      if [ ! -e "$_state/hypr-accent.conf" ]; then
        $DRY_RUN_CMD bash -c "printf 'general {\n    col.active_border = rgba(${palette.accent}33)\n}\n' > '$_state/hypr-accent.conf'"
      fi
    '';
  };
}
