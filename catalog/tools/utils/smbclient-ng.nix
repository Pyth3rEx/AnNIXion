# SMB Share Explorer
{ bodies }:
{
  package = p: p.smbclient-ng;
  name = "smbclient-ng";
  genericName = "SMB Share Explorer";
  description = ''
    An interactive SMB client with tab completion, recursive download/upload
    and share enumeration — the modern replacement for Samba's own
    smbclient, built for exploring shares rather than one-shot commands.
  '';
  docs = "https://github.com/p0dalirius/smbclient-ng";
  snippets = [
    {
      label = "Connect with a password";
      command = "smbclientng -u <user> -p <password> -d <domain> --host <IP>";
    }
    {
      label = "Connect with an NTLM hash";
      command = "smbclientng -u <user> -H <NTLM-hash> -d <domain> --host <IP>";
    }
  ];
  exec = "smbclientng";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "utility";
    body = bodies.terminal;
  };
}
