# SMTP Testing Tool
{ bodies }:
{
  package = p: p.swaks;
  name = "Swaks";
  genericName = "SMTP Testing Tool";
  comment = "Swiss Army Knife for SMTP — craft and send arbitrary mail transactions";
  description = ''
    Swaks crafts and sends arbitrary SMTP transactions — custom headers,
    envelope, STARTTLS and AUTH — for probing a mail server's configuration
    or testing relay/spoofing and phishing-delivery behaviour.
  '';
  docs = "https://github.com/jetmore/swaks";
  snippets = [
    {
      label = "Basic send through a relay";
      command = "swaks --to <to> --from <from> --server <IP>";
    }
    {
      label = "Test STARTTLS and AUTH";
      command = "swaks --to <to> --server <IP> -tls -a -au <user> -ap <password>";
    }
  ];
  exec = "swaks";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "utility";
    body = bodies.terminal;
  };
}
