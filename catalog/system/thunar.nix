# File Manager
_: {
  package = p: p.thunar; # nothing pulls this in implicitly once Plasma is gone
  name = "Thunar";
  genericName = "File Manager";
  description = "Thunar is XFCE's file manager: a lightweight, DE-agnostic browser for files with a places sidebar and bulk rename.";
  docs = "https://docs.xfce.org/xfce/thunar/start";
  exec = "thunar";
  launch = "gui"; # runs directly
  # Ships its own .desktop, which asks for the stock icon name;
  # the mark is installed under that name too or the launcher
  # falls through to an inherited theme.
  aliases = [ "org.xfce.thunar" ];
  mark = {
    class = "utility";
    body = ''
      <path d="M1.8 4.4 9.4 4l2.2 3.2q5.3-.3 10.6 0 .4 6.9-.1 13.8l-20.1.4C1.5 15 1.4 9.7 1.8 4.4z"/>
      <path d="M2 11.4q10 -.5 20 0"/>
    '';
  };
}
