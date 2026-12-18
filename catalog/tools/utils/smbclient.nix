# SMB/CIFS Client
{ bodies }:
{
  package = p: p.samba;
  name = "smbclient";
  genericName = "SMB/CIFS Client";
  description = ''
    The baseline interactive SMB/CIFS client from Samba — list shares,
    pull or push files, basic enumeration. The plain fallback next to
    smbclient-ng when a simple ftp-style session is all that's needed.
  '';
  docs = "https://www.samba.org/samba/docs/current/man-html/smbclient.1.html";
  snippets = [
    {
      label = "List shares on a host";
      command = "smbclient -L //<IP> -U <user>";
    }
    {
      label = "Connect to a share";
      command = "smbclient //<IP>/<share> -U <user>";
    }
  ];
  exec = "smbclient";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "utility";
    body = bodies.terminal;
  };
}
