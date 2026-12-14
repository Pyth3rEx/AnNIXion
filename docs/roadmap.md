# AnNIXion Roadmap

Development is organized in phases. Each phase produces a working, testable artifact before the next begins.

---

## Phase 1 — Flake Scaffold and ISO Build Target ✓

**Goal:** A flake that builds a bootable ISO.

- [x] `flake.nix` with inputs: `nixpkgs`, `home-manager`, `plasma-manager`
- [x] `configuration.nix` — locale, timezone, basic kernel params
- [x] Base system configuration functional
- [x] `iso/` — minimal ISO build target, boots to shell with auto-login
- [x] ISO builds with `nix build .#packages.x86_64-linux.iso`
- [x] ISO size gate in CI — fails if ISO exceeds 1900 MB (GitHub release limit)

---

## Phase 2 — Disk Layout and Full Disk Encryption ✓

**Goal:** The ISO can partition a disk, set up LUKS2 encryption, and install NixOS.

- [x] LUKS2 encryption offered by `annixion-install`, on by default — `cryptsetup` on the root partition, unlocked as `cryptroot`, ESP left unencrypted
- [x] Passphrase read twice and passed to `cryptsetup` over stdin (`--key-file -`, no trailing newline, so the key matches what is typed at the boot prompt)
- [x] Installer verifies `nixos-generate-config` emitted `boot.initrd.luks.devices` and aborts before `nixos-install` if it did not — otherwise the install succeeds and produces a system whose initrd never asks for a passphrase
- [x] Document the keymap trap: the passphrase is typed at the boot prompt under the console keymap (US by default), not the layout used during install
- [x] Tested in a VM: full install with encryption passphrase, boots successfully, decrypts on boot

> **disko is not planned.** The layout is already declared, in fifteen lines of
> `parted`. disko's payoff is btrfs subvolumes and impermanence, neither of
> which is on the roadmap; revisit only if they arrive. Encryption does not
> depend on it either way.

---

## Phase 3 — Installer ✓ (basic) / In Progress (full)

**Goal:** Running `annixion-install` from the live ISO walks through the full setup interactively.

- [x] `scripts/annixion-install` — guided bash installer bundled into the ISO
- [x] Disk selection with confirmation
- [x] GPT partitioning: ESP + root
- [x] Formats, mounts, clones config, generates hardware config, runs `nixos-install`
- [x] Installer available in live session as `annixion-install`
- [x] Auto-elevates via `sudo`, mounts by device node (no udev race), stages the generated `hardware-configuration.nix` for the flake
- [x] Installs the config to `~/.dotfiles` (its canonical location) and hands ownership to `operator` so runtime assets (wallpaper, icons, certs) resolve
- [x] Refuse to run on legacy BIOS: check `/sys/firmware/efi` before the sudo re-exec, so a machine booted in CSM mode is turned away before any disk is touched rather than failing at the boot loader with the disk already wiped
- [x] `gum` TUI for the wizard (not whiptail — smaller closure, easier to theme red/dark)
- [x] Encryption passphrase prompt (see Phase 2) — stacked on top of this wizard, closes #78
- [x] Hostname prompt (pre-filled with random `DESKTOP-XXXXXXX` style name)
- [x] Password prompt (`users.users.operator.hashedPassword`, `annixion.sysreptor.hashedPassword`)
- [x] Username prompt (`users.users.operator.name`) — turned out narrower than this once estimated: home-manager's own NixOS integration already derives `home.username`/`home.homeDirectory` from it dynamically, so only `scripts/annixion-install`'s own `/home/operator` paths and two option defaults (`home/desktop/apps-menu.nix`, `user/examples/hackthebox.nix`) needed fixing — the VM test fixtures don't exercise a renamed account and didn't need touching
- [x] Timezone selection (searchable list)
- [x] Keyboard layout selection, written as `console.keyMap` — also what the LUKS prompt will use
- [x] Profile selection (the four Firefox profiles — redteam/osint/puppet/untrusted — multi-select; new `annixion.firefox.profiles.*.enable` toggles, since none existed before this)
- [x] Desktop compositing, defaulted from the hardware rather than asked blind: `annixion.desktop.compositing` is off by default because a Hyper-V guest has no render node and KWin would rasterize every frame through llvmpipe (#167), but that is a property of the machine being installed to, not a preference — probe `/dev/dri/renderD*` and pre-select on, with the cost named, where one exists. Off costs Konsole transparency and panel blur, which reads as a theming bug rather than a performance setting, so the prompt has to say what it turns off
- [x] Nixpkgs cooldown pin — default (the repo's own), latest stable release, a specific one, N releases behind the newest, or a fixed number of days old, as a buffer against a supply-chain-compromised nixpkgs commit that hasn't been caught yet. Resolved against GitHub's API and baked into `flake.lock` via `nix flake lock --override-input`, since `nixpkgs` is a flake input resolved before any `annixion.*` option exists to hold this. Persisted in `user/.annixion-nixpkgs-pin`; a plain `nix flake update` has no memory of the override, so `annixion-nixpkgs-cooldown` (and the `update`/`upgrade` aliases, automatically) reapply it afterward. Never aborts the install on a network/API failure — degrades to the repo's own pin with a warning. Closes #39
- [ ] Secure Boot: offer key creation and enrolment (see Phase 10)
- [ ] Error handling: graceful rollback on failed partitioning or install
- [x] Fix: the script ends on `[[ ... ]] && reboot`, so declining the reboot makes a successful install exit 1

### `user/` as the install profile ✓

The installer generates the user config on a first install and consumes it on
later ones, so an install is reproducible from a folder the operator already
owns — no second config format.

- [x] First install writes the answers (password hashes, hostname, timezone, keymap, profiles, compositing) into `user/configuration.nix` — nothing the wizard collects belongs in `user/home.nix`, so that file is left alone
- [x] `--user-config <path|git-url>` imports an existing folder and skips the prompts it covers
- [x] Disk selection stays interactive in both modes — it describes the machine in front of you, not a preference
- [x] Validate a provided config **before the disk is wiped**: stage it into a clone of the flake and `nix eval` the `AnNIXion-ci` toplevel's `drvPath` (`system/hardware-stub.nix` stands in for a real machine), so an incompatible config costs seconds instead of a formatted disk
- [x] Strip `system.stateVersion` on import — it is machine state, and inheriting an old one silently changes stateful defaults with no error. "Hardware-shaped settings" otherwise fall out of the same eval check: a conflicting `fileSystems`/etc. in a candidate collides with the stub and surfaces as a rejected config, not a silent import
- [x] Retire the shared `hashedPassword`, which shipped one password hash to every install (`system/core/users.nix`), in favour of the one collected at install time — `system/sysreptor.nix`'s matching default retired the same way, same comment called out ("the roadmap retires both together")
- [x] Document that the `user/` folder is secret-bearing once it holds a password hash
- [x] Note that a provided config is arbitrary Nix evaluated as root during install — pulling one from a URL is code execution from that source

### Handling configs from older AnNIXion versions

Only what the installer generated can be migrated mechanically; hand-written Nix
can be detected but not rewritten.

- [x] `system/compat.nix` using `lib.mkRenamedOptionModule` / `mkRemovedOptionModule` for the `annixion.*` namespace — adopted as policy now, while there is still nothing to rename
- [x] Write a version stamp (`user/.annixion-version`) at generation and check it on import — a missing stamp (hand-written config) and a stamp below `MIN_CONFIG_VERSION` (`scripts/installer/validate.sh`) are both treated as "re-run the wizard, using this as defaults," never as "skip it"
- [x] On eval failure, offer edit / continue without the config / abort rather than a bare abort
- [x] `annixion-config-doctor` — same validation, runnable before `rebuild` on an installed system
- [ ] `docs/migration.md` per breaking release — nothing to migrate yet; written the first time `system/compat.nix` gains a real shim

### Installing onto an existing partition

- [ ] Install to a chosen partition, not only a whole disk — skip `mklabel`, and reuse the ESP that is already there instead of reformatting it, since a shared ESP carries another OS's boot entries
- [ ] Show the surrounding partitions in the confirmation, so it is clear what is *not* being touched
- [ ] Set `boot.loader.systemd-boot.configurationLimit` when reusing a small ESP — a 100 MiB Windows ESP fills after a few NixOS generations and breaks rebuilds

### Testing

- [x] `tests/repo/installer.sh` — run the installer with every destructive command stubbed (and `nix` itself stubbed, same as `tests/repo/cve-report.sh`) and assert the device sequence, the `--user-config` branches, the EFI guard and the reboot exit-code fix; wired into CI's "[L0] Script tests" step alongside the other `tests/repo/*.sh`. No disk, no VM, no network. The encryption branches and the LUKS guard land with #78. The nixpkgs cooldown pin (#39) lands here too — a `curl` stub backs the GitHub API calls, with assertions for every mode, the no-network degrade path, and the stamp surviving a skip-wizard `--user-config` install
- [x] `tests/repo/nixpkgs-pin.sh` — unit-level coverage of `installer/nixpkgs-pin.sh`'s resolution logic in isolation (branch offset math, release-string normalization, day-count-to-sha lookup, the no-network degrade path for every mode), stubbing only `curl`
- [ ] Manual VM install before each release — the stub test proves the right commands are issued, not that the result boots

---

## Phase 4 — Base System and User Environment ✓

**Goal:** A clean, minimal installed system that boots to a working desktop.

- [x] Default non-root user (`operator`), sudo via wheel group
- [x] Home Manager wired into flake — single `nixos-rebuild switch` handles system + user config
- [x] ZSH with autosuggestions, fast-syntax-highlighting, fzf widget integration
- [x] oh-my-zsh + oh-my-posh red-team prompt with git, exec time, exit code, clock
- [x] zoxide, fzf-tab, you-should-use, autopair, urltools, jsontools, dirhistory
- [x] tmux, xterm terminal, git declared via Home Manager
- [x] `nix.gc` — automatic weekly cleanup of old generations
- [x] `system/` — modular structure: `desktop.nix`, `xrdp.nix`, `security-tools.nix` (shell/user config lives under `home/`)
- [ ] `system/base/users.nix` — user management as a standalone module
- [x] Additional shell environment: `direnv` integration via `programs.direnv` and `nix-direnv`

---

## Phase 5 — Desktop Environment ✓ (superseded, see Phase 5b)

**Goal:** A functional desktop accessible to both technical and non-technical operators.

**Superseded decision: KDE Plasma 6 on X11**

> Reversed — see Phase 5b. Kept below for the historical record; this work
> isn't being redone, it's being gutted.

Rationale (at the time):
- Broadest audience compatibility — familiar paradigm for operators coming from Windows
- Full keyboard-driven workflow available via KRunner and Krohnkite tiling
- Stable X11 session required for reliable xrdp/Enhanced Session support
- Wayland (Plasma 6) available as a future upgrade path once xrdp Wayland support matures

- [x] KDE Plasma 6 declared in `system/desktop.nix`; per-user Plasma settings extracted to `home/desktop/plasma/` (plasma-manager)
- [x] SDDM login manager with Breeze theme
- [x] Krohnkite tiling script enabled (i3-style auto-tiling within Plasma)
- [x] KDE shortcuts via `plasma-manager`: Meta+1-4 desktops, Meta+Return terminal, Alt+F4 close
- [x] Breeze Dark theme set as default
- [x] 4 virtual desktops preconfigured
- [x] Theming pass — Breeze Dark, Slot Nord Dark icons, Nordzy cursor, JetBrains Mono
- [x] Application launcher and taskbar layout declared in Nix
- [x] Custom wallpaper and visual identity pass

---

## Phase 5b — Hyprland Migration ✓

**Goal:** Gut KDE/Plasma and X11, bring in Hyprland as the main DE.

**Decision: Hyprland (Wayland)**

Rationale:
- Tiling-native workflow — no bolted-on tiling script needed, unlike Krohnkite on Plasma
- Lighter runtime footprint than a full Plasma session
- Keyboard-driven operation stays first-class, matching the kill-chain menu's design goal
- Wayland by default — this was blocked on xrdp's Wayland backend maturity (see Phase 5a); resolved by dropping Enhanced Session entirely rather than porting it, below

- [x] Gut `system/desktop.nix`'s KDE/Plasma/SDDM path — `desktopManager.plasma6.enable` removed, `defaultSession` flips to `hyprland`, `home/desktop/plasma/` deleted
- [x] `system/desktop.nix` declares Hyprland as the compositor
- [x] Per-user Hyprland config via Home Manager (`home/desktop/hyprland/`), replacing `home/desktop/plasma/`
- [x] Status bar / launcher equivalent to the current taskbar and application menu — waybar and the Vicinae `annixion-kill-chain` extension
- [x] Theming pass carried over: palette, icons, cursor, fonts — `home/desktop/hyprland/workspace.nix`'s `gtk.*` block, decoupled from any KDE component
- [x] Keybindings carried over: desktop switching, terminal, window close, plus the Plasma-side launch-or-focus hotkeys (`home/desktop/plasma/shortcuts.nix`) ported into `home/desktop/hyprland/binds.nix` on a rewritten, Wayland-native `annixion-raise` (`hyprctl` instead of `wmctrl`/`xprop`)
- [x] KDE utility apps (Konsole, Dolphin, Kate, Ark, KCalc, Filelight, kdialog, KWallet) replaced with non-KDE equivalents (kitty, Thunar, nano, xarchiver, galculator, qdirstat, zenity; KWallet dropped with no replacement)
- [x] Resolved: Enhanced Session support (Phase 5a) depended on the KDE Plasma X11 session and had no mature Wayland path — dropped rather than ported, see Phase 5a

---

## Phase 5a — Hyper-V Enhanced Session Support ✓ (retired — see Phase 5b)

**Goal:** Full Enhanced Session (clipboard, audio, dynamic resolution, USB redirection) over vsock.

> Retired. Built and verified against the KDE Plasma X11 session from Phase 5;
> once Phase 5b gutted that session, xrdp had no Wayland backend mature
> enough to carry Enhanced Session over, so `system/xrdp.nix` was deleted
> rather than reworked. Hyper-V *guest* driver support (not RDP-specific)
> survives independently in `system/hyperv-guest.nix`. Kept below for the
> historical record.

- [x] `virtualisation.hypervGuest.enable = true`
- [x] `boot.blacklistedKernelModules = [ "hyperv_fb" ]` — forces `hyperv_drm`
- [x] `boot.kernelModules = [ "hv_sock" ]` — vsock transport loaded at boot
- [x] xrdp `ExecStart` overridden to `vsock://-1:3389` via `lib.mkForce` in `system/xrdp.nix`
- [x] `vmconnect=true` patched into xrdp.ini via `preStart` hook
- [x] KDE Plasma X11 session launches correctly over Enhanced Session
- [x] Tested on Hyper-V with Windows 10 / Windows Server hosts
- [x] Audio passthrough verified end-to-end

---

## Phase 6 — User Overlay System ✓

**Goal:** Users can drop personal dotfiles into a `user/` folder that survives reinstalls and never gets committed.

- [x] `user/` directory with stub files tracked in the repo
- [x] `user/home.nix` — optional user override, merged into base `home/` via `imports`
- [x] `user/configuration.nix` — optional system override, conditionally imported via `builtins.pathExists`
- [x] All base options use `lib.mkDefault` (priority 1000) so user overrides win at normal priority — no `lib.mkForce` needed
- [x] `user/examples/git.nix` — ready-to-use git identity and signing override
- [x] `user/examples/zsh.nix` — recon aliases and banner override example
- [x] `user/README.md` — explains what can be overridden and how, with examples

---

## Phase 7 — Firefox Profiles ✓

**Goal:** Firefox ships with three pre-configured profiles selectable from launch.

- [x] `home/firefox/default.nix` — Firefox enable, force-installed policies, desktop launchers
- [x] `home/firefox/untrusted.nix` — Unsafe Browser profile (id 0, isDefault): direct connection, uBlock only; replaces empty default profile
- [x] `home/firefox/redteam.nix` — Red Team profile: HackTools, Wappalyzer, Cookie Editor, Retire.js; search engines: Exploit-DB, CVE, NVD
- [x] `home/firefox/osint.nix` — OSINT profile: NoScript, CanvasBlocker, User-Agent Switcher, Cookie AutoDelete; search engines: Shodan, Censys, Wayback Machine
- [x] `home/firefox/puppet.nix` — Puppet Master profile: Multi-Account Containers, Temporary Containers, CanvasBlocker, User-Agent Switcher, NoScript; search engines: Yandex, Baidu, social search
- [x] Desktop launchers for each profile via `xdg.desktopEntries`
- [x] Burp proxy set at profile level (`network.proxy.*`) rather than via FoxyProxy, so interception does not depend on a third-party extension (#25); `failover_direct = false` blocks leaks if Burp is down. FoxyProxy stays installed for ad-hoc switching, shipped disabled with the Burp entry as a worked example
- [x] VPN enforcement rebuilt in the kernel (`system/vpn/`, #21/#26): enforced applications run in a dedicated cgroup slice, an nftables rule permits egress only via a tunnel interface, and `annixion-vpn-browser` / `annixion-vpn-run` hard-fail when no tunnel is up. Replaces the old SOCKS5 placeholder at 127.0.0.1:1080, which nothing ever served
- [x] VPN enforcement covers OSINT and Puppet Master. Red Team was enforced too until #37: an attribution control gating a reachability workflow made the profile unusable on internal engagements, where the target is on the LAN and no tunnel is involved. It now launches direct, with `annixion-vpn-browser "Red Team"` available when the tunnel is wanted — and Burp must go through `annixion-vpn-run` alongside it, since the browser only reaches loopback
- [ ] ResistFingerprinting flags wired in OSINT profile settings
- [x] Per-profile custom `userChrome.css` for immediate visual distinction:
  - [x] Red Team — neon crimson `#ff2244`; FoxyProxy + HackTools pinned to toolbar
  - [x] OSINT — neon amber `#ffd000`
  - [x] Puppet Master — neon green `#00e676`; container tab strip always visible
- [x] Developer button pinned to toolbar in all profiles
- [x] Firefox Account sign-in button hidden from all profiles

---

## Phase 7a — Development Environment ✓

**Goal:** Complete Nix development setup without leaving NixOS.

- [x] VSCodium module with Nix IDE extension (`home/apps/vscodium.nix`)
- [x] Language server (`nil`) configured with auto-format and linting
- [x] Development dependencies: `nixfmt`, `statix`, `deadnix`
- [x] `direnv` integration via `programs.direnv` and `nix-direnv`
- [ ] Git integration in VSCodium (GitLens, commit signing)
- [ ] Neovim + Tree-sitter alternative module (optional)

---

## Phase 8 — Tool Layers

**Goal:** RedTeam, OSINT, Privacy, and SDR tool sets as independently selectable modules.

> **Current status:** the split landed, finer than this phase planned. `catalog/`
> declares each tool in its own file — package, menu entry and mark together —
> grouped by kill-chain phase rather than by the four sets below. The per-set
> module list is therefore superseded; what remains is making a *selection*
> of tools installable, which the catalog makes a filter rather than a refactor.

- [x] ~~`system/tools/{redteam,osint,privacy,sdr}.nix` as separate modules~~ — superseded by `catalog/`, which goes one file per tool. See [architecture.md](architecture.md)
- [x] Refactor `system/security-tools.nix` into independent files
- [ ] A profile flag that selects which catalog phases are installed — surfaced in the installer as a per-set toggle (red team tools? OSINT tools? puppet tools? etc.) instead of a separate image per set
- [ ] Wire profile flags from Phase 3 installer into flake outputs
- [ ] `flake.nix` conditionally includes tool modules based on selected profile

---

## Phase 9 — Overlays and Missing Packages

**Goal:** Tools not in nixpkgs are packaged and available.

- [ ] `overlays/default.nix` wired into flake
- [ ] Audit Phase 8 tool lists — identify any tools missing from nixpkgs
- [ ] Write derivations for missing tools or point to community flakes
- [ ] Test all declared tools build and run successfully

---

## Phase 10 — Hardening and Privacy Defaults

**Goal:** System-level privacy and hardening beyond tool selection.

Pass one landed in `system/hardening.nix` — see [hardening.md](hardening.md).
Everything below is what remains; the next pass gets its own branch.

- [x] Kernel hardening:
  - [x] `kernel.dmesg_restrict = 1` — restrict dmesg to root
  - [x] `kernel.kptr_restrict = 2` — hide kernel pointers
  - [x] `kernel.yama.ptrace_scope` — set to `1`, not the `2` originally planned: `2` breaks `gdb ./target` and `strace -f`, which this distro exists to run
  - [ ] ~~`kernel.unprivileged_userns_clone = 0`~~ — **not doing this**: it breaks bubblewrap, which `annixion-vpn-run` uses to confine DNS, and Firefox's own content sandbox
- [ ] Secure Boot:
  - [ ] `lanzaboote` flake input and module, replacing `systemd-boot`
  - [ ] Opt-in (`annixion.secureBoot.enable`, default off) — it cannot be on by default, because the PKI bundle only exists after `sbctl create-keys` has run on that machine, and enabling it blind makes the next `rebuild` unbootable
  - [ ] Helper command wrapping `sbctl create-keys` and `enroll-keys --microsoft` (keeping Microsoft's certs, or option ROMs and any dual-booted OS stop validating)
  - [ ] Document the flow: the ISO cannot ship Secure Boot–bootable without a Microsoft-signed shim, so it is install with SB off → enrol keys → turn SB on
  - [ ] Note the storage dependency: the PKI bundle must live on persistent storage, so this lands after encryption
- [ ] Boot chain, other:
  - [ ] Move to `boot.initrd.systemd` — upstream drops scripted stage 1 in 26.11
- [ ] Network privacy:
  - [x] Firewall with deny-by-default inbound rules (NixOS firewall, no ports open — not UFW)
  - [ ] MAC randomization on all interfaces at boot
  - [ ] IPv6 privacy extensions enabled
- [ ] systemd hardening:
  - [x] Disable unnecessary services (OpenSSH, ModemManager, geoclue, fwupd, avahi, printing, KDE PIM)
  - [x] ~~Unit sandboxing for the services that remain — xrdp first, it is the only remotely reachable one~~ moot: xrdp is gone entirely (Phase 5a retired)
  - [ ] Harden tmpfiles cleanup
- [x] Accounts:
  - [x] Retire the shared `operator` password hash (done in Phase 3 — the installer collects a per-install hash and the system refuses to evaluate without one)
- [ ] Audit:
  - [ ] Verify system does not contact unknown hosts on boot
  - [ ] Baseline network traffic analysis
  - [ ] Document all default network connections and how to disable them
  - [x] Publish a CycloneDX SBOM as a release asset — what is in the closure, captured at release time, while it is still knowable
  - [x] Publish the build closure alongside it, and a readable page splitting what runs from what merely built it
  - [x] Measure closure size and store-path count at release time rather than quoting a figure from a past one
  - [x] Weekly-regenerated CVE status page over that SBOM, linked from each release
  - [ ] `nix run .#cve-audit` — scan the running system for known CVEs

---

## Phase 11 — Polish and Documentation ✓ (partial)

**Goal:** Someone who has never used NixOS can follow the README and get a working install.

- [x] ISO tested on real hardware (at least one machine type)
- [x] Install instructions cover both ISO and existing-NixOS paths
- [x] `CONTRIBUTING.md` for people who want to add tools or profiles
- [x] `SECURITY.md` documenting hardening decisions and what is not hardened
- [x] `docs/faq.md` addressing common setup questions
- [x] Versioned releases with tagged ISOs (semantic versioning via `VERSION` file)
- [ ] Release notes per version
- [x] GitHub Actions CI — flake eval, system closure build, VM tests, ISO build + size gate, release publish
- [ ] Sign the ISO in CI — a detached GPG signature over `SHA256SUMS`, signing key in Actions secrets, public key committed and fingerprint in the README. The release job now publishes `SHA256SUMS` over the ISO and the SBOM; the signature is what is still missing
- [ ] Document UEFI as a requirement — the ISO is a hybrid image and boots happily in legacy mode, then fails at the very end of the install with the disk already wiped. Requirements section, the Rufus setting that produces a UEFI stick (`GPT` + `UEFI (non CSM)`), the firmware settings to change, and the `ls /sys/firmware/efi` check
- [ ] Document the one BIOS path that does work: an existing BIOS-booted NixOS install can override `boot.loader.systemd-boot.enable` (it is `mkDefault`) and keep GRUB — disabling systemd-boot explicitly is required or NixOS trips its one-boot-loader assertion

---

## Non-goals

- **Legacy BIOS / CSM boot.** AnNIXion is UEFI-only: `systemd-boot` is a UEFI
  boot loader and the installer writes GPT + ESP. Supporting BIOS would mean a
  second boot loader path, a second partition layout and a second CI target, to
  serve hardware that predates the tooling this distro ships.
- **disko.** See Phase 2.

---

## Deferred / Future Ideas

- ARM64 / Raspberry Pi image target
- Mullvad kill-switch integration at the NixOS firewall level
- Auto-updating tool definitions via flake inputs and pinned tool versions
- Offline package cache for air-gapped deployments
- Rootless container tool environments — shipped as Docker in `system/docker.nix`; podman remains the option if a daemonless runtime is wanted instead
