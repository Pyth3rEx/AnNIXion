# MySQL/MariaDB Client
{ bodies }:
{
  package = p: p.mycli;
  name = "mycli";
  genericName = "MySQL/MariaDB Client";
  description = ''
    An interactive MySQL/MariaDB client with autocomplete, syntax
    highlighting and smart history — quick querying of a MySQL instance
    reached during an engagement without pulling up DBeaver.
  '';
  docs = "https://www.mycli.net/";
  snippets = [
    {
      label = "Connect to a remote instance";
      command = "mycli -h <IP> -u <user> -p <database>";
    }
  ];
  exec = "mycli";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "utility";
    body = bodies.terminal;
  };
}
