# Disk Usage Analyzer
_: {
  package = p: p.qdirstat; # nothing pulls this in implicitly once Plasma is gone
  name = "QDirStat";
  genericName = "Disk Usage Analyzer";
  description = "QDirStat draws disk usage as a treemap — a quick way to spot what is actually eating space on a drive.";
  docs = "https://github.com/shundhammer/qdirstat";
  exec = "qdirstat";
  launch = "gui"; # runs directly
  # Ships its own .desktop, which asks for the stock icon name;
  # the mark is installed under that name too or the launcher
  # falls through to an inherited theme.
  aliases = [ "qdirstat" ];
  mark = {
    class = "utility";
    body = ''
      <circle cx="12" cy="12" r="2.4" fill="@c@" stroke="none"/>
      <path d="M5.4 8.4c2.6-4.4 8.2-6 12.8-3.6"/>
      <path d="M19.8 8.6c1.9 4.6.1 9.9-4.2 12.4"/>
      <path d="M12.6 21.8C7.6 21.5 3.4 17.4 3.2 12.4"/>
    '';
  };
}
