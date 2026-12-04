# Lock screen — the Hyprland equivalent of kscreenlocker (kwin.nix).
# security.pam.services.hyprlock (system/hyprland.nix) is what lets this
# actually authenticate; without it the lock renders but every password is
# rejected.
{
  config,
  lib,
  pkgs,
  annixionColors,
  ...
}:
let
  palette = config.annixion.desktop.hyprland.palette;
  mono = "JetBrains Mono";

  fontFile = "${pkgs.nerd-fonts.jetbrains-mono}/share/fonts/truetype/NerdFonts/JetBrainsMono/JetBrainsMonoNerdFontMono-Regular.ttf";

  ground =
    pkgs.runCommand "annixion-hyprlock-ground.png"
      {
        nativeBuildInputs = [
          pkgs.imagemagick
          pkgs.jp2a
        ];
      }
      ''
        magick ${../../../assets/branding/AnNIXion.png} -background black -alpha remove -alpha off flat.png
        jp2a --width=160 --chars=" .:-=+*#%@" flat.png > ascii.txt
        magick -background black \
          -fill "${annixionColors.hex (annixionColors.alpha palette.text 36)}" \
          -font "${fontFile}" -pointsize 13 -interline-spacing -1 \
          label:@ascii.txt render.png
        magick -size 2560x1440 xc:black render.png -gravity center -composite "$out"
      '';

  mark = pkgs.runCommand "annixion-hyprlock-mark.png" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
    magick ${../../../assets/branding/AnNIXion.png} -resize 160x160 -channel A -evaluate multiply 0.6 +channel "$out"
  '';

  kbdIcon =
    pkgs.runCommand "annixion-hyprlock-kbd.png" { nativeBuildInputs = [ pkgs.imagemagick ]; }
      ''
        magick -size 320x240 xc:none \
          -strokewidth 14 -stroke "${annixionColors.hex palette.text}" -fill none \
          -draw "roundrectangle 20,40 300,200 24,24" \
          -strokewidth 11 \
          -draw "line 55,90 95,90" -draw "line 115,90 155,90" -draw "line 175,90 215,90" -draw "line 235,90 265,90" \
          -draw "line 55,130 95,130" -draw "line 115,130 155,130" -draw "line 175,130 215,130" -draw "line 235,130 265,130" \
          -strokewidth 13 -draw "line 75,170 245,170" \
          -resize 24x18 \
          -channel A -evaluate multiply 0.8 +channel "$out"
      '';
in
{
  programs.hyprlock = {
    enable = lib.mkDefault true;

    settings = {
      general = {
        hide_cursor = false;
        ignore_empty_input = true;
      };

      background = [
        {
          monitor = "";
          path = "${ground}";
          blur_passes = 0;
        }
      ];

      shape = [
        {
          monitor = "";
          size = "99%, 97%";
          rounding = 2;
          border_size = 1;
          border_color = annixionColors.rgba palette.text 14;
          color = annixionColors.rgba palette.ground 0;
          position = "0, 0";
          halign = "center";
          valign = "center";
        }
        {
          monitor = "";
          size = "120, 30";
          rounding = 15;
          border_size = 1;
          border_color = annixionColors.rgba palette.text 20;
          color = annixionColors.rgba (annixionColors.tint palette.surface 30) 45;
          shadow_passes = 1;
          shadow_size = 6;
          shadow_color = annixionColors.rgba palette.wallGround 45;
          zindex = 0;
          position = "-70, -40";
          halign = "right";
          valign = "top";
        }
      ];

      label = [
        # Clock — upper-left, the editorial anchor of the whole screen.
        {
          monitor = "";
          text = "$TIME";
          font_family = mono;
          font_size = 84;
          color = annixionColors.rgb palette.text;
          shadow_passes = 1;
          shadow_size = 3;
          shadow_color = annixionColors.rgba palette.wallGround 60;
          position = "120, -130";
          halign = "left";
          valign = "top";
        }
        # Date — directly under the clock, same left margin. Gap widened
        # from the first pass, which put the two close enough to overlap.
        {
          monitor = "";
          text = ''cmd[update:60000] date +"%A · %d %B %Y" | tr '[:lower:]' '[:upper:]' '';
          font_family = mono;
          font_size = 13;
          color = annixionColors.rgba palette.text 75;
          position = "122, -280";
          halign = "left";
          valign = "top";
        }
        # Identity — a typed string, so it keeps the mono face as-is, no caps.
        {
          monitor = "";
          text = ''cmd[update:0] echo "$(whoami)@$(hostname)"'';
          font_family = mono;
          font_size = 12;
          color = annixionColors.rgba palette.text 65;
          position = "120, 160";
          halign = "left";
          valign = "bottom";
        }
        # Keyboard layout — text for the pill above. `current next` matches
        # the convention already documented for waybar's language module
        # (user/home.nix), not the upstream sample's `all next`.
        {
          monitor = "";
          text = "$LAYOUT";
          font_family = mono;
          font_size = 12;
          color = annixionColors.rgba palette.text 80;
          onclick = "hyprctl switchxkblayout current next";
          zindex = 1;
          position = "830, -46";
          halign = "center";
          valign = "top";
        }
      ];

      # Corner signature
      image = [
        {
          monitor = "";
          path = "${mark}";
          size = "160, 160";
          border_size = 0;
          rounding = 0;
          position = "-50, 40";
          halign = "right";
          valign = "bottom";
        }
        {
          monitor = "";
          path = "${kbdIcon}";
          size = "24, 18";
          border_size = 0;
          rounding = 0;
          position = "-20, -48";
          halign = "right";
          valign = "top";
        }
      ];

      input-field = [
        {
          monitor = "";
          size = "280, 48";
          rounding = 6;
          outline_thickness = 2;
          dots_center = true;
          dots_spacing = 0.35;
          fade_on_empty = false;
          inner_color = annixionColors.rgba (annixionColors.tint palette.surface 15) 85;
          outer_color = annixionColors.rgba palette.text 32;
          font_color = annixionColors.rgb palette.text;
          check_color = annixionColors.rgba palette.text 60;
          fail_color = annixionColors.rgba palette.accent 85;
          capslock_color = annixionColors.rgba palette.probe 80;
          placeholder_text = "PASSWORD";
          position = "118, 80";
          halign = "left";
          valign = "bottom";
        }
      ];
    };
  };
}
