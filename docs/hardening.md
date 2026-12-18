# Hardening

`system/hardening.nix` removes services, packages and kernel features AnNIXion
does not need, so what remains is what it actually uses.

## Restoring anything

Every setting is applied at priority 900. That beats the `lib.mkDefault` several
of them carry upstream, while still losing to a plain assignment in
`user/configuration.nix` (priority 100). Restoring something is one line, and
never needs `lib.mkForce`:

```nix
# user/configuration.nix
services.openssh.enable = true;
```

## What is disabled

| Setting | Why |
|---|---|
| `services.openssh` | Was the only remotely reachable service, on `0.0.0.0:22` with password authentication. There is no remote path onto the desktop at all now (no RDP) — the console is the only way in. |
| `networking.modemmanager` | Probes serial and USB devices. NetworkManager enables it whether or not a modem exists. |
| `services.orca`, `services.speechd` | A leftover guard from when `desktopManager.plasma6` (which auto-enables the Orca screen reader, pulling in speech-dispatcher and the at-spi2 bus) was active; harmless to leave now that nothing auto-enables it, since Hyprland carries no such default. **This is an accessibility feature**: set `services.orca.enable = true;` and the other two follow. |
| `services.power-profiles-daemon` | Laptop power profiles. |
| `environment.defaultPackages` | Was `perl`, `rsync`, `strace`. None are needed to boot or run. |
| `documentation.nixos`, `.info`, `.doc` | Offline manuals. **Man pages stay** — this is a tooling distro, so only the three sub-switches are set. `documentation.enable` is the master gate and takes man pages with it. |
| `environment.stub-ld` | Loader stub for unpatched foreign binaries. |
| `nix.settings.allowed-users` | Defaulted to `*`, letting any account submit builds. Now `@wheel`. |
| Firewall ports | Nothing listens that should be reachable, so nothing is opened. |

The **NUR** flake input was removed: it was declared and referenced nowhere, so
it pinned a community package collection into the lock file and every evaluation
for nothing.

## Kernel

`security.protectKernelImage` is on, along with sysctls covering `dmesg`,
kernel pointers, kexec, unprivileged BPF, source routing and ICMP redirects.
`kernel.yama.ptrace_scope = 1` restricts `ptrace` to a debugger's own children —
`gdb ./target` and `strace -f` still work; attaching to an unrelated running PID
needs root.

Uncommon network protocols (`dccp`, `sctp`, `rds`, `tipc`, `ax25`, …) and exotic
filesystems (`cramfs`, `hfsplus`, …) are blacklisted. `squashfs` and
`usb-storage` are deliberately **not** — the live ISO needs one, removable media
the other.

## What is deliberately left alone

Three of the obvious next steps break things AnNIXion depends on:

- **`security.lockKernelModules`** — blocks module loading after boot, so
  `ip link add type wireguard` fails and VPN enforcement goes with it.
- **`kernel.unprivileged_userns_clone = 0`** — the usual next hardening step,
  and it breaks bubblewrap, which `annixion-vpn-run` uses to confine DNS, along
  with Firefox's own content sandbox.
- **`rp_filter = 1`** — strict reverse-path filtering drops the asymmetric paths
  a policy-routed WireGuard tunnel creates.

`udisks2`, `upower`, `gvfs`, wifi and `xdg.portal` stay enabled: USB mounting
through Thunar, the waybar battery module, wireless on laptop installs, and
the portal the GTK and Flatpak file choosers go through. `udisks2`, `upower`
and `gvfs` need an explicit `lib.mkDefault true` in `system/desktop.nix` now —
`desktopManager.plasma6` used to default all three on, and Hyprland's own
module carries no such default. Without `gvfs` specifically, Thunar's sidebar
never lists removable devices and nothing auto-mounts, even with `udisks2`
running — `udisks2` only exposes the D-Bus API, and GTK/GIO apps only read it
through `gvfs`'s udisks2 volume monitor. `xdg.portal` is still set at normal
priority by
Hyprland's own NixOS module, so priority 900 cannot move it in any case — it
would take `mkForce`, and the result would be a broken file chooser. `polkit`
and `pkexec` stay because `hyprpolkitagent` needs them for privileged
actions, and the control centre killswitch goes through polkit.

`kleopatra`, `okular`, `gwenview` and `spectacle` stay: they're how you read
what you collect, independent of the desktop session.

## Offensive networking

The firewall drops all inbound and `system/hardening.nix` pins the ICMP-redirect and
source-route sysctls off. That is right for a workstation and wrong mid-engagement: a
reverse shell is an *inbound* connection, so the target's callback to your handler is
dropped before Metasploit sees it — the exploit "completes" with no session — and
redirect/MITM and pivoting are blocked.

`system/offensive-net.nix` is an opt-in runtime toggle for exactly that window.
`annixion-install`'s wizard asks whether to enable it; answering no (or re-running
`annixion-config-doctor` later) leaves it off. Enable it by hand per host instead:

```nix
# user/configuration.nix
annixion.offensiveNet.enable = true;
# annixion.offensiveNet.trustedInterfaces = [ "tun0" "wg0" ];  # default [ "tun0" ]
```

Enabling only installs the machinery; the box still **boots hardened**. Arm it for the
session:

```
annixion-offensive on       # open inbound on the VPN interface, relax redirect/MITM
annixion-offensive status
annixion-offensive off      # restore the hardened posture (a reboot does the same)
```

`on` inserts a terminal accept for each `trustedInterfaces` entry at the top of the
`nixos-fw` input chain and sets the redirect/source-route sysctls to 1; `off` removes
them. The control centre (`annixion-cc`) carries the same toggle when the module is
enabled, and `wheel` may flip the service without a password.

Scope and caveats:

- Only inbound on the named interface(s) is opened — the real NICs stay closed, and
  trusting an interface that is not up does nothing.
- The accept lives in the live firewall ruleset, so a `systemctl restart firewall` or a
  rebuild drops it; re-arm with `annixion-offensive on`.
- It does **not** touch the VPN killswitch. That is egress-only and scoped to
  `annixion-vpn.slice`; a handler in a normal shell is unaffected either way.
- `annixion.offensiveNet.relaxRedirects = false` keeps the redirect/source-route
  sysctls hardened while still opening inbound.

## Docker

`system/docker.nix` runs the daemon **rootless** — as the desktop user, not as
root. That is the whole reason the module exists rather than a one-line
`virtualisation.docker.enable = true`.

A rootful daemon listens on a socket owned by root, and everyone who may talk to
it is in the `docker` group. That group is not a lesser privilege: a member runs
`docker run -v /:/host` and reads or writes the entire filesystem as root, with
no password and no polkit prompt. Adding the operator to it would hand every
process in the session a way around everything else on this page. Rootless keeps
containers at exactly the privilege of the account that started them, and
creates no `docker` group at all.

What rootless costs, and when to give it up:

| Needs rootful | Why |
|---|---|
| `--net=host` against the real host stack | rootless containers live in their own network namespace |
| Binding a port below 1024 | no `CAP_NET_BIND_SERVICE` on the host side |
| Raw sockets — a container running `nmap -sS`, `arpspoof`, a sniffer | no `CAP_NET_RAW` on the host interface |

Those are real needs on this machine, so the escape hatch is one line:

```nix
# user/configuration.nix
annixion.docker.rootless = false;
```

It enables the root daemon and puts the operator in the `docker` group. Take it
when a container genuinely needs the host network — not to make a permission
error go away.

**Containers are outside the VPN killswitch.** `system/vpn/`
matches one cgroup, `annixion-vpn.slice` under the user manager, and arms
nftables against it. A container is not in that cgroup under either daemon:
rootful containers sit under `system.slice`, and even the rootless daemon runs
as its own user unit rather than inside the enforced slice. So a container's
traffic leaves through whatever route the host has, tunnel or not, and it keeps
leaving after the tunnel drops. If what runs in the container must be tunnelled,
tunnel it inside the container or start the whole daemon under
`annixion-vpn-run` — do not assume the killswitch reaches it.

## File visibility

A hidden file is one you cannot judge, and this machine exists to handle other
people's artefacts. `home/desktop/file-visibility.nix` turns concealment off in each
place that does it independently:

| Where | How |
|---|---|
| Thunar | `LastShowHidden` in `thunarrc` |
| GTK file chooser (Firefox, and every Qt app's open/save dialog via `platformTheme.name = "gtk"`) | `show-hidden` via dconf, for GTK3 and GTK4 |
| `rg` and `fd` | `--hidden`, which they otherwise skip |

`--hidden` still honours `.gitignore`; add `--no-ignore` to
`programs.ripgrep.arguments` if you want that gone too.

**Extensions need no setting.** Thunar and the GTK file chooser always render
the whole filename — there is no hide-known-extensions behaviour to switch
off. The one thing that still masks a name is a `.desktop` file, which shows
its `Name=` field rather than the filename it has. Nothing offers a toggle
for this; it's answered instead by refusing to run a `.desktop` file that is
not both executable and trusted.

## Measured effect

Against the same configuration without `system/hardening.nix`:

| | Baseline | Hardened |
|---|---|---|
| Closure size | 24.57 GiB | 23.36 GiB |
| Store paths | 2746 | 2622 |
| Binaries on PATH | 1477 | 1380 |
| systemd system units | 146 | 136 |

Units removed: `sshd` (and its socket/keygen units), `ModemManager`,
`power-profiles-daemon`, `speech-dispatcherd`, `fwupd` (and its refresh timer),
`geoclue`.
