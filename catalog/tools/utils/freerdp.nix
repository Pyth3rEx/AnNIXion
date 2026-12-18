# Remote Desktop Protocol client — the way into an engagement's Windows
# hosts once a foothold or valid creds exist.
_: {
  package = p: p.freerdp;
  name = "FreeRDP";
  genericName = "RDP Client";
  comment = "Remote Desktop Protocol client";
  description = ''
    FreeRDP connects to a Windows host over RDP — full-screen or windowed,
    with clipboard and drive redirection. The way in once a foothold or a
    valid credential puts a Windows desktop in reach.
  '';
  docs = "https://github.com/FreeRDP/FreeRDP";
  snippets = [
    {
      label = "Connect with a user/password";
      command = "xfreerdp /u:<user> /p:<password> /v:<IP>";
    }
    {
      label = "Full-screen, drive redirection";
      command = "xfreerdp /u:<user> /p:<password> /v:<IP> /f /drive:share,<path>";
    }
    {
      label = "Pass-the-hash over RDP";
      command = "xfreerdp /u:<user> /pth:<NTLM-hash> /v:<IP>";
    }
  ];
  exec = "xfreerdp";
  launch = "term"; # konsole, closes with the tool
  mark = {
    class = "utility";
    body = ''
      <path d="M1.8 3.8 22.2 3.3q.4 6.4 0 12.8l-20.3.4C1.5 12.3 1.4 8 1.8 3.8z"/>
      <path d="M12 16.9v3.5M9.4 20.8q2.6-.3 5.2 0"/>
      <path d="M7.6 11.8 11 8.6l2 2.4 3.6-3.4"/>
    '';
  };
}
