# hyprquickpaper — a Quickshell/QML wallpaper picker
{
  pkgs,
  config,
  ...
}:
let
  personas = config.annixion.desktop.hyprland.personas;
  personaWallpaperDir = config.annixion.desktop.hyprland.personaWallpaperDir;
  personalWallpaperDir = "${config.home.homeDirectory}/.dotfiles/user/wallpapers";
  accent = config.annixion.desktop.hyprland.palette.accent;

  src = pkgs.fetchFromGitHub {
    owner = "ujjalsigdel";
    repo = "hyprquickpaper";
    rev = "7e6c702cc84a20b30aab788eb99daa80f6e7ba0d"; # latest @ 2026-12-01, no tagged release yet
    sha256 = "sha256-F2JWvgD9fVCFy7R0IPa067Hsf72XZXK/4Re67GZU/O0=";
  };

  # Shared by both instances below — same picker UI, different config.json.
  hyprquickpaper = pkgs.stdenv.mkDerivation {
    pname = "hyprquickpaper";
    version = "unstable-2026-12-01";
    inherit src;
    dontBuild = true;
    nativeBuildInputs = [ pkgs.perl ];
    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r . $out/
      chmod +x "$out"/*.sh

      # Per-monitor video wallpapers: upstream's commands.sh unconditionally
      # pkills every mpvpaper process before starting a new one, making a
      # video wallpaper a single, whole-desktop slot rather than a
      # per-monitor one. Scope the kill to the monitor actually being set
      # instead, so other screens' video wallpapers keep playing.
      perl -i -0pe 's/# ALWAYS kill any running video wallpaper first\.\npkill mpvpaper 2>\/dev\/null\n\n//' "$out/commands.sh"
      perl -i -pe 's/        mpvpaper -f -o "no-audio loop" "\$MONITOR" "\$WALLPAPER"/        pkill -f "mpvpaper .* \$MONITOR " 2>\/dev\/null\n        sleep 0.3\n        mpvpaper -f -o "no-audio loop" "\$MONITOR" "\$WALLPAPER"/' "$out/commands.sh"
      grep -q 'pkill -f "mpvpaper .\* \$MONITOR "' "$out/commands.sh" || {
        echo "hyprquickpaper: per-monitor mpvpaper patch did not apply -- upstream commands.sh changed, update the patch in home/desktop/hyprquickpaper.nix" >&2
        exit 1
      }

      # Nix generates its own config.json (see home.file below) -- the
      # upstream default would otherwise shadow it once this directory is
      # symlinked into place.
      rm -f "$out/config.json"
      runHook postInstall
    '';
  };

  # Upstream's built-in "hyprpaper" backend applies via the empty-monitor
  # wildcard form (`hyprctl hyprpaper wallpaper ",$WALLPAPER"`) — on the
  # hyprpaper version this ships with, that call returns success but is a
  # silent no-op on every monitor. custom_command bypasses it for both
  # instances below: an explicit monitor (or every monitor) instead.
  setWallpaperAllMonitors = pkgs.writeShellApplication {
    name = "annixion-persona-set-wallpaper";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.jq
    ];
    text = ''
      if [ -z "''${WALLPAPER:-}" ]; then
        echo "annixion-persona-set-wallpaper: \$WALLPAPER is not set" >&2
        exit 1
      fi
      while IFS= read -r mon; do
        hyprctl hyprpaper wallpaper "$mon,$WALLPAPER"
      done < <(hyprctl monitors -j | jq -r '.[].name')
    '';
  };

  setWallpaperFocusedMonitor = pkgs.writeShellApplication {
    name = "annixion-wallpaper-set-focused";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.jq
    ];
    text = ''
      if [ -z "''${WALLPAPER:-}" ]; then
        echo "annixion-wallpaper-set-focused: \$WALLPAPER is not set" >&2
        exit 1
      fi
      MON="$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')"
      if [ -z "$MON" ]; then
        echo "annixion-wallpaper-set-focused: could not determine the focused monitor" >&2
        exit 1
      fi
      hyprctl hyprpaper wallpaper "$MON,$WALLPAPER"
    '';
  };

  # Upstream's own config.json schema (docs/CONFIGURATION.md) — only the
  # fields that differ between the two instances, or from upstream's
  # documented default, are worth a comment below.
  personaConfigJson = builtins.toJSON {
    wallpaper_path = "${personaWallpaperDir}/";
    cache_path = "~/.cache/quickshell/thumbs/";
    active_layout = "layouts/shell-coverflow.qml";
    wallpaper_tool = "hyprpaper";
    custom_command = "annixion-persona-set-wallpaper"; # every monitor + annixion-persona-apply
    post_apply = [ "annixion-persona-apply" ];
    notify_on_apply = false;
    number_of_pictures = builtins.length (builtins.attrNames personas);
    border_color = "#${accent}";
    cache_batch_size = 20;
    stable_copy_path = "";
    video_extensions = [ ]; # personas are static art — no mpvpaper/ffmpeg dependency
    video_thumbnail_interval = 5;
  };

  personalConfigJson = builtins.toJSON {
    wallpaper_path = "${personalWallpaperDir}/";
    cache_path = "~/.cache/quickshell/thumbs-personal/"; # separate from the persona cache above
    active_layout = "layouts/shell-coverflow.qml";
    wallpaper_tool = "hyprpaper";
    custom_command = "annixion-wallpaper-set-focused"; # the one monitor you opened the picker on, no persona hook
    post_apply = [ ];
    notify_on_apply = false;
    number_of_pictures = 7;
    border_color = "#${accent}";
    cache_batch_size = 20;
    stable_copy_path = "";
    # Video files bypass custom_command entirely (upstream always routes
    # them through mpvpaper, on whichever monitor is focused — same
    # targeting as annixion-wallpaper-set-focused above) — not wired up for
    # the persona pool, which stays static art only. The vendored
    # commands.sh is patched (see hyprquickpaper derivation above) so each
    # monitor's video plays independently instead of upstream's one
    # whole-desktop slot.
    video_extensions = [
      "mp4"
      "webm"
      "mov"
      "mkv"
      "gif"
    ];
    video_thumbnail_interval = 5;
  };
in
{
  home.packages = [
    pkgs.quickshell
    pkgs.jq
    pkgs.imagemagick
    pkgs.mpvpaper
    pkgs.ffmpeg
    setWallpaperAllMonitors
    setWallpaperFocusedMonitor
  ];

  # recursive = true symlinks each file individually rather than the
  # directory as a whole, so each config.json override below can replace
  # just that one leaf — same vendored QML, read twice from two directories.
  home.file.".config/quickshell/hyprquickpaper" = {
    source = hyprquickpaper;
    recursive = true;
  };
  home.file.".config/quickshell/hyprquickpaper/config.json".text = personaConfigJson;

  home.file.".config/quickshell/hyprquickpaper-personal" = {
    source = hyprquickpaper;
    recursive = true;
  };
  home.file.".config/quickshell/hyprquickpaper-personal/config.json".text = personalConfigJson;
}
