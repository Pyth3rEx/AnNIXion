# BitLocker Decryption
{ bodies }:
{
  package = p: p.dislocker;
  name = "Dislocker";
  genericName = "BitLocker Decryption";
  description = ''
    dislocker exposes a BitLocker-encrypted NTFS volume as a decrypted FUSE
    mount, given the recovery key or password — read a captured drive image
    or attached disk without rebooting into Windows.
  '';
  docs = "https://github.com/Aorimn/dislocker";
  snippets = [
    {
      label = "Mount with the recovery key";
      command = "dislocker -r <recovery-key> <device> /mnt/decrypted";
    }
    {
      label = "Mount with a password";
      command = "dislocker -p<password> <device> /mnt/decrypted";
    }
  ];
  exec = "dislocker";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "utility";
    body = bodies.terminal;
  };
}
