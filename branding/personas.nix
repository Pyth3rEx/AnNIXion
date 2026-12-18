# branding/personas.nix — one wallpaper colorway per desktop persona.
{ pkgs }:

let
  wallpaper = ../assets/branding/wallpapers/wallpaper_1.png;

  recolor =
    name: hue:
    pkgs.runCommand "annixion-persona-wall-${name}.png" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
      magick ${wallpaper} -modulate 100,100,${toString hue} $out
    '';
in
{
  redteam = recolor "redteam" 172;
  osint = recolor "osint" 206;
  puppet = recolor "puppet" 43;
  blueteam = wallpaper;
}
