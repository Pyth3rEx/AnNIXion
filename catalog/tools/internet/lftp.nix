# FTP/SFTP Client
{ bodies }:
{
  package = p: p.lftp;
  name = "lftp";
  genericName = "FTP/SFTP/HTTP Client";
  description = ''
    lftp is a scriptable command-line file transfer client — FTP, SFTP and
    HTTP, with mirroring and parallel transfers. The CLI counterpart to
    FileZilla for operators who want to stay in the terminal.
  '';
  docs = "https://lftp.yar.ru/";
  snippets = [
    {
      label = "Connect over SFTP";
      command = "lftp sftp://<user>@<IP>";
    }
    {
      label = "Mirror a remote directory";
      command = "lftp -e 'mirror <remote-dir> <local-dir>; bye' ftp://<user>@<IP>";
    }
  ];
  exec = "lftp";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "utility";
    body = bodies.terminal;
  };
}
