# Black box WordPress vulnerability scanner
_: {
  package = p: p.wpscan;
  name = "WPScan";
  genericName = "WordPress Vulnerability Scanner";
  comment = "Black box WordPress vulnerability scanner";
  description = ''
    WPScan enumerates a WordPress install's core, plugin and theme versions
    and checks them against a vulnerability database. Enumeration works
    unauthenticated; the vulnerability-database lookups need a free API
    token from wpscan.com, passed with `--api-token`.
  '';
  docs = "https://github.com/wpscanteam/wpscan";
  snippets = [
    {
      label = "Full scan with vulnerability data";
      command = "wpscan --url <URL> --api-token <TOKEN> -e vp,vt,u";
    }
    {
      label = "Enumerate users and plugins, no token needed";
      command = "wpscan --url <URL> -e u,p";
    }
    {
      label = "Password-guess a known user";
      command = "wpscan --url <URL> -U <user> -P wordlist.txt";
    }
  ];
  exec = "wpscan";
  launch = "hold"; # konsole, shell kept open afterwards
  mark = {
    class = "probe";
    body = ''
      <path d="M4 3.4 12 1.8 20 3.4c.4 6.5.2 11-1.8 14.8C16.4 21.3 14 22.8 12 23.4 10 22.8 7.6 21.3 5.8 18.2 3.8 14.4 3.6 9.9 4 3.4z"/>
      <path d="M8.4 10.6 11 13.4 9.6 15.8 14.2 15.8 12.6 19"/>
    '';
  };
}
