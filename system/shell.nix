# Zsh for every login, and the oh-my-posh prompt for the shells Home Manager
# does not own — root, mainly.
{
  lib,
  pkgs,
  ...
}:

let
  theme = (pkgs.formats.json { }).generate "oh-my-posh.json" (import ../home/shell/omp-theme.nix);

  init = shell: ''eval "$(${lib.getExe pkgs.oh-my-posh} init ${shell} --config ${theme})"'';

  # A standard offensive/OSINT library set, so scripts reach for these
  # without a per-engagement `pip install`. Kept on the default interpreter
  # (3.13, not 3.14) so it matches every other package in the closure that
  # builds against `python3Packages` — a second interpreter version would
  # mean a second, incompatible site-packages tree.
  python3' = pkgs.python3.withPackages (
    ps: with ps; [
      requests
      beautifulsoup4
      lxml
      pwntools
      scapy
      paramiko
      pycryptodome
      dnspython
    ]
  );
in

{
  # What the shared shell config actually calls: aliases (cat, ftp, serve,
  # gs), the oh-my-zsh colorize plugin, and the nix-shell hand-off.
  environment.systemPackages = with pkgs; [
    any-nix-shell
    bat
    chroma
    curl
    fd
    git
    jq
    inetutils
    lftp
    python3'
    ripgrep
  ];

  programs.zsh.enable = lib.mkDefault true;

  # 900 beats the mkDefault bashInteractive nixpkgs sets, without blocking a
  # plain override in user/configuration.nix. Root follows it too.
  users.defaultUserShell = lib.mkOverride 900 pkgs.zsh;

  # Nothing else starts a prompt in bash, so this one is unguarded.
  programs.bash.promptInit = lib.mkDefault (init "bash");

  # Home Manager starts the prompt for users it manages, and its ~/.zshrc runs
  # after this, so skip them rather than initialising twice.
  programs.zsh.promptInit = lib.mkDefault ''
    if [ ! -e "$HOME/.config/oh-my-posh/config.json" ]; then
      ${init "zsh"}
    fi
  '';
}
