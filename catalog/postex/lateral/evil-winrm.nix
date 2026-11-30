# Interactive shell over WinRM — the standard way in once a host's 5985/5986
# is reachable with a working credential or NTLM hash.
_: {
  package = p: p.evil-winrm;
  name = "Evil-WinRM";
  genericName = "WinRM Shell";
  comment = "Interactive pseudo-shell over WinRM for already-valid Windows credentials";
  description = ''
    Evil-WinRM opens an interactive pseudo-shell over WinRM (5985/5986) given
    a password or NTLM hash that already works — command execution, file
    upload/download and in-memory PowerShell script loading from one session.
  '';
  docs = "https://github.com/Hackplayers/evil-winrm";
  snippets = [
    {
      label = "Shell with a user/password login";
      command = "evil-winrm -i <IP> -u <user> -p '<password>'";
    }
    {
      label = "Shell via an NTLM hash, no cleartext password needed";
      command = "evil-winrm -i <IP> -u <user> -H <NTLM-hash>";
    }
    {
      label = "Upload a file once in the session";
      command = "upload ./tool.exe C:\\Windows\\Temp\\tool.exe";
    }
  ];
  exec = "evil-winrm";
  launch = "hold"; # konsole, shell kept open afterwards
  mark = {
    class = "offensive";
    body = ''
      <path d="M2.3 5.5 21.7 5c.4 5 .4 10 .1 15l-19.3.4C2.2 15.8 2.1 10.6 2.3 5.5z"/>
      <path d="M6.3 9.6 10.6 12.3 6.3 15"/>
      <path d="M12.8 15.2h5"/>
    '';
  };
}
