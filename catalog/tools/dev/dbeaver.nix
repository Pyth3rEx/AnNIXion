# Universal Database GUI
_: {
  package = p: p.dbeaver-bin;
  name = "DBeaver";
  genericName = "Universal Database GUI";
  comment = "JDBC-based GUI client for MySQL, PostgreSQL, MSSQL, Oracle, SQLite and more";
  description = "DBeaver browses and queries databases reached via tunneling or direct access during post-exploitation — one JDBC-based GUI for MySQL, PostgreSQL, MSSQL, Oracle, SQLite and more.";
  docs = "https://dbeaver.io/";
  exec = "dbeaver";
  launch = "gui"; # runs directly
  mark = {
    class = "utility";
    body = ''
      <path d="M3.4 6.2c0-2 3.9-3.6 8.6-3.6s8.6 1.6 8.6 3.6-3.9 3.6-8.6 3.6-8.6-1.6-8.6-3.6z"/>
      <path d="M3.4 6.2v11.6c0 2 3.9 3.6 8.6 3.6s8.6-1.6 8.6-3.6V6.2"/>
      <path d="M3.4 12q0 2 8.6 2t8.6-2"/>
    '';
  };
}
