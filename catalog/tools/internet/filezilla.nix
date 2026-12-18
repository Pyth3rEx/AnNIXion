# FTP/SFTP GUI Client
_: {
  package = p: p.filezilla;
  name = "FileZilla";
  genericName = "FTP/SFTP GUI Client";
  description = "FileZilla is a graphical FTP/SFTP/FTPS client, for operators who want a transfer window with a file tree instead of a CLI session.";
  docs = "https://filezilla-project.org/";
  exec = "filezilla";
  launch = "gui"; # runs directly
  mark = {
    class = "utility";
    body = ''
      <path d="M2.4 4.4 21.6 3.9c.4 5.4.4 10.8.1 16.2l-19.2.4C2.1 15.1 2 9.8 2.4 4.4z"/>
      <path d="M8 9.6v4.8M12 8.4v7.2M16 10.8v2.4"/>
      <path d="M8 9.6 5.8 12 8 14.4M16 10.8l2.2 1.2-2.2 1.2"/>
    '';
  };
}
