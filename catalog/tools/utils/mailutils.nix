# Mail Command-Line Tools
{ bodies }:
{
  package = p: p.mailutils;
  name = "Mailutils";
  genericName = "Mail Command-Line Tools";
  description = ''
    GNU Mailutils' classic `mail`/`mailx` MUA and local mail utilities — for
    a quick scripted send or read without pulling up a full client like
    NeoMutt.
  '';
  docs = "https://mailutils.org/";
  snippets = [
    {
      label = "Send a quick test mail";
      command = "echo '<body>' | mail -s '<subject>' <to>";
    }
    {
      label = "Read a local mbox";
      command = "mail -f <mbox-file>";
    }
  ];
  exec = "mail";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "utility";
    body = bodies.terminal;
  };
}
