# Terminal Mail Client
{ bodies }:
{
  package = p: p.neomutt;
  name = "NeoMutt";
  genericName = "Terminal Mail Client";
  description = ''
    NeoMutt is a keyboard-driven terminal mail client (a Mutt fork) with
    IMAP/NNTP/SMTP and PGP/S-MIME support — a mail workflow that stays in
    the terminal instead of a browser tab.
  '';
  docs = "https://neomutt.org/";
  exec = "neomutt";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "utility";
    body = bodies.terminal;
  };
}
