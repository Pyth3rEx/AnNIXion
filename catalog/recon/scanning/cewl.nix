# Custom Wordlist Generator
_: {
  package = p: p.cewl;
  name = "CeWL";
  genericName = "Custom Wordlist Generator";
  description = ''
    CeWL spiders a site and builds a wordlist from the words it finds on the
    page — a target-specific dictionary for password spraying or cracking,
    built from the target's own vocabulary instead of a generic list.
  '';
  docs = "https://digi.ninja/projects/cewl.php";
  snippets = [
    {
      label = "Basic wordlist, depth 2";
      command = "cewl -d 2 -w wordlist.txt <URL>";
    }
    {
      label = "Also pull email addresses";
      command = "cewl -e -d 2 -w wordlist.txt <URL>";
    }
  ];
  exec = "cewl";
  launch = "hold"; # kitty, shell kept open afterwards
  mark = {
    class = "probe";
    body = ''
      <path d="M2.2 20.1q.1-8.4 1.4-16.7 8.4-.9 16.8 0 1.3 8.3 1.4 16.7-9.8.7-19.6 0z"/>
      <path d="M6.8 7.6q5.2-.4 10.4 0M6.8 11.4q5.2-.4 10.4 0M6.8 15.2q3.5-.3 7 0"/>
    '';
  };
}
