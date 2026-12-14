# Hyprland Desktop

Hyprland is the only desktop session, offered (and selected by default) at the
login screen (#223 — originally offered alongside KDE Plasma; Plasma itself is
gone now).

Configuration lives in `home/desktop/hyprland/`, with the parts only root can
set in `system/hyprland.nix`:

| File | Contents |
|---|---|
| `system/hyprland.nix` | `programs.hyprland.enable` — the compositor, its `cap_sys_nice` wrapper, the portal, and the PAM service hyprlock authenticates against |
| `home/desktop/hyprland/default.nix` | The session module: what it imports, and why `package`/`portalPackage` are `null` |
| `home/desktop/hyprland/binds.nix` | Every keybind, listed below |
| `home/desktop/hyprland/workspace.nix` | Layout, gaps, borders, rounding, opacity, blur, cursor and wallpaper |
| `home/desktop/hyprland/displays.nix` | nwg-displays, `forceReapply`, and the `annixion-monitor-roles` workspace/wallpaper resolver |
| `home/desktop/hyprland/palette.nix` | `annixion.desktop.hyprland.palette` — the colours waybar, hyprlock and the launcher all read |
| `home/desktop/hyprland/waybar/` | The status bars, their modules and their CSS |
| `home/desktop/hyprland/waybar/launcher.nix` | Runtime process that picks which connector gets mainBar vs centralBar, replacing home-manager's own waybar.service |
| `home/desktop/hyprland/vicinae.nix` | The Vicinae launcher, its theme, and the AnNIXion kill-chain extension |
| `home/desktop/hyprland/hyprlock.nix` | Lock screen |
| `home/desktop/hyprland/hypridle.nix` | Idle timeouts — what locks the session and blanks the display |

---

## Starting the session

Choose **Hyprland** in SDDM's session picker. Four user services come up with
it, each tied to `graphical-session.target`, so they start and stop with the
compositor rather than with the login:

| Service | What it does |
|---|---|
| `waybar` | The status bar(s) |
| `hyprpaper` | Wallpaper (`assets/branding/wallpapers/wallpaper_1.png`) |
| `vicinae` | The launcher server, so `SUPER` + `R` opens instantly |
| `hypridle` | Lock and display-off timeouts |

A rebuild regenerates `~/.config/hypr/hyprland.conf`, but does not apply it to
the running compositor: home-manager's reload hook only fires when it owns the
Hyprland package, and `default.nix` sets `package = null` so the system module
can own it instead. Run `hyprctl reload` after a rebuild to pick up a changed
bind, border colour or window rule. The services are separate again —
`systemctl --user restart waybar` for a bar change.

---

## Keybinds

These are Hyprland's own default chords — the ones in the example config shipped
inside the package (`share/hypr/hyprland.lua`) and on the upstream wiki — with
AnNIXion's terminal and launcher dropped onto them, plus the ones below marked
as not upstream.

`SUPER` is the Windows key.

| Chord | Action |
|---|---|
| `SUPER` + `Q` | kitty |
| `SUPER` + `R` | Vicinae launcher |
| `SUPER` + `C` | Close the focused window |
| `SUPER` + `V` | Toggle floating for the focused window |
| `SUPER` + `←` `→` `↑` `↓` | Move focus in that direction |
| `SUPER` + `1`…`0` | Switch to that workspace **on the monitor under your cursor** — **not** upstream's plain `workspace` dispatcher: that only jumps focus to wherever the workspace already lives, it never relocates it, so switching from a monitor that didn't already own it would leave your cursor behind. Each chord instead chains `moveworkspacetomonitor <N> current` (`current` = the monitor under the cursor, since `follow_mouse = 1`) with the `workspace <N>` switch |
| `SUPER` + `SHIFT` + `1`…`0` | Move the focused window to that workspace |
| `SUPER` + left-drag | Move the window under the cursor |
| `SUPER` + right-drag | Resize the window under the cursor |
| `SUPER` + `L` | Lock the session — **not** a Hyprland default, kept because hypridle otherwise only locks on timeout and before sleep |
| `SUPER` + `SHIFT` + `D` | Open nwg-displays — **not** a Hyprland default, drag monitors into place and save; see [Monitors](#monitors) |
| `SUPER` + `SHIFT` + `M` | Re-resolve workspace pins and per-monitor wallpaper by role — **not** a Hyprland default, run after plugging/unplugging a monitor; see [Monitors](#monitors) |
| `SUPER` + `SHIFT` + `C` | AnNIXion control center (Wi-Fi, Bluetooth, killswitch) |
| `SUPER` + `F1`…`F12` | Launch or focus an application — see [Launch or focus](#launch-or-focus) |
| `SUPER` + `M` | End the session, back to SDDM |

Nothing else is bound. Fullscreen, the special "magic" workspace,
`togglesplit`, `pseudo` and the media keys are all available in Hyprland and
deliberately left unbound here — add the ones you want rather than inheriting
someone else's muscle memory.

### Launch or focus

`SUPER` + `F1`…`F12` (`home/desktop/hyprland/binds.nix`) don't start a second
copy of a running app. Each one calls `annixion-raise`
(`home/desktop/window-raise.nix`), which matches a glob against every
window's Hyprland `class`/`initialClass` (`hyprctl clients -j`), focuses the
first hit, cycles through the rest on repeated presses, and only runs the
command when nothing matches.

| Key | Application |
|---|---|
| `F1` | kitty |
| `F2` | kitty as root — red background, `sudo -i` |
| `F3` | Thunar |
| `F4` | Firefox — Red Team, with Burp Suite behind it |
| `F5` | Firefox — OSINT |
| `F6` | Firefox — Puppet Master |
| `F7` | Burp Suite |
| `F8` | Metasploit |
| `F9` | Wireshark |
| `F10` | Ghidra |
| `F11` | VSCodium |
| `F12` | Obsidian |

That only works where the windows are distinguishable, and two cases are not
by default. Every Firefox profile reports the same class — the desktop
entries in `home/firefox/default.nix` set `MOZ_APP_REMOTINGNAME` per profile,
which is what turns it into `firefox-red`, `firefox-osint`, `firefox-puppet`.
Every kitty window reports `kitty` too, so the root and Metasploit terminals
pass `--class kitty-root` / `--class kitty-msf` to set it explicitly.

### Adding your own

`settings.bind` is a list, and lists from separate modules concatenate, so
`user/home.nix` adds binds without restating the ones above and without
`lib.mkForce`:

```nix
{
  wayland.windowManager.hyprland.settings = {
    bind = [
      "SUPER, F, fullscreen, 0"
      "SUPER, E, exec, thunar"
      "SUPER, S, togglespecialworkspace, magic"
    ];

    # Volume and brightness keep working on a locked screen; bindel repeats
    # while the key is held.
    bindel = [
      ",XF86AudioRaiseVolume, exec, wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
      ",XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
    ];
  };
}
```

To *drop* a shipped bind rather than add to it, use `unbind` — it lands near the
end of the generated file, after every `bind` line, which is the order Hyprland
needs:

```nix
{
  wayland.windowManager.hyprland.settings = {
    unbind = [ "SUPER, C" ];
    bind = [ "ALT, F4, killactive" ];
  };
}
```

---

## Workspaces

Five, numbered 1–5, all persistent: waybar draws them whether or not anything is
on them (`waybar/modules/workspace.nix`). The icons are Pac-Man — `󰮯` for the
active workspace, `󰊠` for one visible on another monitor, `󰧟` for one that is
not displayed — and each workspace's capsule lists icons for the windows on it,
so the bar doubles as the window list.

The layout is `dwindle` with `preserve_split`, 5 px inner gaps, 10 px outer and
a 1 px border. Focus follows the mouse (`follow_mouse = 1`), and the pointer
does not warp when focus changes.

---

## Monitors

Nothing in this catalog names a connector (`eDP-1` is the one exception —
laptop panels reliably keep that name). DP-N numbering isn't stable: it can
renumber across a reboot or a dock reconnect, and two identical monitors on
the same machine can even share one EDID, so Hyprland can't always tell them
apart by description either. Position, workspace pinning and per-monitor
wallpaper are each handled by *role* (primary vs secondary) instead, resolved
at runtime against whatever `hyprctl monitors -j` reports right now.

**Position.** `SUPER` + `SHIFT` + `D` opens
[nwg-displays](https://github.com/nwg-piotr/nwg-displays), a GTK GUI for
dragging outputs into place, setting resolution/scale/refresh and hitting
Apply/Save. Saved layouts land in `~/.config/hypr/monitors.conf`, which the
generated `hyprland.conf` sources *after* the `settings.monitor` lines from
[Per-machine settings](#per-machine-settings) — so whatever is in that file
wins per output name. What happens to it on a rebuild depends on
`annixion.desktop.hyprland.monitors.forceReapply`:

| Value | Behaviour |
|---|---|
| `true` (default) | Every `home-manager switch` overwrites `monitors.conf` from `settings.monitor` again, so Nix stays the single source of truth and nwg-displays changes are scratch space only |
| `false` | `monitors.conf` is seeded from `settings.monitor` once, then left alone — a layout saved with nwg-displays survives future rebuilds instead of snapping back |

```nix
{ annixion.desktop.hyprland.monitors.forceReapply = false; }
```

Flip it once you're happy with a layout nwg-displays saved; flip it back to
`true` whenever you want a rebuild to re-pin everything from `settings.monitor`
(e.g. after editing that list, or discarding a GUI experiment). Position is
the one piece that genuinely can't be made connector-agnostic: two identical
monitors are, electrically, indistinguishable, so which physical one sits
left vs right is a human call every time the ports renumber.

**Workspace pinning and wallpaper.** `home/desktop/hyprland/displays.nix`'s
`annixion-monitor-roles` runs at session start (`exec-once`) and again on
`SUPER` + `SHIFT` + `M`. It sorts `hyprctl monitors -j`'s connector names,
picks the `eDP-*` panel as primary if one is present (else whichever name
sorts first), and pins workspace 1 to primary, workspace 2 to the next
connector, workspace 3 to the one after, and so on — then applies
`annixion.desktop.hyprland.wallpapers.primary`/`.secondaries` the same way,
in that same sorted order. Re-run it by hand with `SUPER` + `SHIFT` + `M`
after plugging or unplugging a monitor; nothing watches for hotplug
automatically, since reassigning workspaces live while you're using them is
disruptive enough that it shouldn't happen without asking.

```nix
{
  annixion.desktop.hyprland.wallpapers = {
    primary = "/path/to/laptop-panel.jpg";
    secondaries = [ "/path/to/second-monitor.jpg" "/path/to/third-monitor.jpg" ];
  };
}
```

---

## The bar

Two waybar configurations, not one: **mainBar** carries everything,
**centralBar** is a workspaces/idle/power-profile-only strip with its own
independent address pill. Nothing here names a connector either:
`home/desktop/hyprland/waybar/launcher.nix` runs its own systemd service
(still called `waybar`, so `systemctl --user restart waybar` still works)
that queries `hyprctl monitors -j` every couple of seconds and launches one
waybar *process* per connected output — mainBar on primary (the `eDP-*`
panel, or whichever connector sorts first), centralBar on everything else —
restarting the set only when the connected outputs actually change.

Waybar has no way to tell a custom module's exec/on-click script which
output its own bar is drawn on, which is why centralBar used to need a
distinct module (and state file) baked in per connector name at build time.
Running one waybar process per output sidesteps that: each process gets
`$ANNIXION_WAYBAR_OUTPUT` set in its environment, and `modules/network-info.nix`
reads that at runtime for its click-cycle state file instead, so the same
module definition works unmodified on every screen.

mainBar, left to right:

| Module | Behaviour |
|---|---|
| Distro drawer | The NixOS logo; opening it slides out kitty, VSCodium, Obsidian, OnlyOffice, Thunar and Firefox buttons |
| Storage | Disk and memory |
| System | Temperature and CPU |
| Connections drawer | Wi-Fi, wired and Bluetooth state. The wired pill tracks whichever ethernet NIC NetworkManager reports connected, not a fixed interface. Click the Wi-Fi pill for `nmtui`'s live scan (right-click for `nm-connection-editor`), the wired pill for `nm-connection-editor`, the Bluetooth one for `blueman-manager`; right-click Bluetooth to `rfkill toggle`, and scroll up/down on the Wi-Fi pill for `nmcli radio wifi on`/`off` |
| Address pill | `<count> · <address>` — the address on the default route's interface. Click to cycle through every other address, including VPN interfaces, then a minimized icon-only state; right-click copies the currently shown address to the clipboard; middle-click for `nm-connection-editor`. The tooltip lists every address, plus any proxy in the environment. Every monitor, mainBar or centralBar, gets its own independent pill — see [The bar](#the-bar) |
| Offensive-mode toggle | Only present when `annixion.offensiveNet.enable` is on. `󰒘` safe, `󰞇` armed (white-on-red capsule when armed); click toggles `annixion-offensive.service`. See [Usage](usage.md#commands) |
| Power profile | The active `power-profiles-daemon` profile |
| Workspaces | Described above |
| Idle inhibitor | `󰛩` normal, `󰛨` inhibited — click to keep the screen awake through a long scan or a transfer |
| Music pill | Whatever MPRIS player last changed state, via `playerctld` |
| Audio drawer | Volume icon, a slider and the microphone. Click for `pavucontrol` |
| Battery | Percentage, with health, wattage and cycle count in the tooltip. Waybar drops the module on a machine with no battery |
| Keyboard layout | The active layout, read off the keyboard named in `keyboardName` |
| Clock | Time, with a calendar in the tooltip |
| Tray drawer | Collapsed by default; the arrow opens the system tray |

The colours come from `annixion.desktop.hyprland.palette` through a generated
CSS prelude, so retheming the bar means changing the palette, not the
stylesheet.

---

## Lock and idle

`hypridle` runs two listeners: at **10 minutes** it locks with hyprlock, at
**15 minutes** it turns the display off (`dpms off`), and it locks again before
sleep. `SUPER` + `L` locks on demand; the bar's idle inhibitor suppresses both
timeouts while it is lit.

hyprlock shows the clock over the blurred void wallpaper with a single password
field. It authenticates through `security.pam.services.hyprlock` from
`system/hyprland.nix` — without that the lock screen renders but rejects every
password, which is worth knowing if you ever carve the desktop out of a custom
system module.

Timeouts are per-machine taste; override them in `user/home.nix`:

```nix
{
  services.hypridle.settings.listener = lib.mkForce [
    { timeout = 300; on-timeout = "hyprlock"; }
  ];
}
```

---

## The launcher

`SUPER` + `R` opens Vicinae. The empty-query view pins **AnNIXion** at the top:
the kill-chain extension (`vicinae-extension/`), which walks the same catalog
the application menu is built from — phase, then subcategory, then tool. The
detail panel for a tool shows its description, a link to its official manual and
copyable example commands where the catalog entry provides them (see
[Architecture](architecture.md)).

Everything else Vicinae does is still there: typing filters applications and
files, and `vicinae` is on `PATH` if you want to drive it from a script.

---

## Per-machine settings

Two things cannot have a sensible default in the repository, because they name
hardware. Both belong in `user/home.nix`, which wins over the module's
`mkDefault` without `lib.mkForce`:

| Setting | Why |
|---|---|
| `annixion.desktop.hyprland.waybar.keyboardName` | Hyprland reports power buttons and hotkey rails as "keyboards" too. Unpinned, the layout widget can land on one that errors and disables itself. Names come from `hyprctl devices -j` |
| `annixion.desktop.compositing` | Off by default: blur, shadows and animations cost a render node a VM guest may not have. Turn it on wherever bare metal can pay for it |

```nix
{
  annixion.desktop.hyprland.waybar.keyboardName = "at-translated-set-2-keyboard";
}
```

`annixion.desktop.compositing` is a system option, so it goes in
`user/configuration.nix` rather than `user/home.nix`.

Monitor position, workspace pinning, waybar's per-output layout and
per-monitor wallpaper all used to live here too, keyed by connector name —
see [Monitors](#monitors) and [The bar](#the-bar) for why they're resolved
by role at runtime instead.

---

## Tests

| Test | What it asserts |
|---|---|
| `tests/shell/hyprland-compositing.sh` | Blur, shadow and animations are off by default and that the `annixion.desktop.compositing` switch actually reaches `hyprland.conf` |
| `tests/system/hyprland-session.nix` | Hyprland starts and answers over IPC, with the `cap_sys_nice` wrapper and hyprlock's PAM file in place |

See [Testing](testing.md) for how to run them.
