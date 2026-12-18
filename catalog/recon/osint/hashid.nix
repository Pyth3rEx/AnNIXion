# Hash Type Identifier
_: {
  package = p: p.hashid;
  name = "HashID";
  genericName = "Hash Type Identifier";
  description = ''
    hashID matches a hash's format against hundreds of known algorithms and
    lists every plausible candidate, ranked by likelihood — the first step
    before picking a cracking mode for hashcat or John.
  '';
  docs = "https://github.com/psypanda/hashID";
  snippets = [
    {
      label = "Identify a single hash";
      command = "hashid '<hash>'";
    }
    {
      label = "Identify every hash in a file";
      command = "hashid -f <file>";
    }
  ];
  exec = "hashid";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "passive";
    body = ''
      <path d="M2 4 12 1.8 22 4c.4 6.4.2 11-1.8 14.8C18.4 21.9 15.4 23.3 12 23.8 8.6 23.3 5.6 21.9 3.8 18.8 1.8 15 1.6 10.4 2 4z"/>
      <path d="M8.2 9.4 15.8 9.4M8.2 13.6 15.8 13.6M8.2 17.8 12.6 17.8"/>
    '';
  };
}
