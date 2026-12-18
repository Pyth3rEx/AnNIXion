# SMB Share Enumerator
_: {
  package = p: p.smbmap;
  name = "SMBMap";
  genericName = "SMB Share Enumerator";
  comment = "Enumerate SMB share permissions and drive mappings across a network";
  description = ''
    SMBMap lists every SMB share a credential (or a null/guest session) can
    reach across a network, alongside its read/write permissions — the fast
    way to spot a writable share worth dropping a payload on.
  '';
  docs = "https://github.com/ShawnDEvans/smbmap";
  snippets = [
    {
      label = "Enumerate shares with creds";
      command = "smbmap -H <IP> -u <user> -p <password>";
    }
    {
      label = "Recursive listing of a share";
      command = "smbmap -H <IP> -u <user> -p <password> -R <share> --dir-only";
    }
    {
      label = "Null-session enumeration";
      command = "smbmap -H <IP> -u '' -p ''";
    }
  ];
  exec = "smbmap";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "offensive";
    body = ''
      <path d="M1.4 4.2 9.9 3.7c.5 5.2.5 10.4.1 15.6l-8.4.4c-.5-5.1-.6-10.3-.2-15.5z"/>
      <path d="M14.1 4.2 22.6 3.7c.5 5.2.5 10.4.1 15.6l-8.4.4c-.5-5.1-.6-10.3-.2-15.5z"/>
      <path d="M10 9q2 -.2 4 0M11.8 6.9 14.2 9.1M14 15q-2 .2-4 0M12.2 17.1 9.8 14.9"/>
    '';
    over = ''
      <path d="M21.2 2.5 2.6 21.6"/>
    '';
  };
}
