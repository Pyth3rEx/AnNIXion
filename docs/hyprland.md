# Hyprland Desktop

Hyprland is offered at the login screen alongside KDE Plasma, not instead of it
(#223). `services.displayManager.defaultSession` stays `plasmax11`, so Plasma is
still what you get unless you pick Hyprland yourself, and the Hyper-V Enhanced
Session path stays on Plasma regardless — xrdp drives its own session.

Configuration lives in `home/desktop/hyprland/`, with the parts only root can
set in `system/hyprland.nix`:

| File | Contents |
|---|---|
| `system/hyprland.nix` | `programs.hyprland.enable` — the compositor, its `cap_sys_nice` wrapper, the portal, and the PAM service hyprlock authenticates against |
| `home/desktop/hyprland/default.nix` | The session module: what it imports, and why `package`/`portalPackage` are `null` |
| `home/desktop/hyprland/binds.nix` | Every keybind, listed below |
| `home/desktop/hyprland/workspace.nix` | Layout, gaps, borders, rounding, opacity, blur, cursor and wallpaper |
| `home/desktop/hyprland/palette.nix` | `annixion.desktop.hyprland.palette` — the colours waybar, hyprlock and the launcher all read |
| `home/desktop/hyprland/waybar/` | The status bars, their modules and their CSS |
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
AnNIXion's terminal and launcher dropped onto them. Any Hyprland cheat sheet
therefore applies, and the one bind below that upstream does not ship is marked
as such.

`SUPER` is the Windows key.

| Chord | Action |
|---|---|
| `SUPER` + `Q` | Konsole |
| `SUPER` + `R` | Vicinae launcher |
| `SUPER` + `C` | Close the focused window |
| `SUPER` + `V` | Toggle floating for the focused window |
| `SUPER` + `←` `→` `↑` `↓` | Move focus in that direction |
| `SUPER` + `1`…`5` | Switch to that workspace |
| `SUPER` + `SHIFT` + `1`…`5` | Move the focused window to that workspace |
| `SUPER` + left-drag | Move the window under the cursor |
| `SUPER` + right-drag | Resize the window under the cursor |
| `SUPER` + `L` | Lock the session — **not** a Hyprland default, kept because hypridle otherwise only locks on timeout and before sleep |
| `SUPER` + `M` | End the session, back to SDDM |

Nothing else is bound. Fullscreen, a file-manager key, the special "magic"
workspace, `togglesplit`, `pseudo` and the media keys are all available in
Hyprland and deliberately left unbound here — add the ones you want rather than
inheriting someone else's muscle memory.

### Coming from the Plasma session

`home/desktop/plasma/shortcuts.nix` keeps its own mapping, and the Hyprland
session no longer mirrors it. The chords that changed:

| Plasma | Hyprland |
|---|---|
| `Alt` + `F4` — close | `SUPER` + `C` |
| `Meta` + `Return` — terminal | `SUPER` + `Q` |
| `Alt` + `Space`, bare `Meta` — launcher | `SUPER` + `R` |
| `Meta` + `Ctrl` + `N` — window to desktop | `SUPER` + `SHIFT` + `N` |
| `Meta` + `Shift` + arrows — switch window | `SUPER` + arrows |
| `Meta` + `Shift` + `E` — log out | `SUPER` + `M` |
| `Meta` + `F` — fullscreen | unbound |
| `Meta` + `F1`…`F12` — launch-or-focus apps | unbound; the bar's app drawer and the launcher cover it |

### Adding your own

`settings.bind` is a list, and lists from separate modules concatenate, so
`user/home.nix` adds binds without restating the ones above and without
`lib.mkForce`:

```nix
{
  wayland.windowManager.hyprland.settings = {
    bind = [
      "SUPER, F, fullscreen, 0"
      "SUPER, E, exec, dolphin"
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

## The bar

Two waybar configurations, not one: **mainBar** carries everything, **centralBar**
is a workspaces/idle/power-profile-only strip. Which output gets which depends
on `annixion.desktop.hyprland.waybar.primaryOutput`, and until you set it
mainBar is simply drawn on every output (see
[Per-machine settings](#per-machine-settings)).

mainBar, left to right:

| Module | Behaviour |
|---|---|
| Distro drawer | The NixOS logo; opening it slides out Konsole, VSCodium, Obsidian, OnlyOffice, Dolphin and Firefox buttons |
| Storage | Disk and memory |
| System | Temperature and CPU |
| Connections drawer | Wi-Fi, wired and Bluetooth state. The wired pill tracks whichever ethernet NIC NetworkManager reports connected, not a fixed interface. Click the Wi-Fi pill for `nmtui`'s live scan (right-click for `nm-connection-editor`), the wired pill for `nm-connection-editor`, the Bluetooth one for `blueman-manager`; right-click Bluetooth to `rfkill toggle`, and scroll up/down on the Wi-Fi pill for `nmcli radio wifi on`/`off` |
| Address pill | `<count> · <address>` — the address on the default route's interface. Click to cycle through every other address, including VPN interfaces, then a minimized icon-only state; right-click copies the currently shown address to the clipboard; middle-click for `nm-connection-editor`. The tooltip lists every address, plus any proxy in the environment. `extraOutputs` (see [Per-machine settings](#per-machine-settings)) gives other monitors their own independent pill instead of the plain centralBar |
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

Four things cannot have a sensible default in the repository, because they name
hardware. All of them belong in `user/home.nix`, which wins over the module's
`mkDefault` without `lib.mkForce`:

| Setting | Why |
|---|---|
| `wayland.windowManager.hyprland.settings.monitor` | The shipped value is `,preferred,auto,1` — one monitor, best mode. Real layouts need connector names from `hyprctl monitors` |
| `annixion.desktop.hyprland.waybar.primaryOutput` | The output that gets the full bar; every other one falls back to centralBar. Unset, every output gets the full bar |
| `annixion.desktop.hyprland.waybar.extraOutputs` | Non-primary outputs that should each get their own independent address pill (own click-cycle state) instead of the plain centralBar. Waybar doesn't tell a custom module's subprocess which output its bar is on, so this bakes a distinct pill per listed name at build time |
| `annixion.desktop.hyprland.waybar.keyboardName` | Hyprland reports power buttons and hotkey rails as "keyboards" too. Unpinned, the layout widget can land on one that errors and disables itself. Names come from `hyprctl devices -j` |
| `annixion.desktop.compositing` | Off by default: blur, shadows and animations cost a render node a VM guest may not have. Turn it on wherever bare metal can pay for it |

```nix
{
  wayland.windowManager.hyprland.settings.monitor = [
    "eDP-1,1920x1080@60,0x0,1"
    "DP-5,2560x1440@144,1920x0,1"
  ];

  annixion.desktop.hyprland.waybar = {
    primaryOutput = "eDP-1";
    extraOutputs = [ "DP-5" "DP-6" ];
    keyboardName = "at-translated-set-2-keyboard";
  };
}
```

`annixion.desktop.compositing` is a system option, so it goes in
`user/configuration.nix` rather than `user/home.nix`.

---

## Tests

| Test | What it asserts |
|---|---|
| `tests/shell/hyprland-compositing.sh` | Blur, shadow and animations are off by default and that the `annixion.desktop.compositing` switch actually reaches `hyprland.conf` |
| `tests/system/hyprland-session.nix` | Hyprland starts and answers over IPC, with the `cap_sys_nice` wrapper and hyprlock's PAM file in place |
| `tests/shell/greeter-session.sh` | Hyprland's session file lands in SDDM's list, alongside Plasma rather than instead of it |

See [Testing](testing.md) for how to run them.
