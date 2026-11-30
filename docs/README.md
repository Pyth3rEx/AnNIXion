# AnNIXion Documentation

Start at [Installation](installation.md) to deploy, then [Usage](usage.md) for
day-to-day operation.

---

## Getting started

| Document | What it covers |
|---|---|
| [Installation](installation.md) | Fresh install from ISO, install on existing NixOS, Hyper-V Enhanced Session, repository layout |
| [Usage](usage.md) | The `annixion-*` commands, browser profiles, Burp interception, VPN enforcement, override examples |
| [Hyprland desktop](hyprland.md) | The Hyprland session: keybinds, the waybar modules, the Vicinae launcher, lock and idle, and the per-machine settings |
| [AdaptixC2](adaptixc2.md) | Building and running the dockerised teamserver + extenders and the native client on AnNIXion |
| [SysReptor](sysreptor.md) | Standing up the local reporting platform, its secrets and backups, and the `reptor` API client |
| [Terminal session recording](tlog.md) | `tlog-engagement`, the opt-in recorder, `--log-input` and what it risks, pushing a session into SysReptor |
| [FAQ](faq.md) | Install, boot, browser, proxy and CI troubleshooting |

## Making it yours

| Document | What it covers |
|---|---|
| [Architecture](architecture.md) | How the tree is laid out, what the catalog is, and how to add a tool |
| [Customization](customization.md) | The `user/` override system, adding tools, versioning |
| [Tool index](tool-index.md) | Every tool on the system in one line each, with a link to its official manual |
| [Visual identity](visual-identity.md) | Palette, typography, the mark system and its semantic colours, motif vocabulary |
| [Visual identity — design board](visual-identity.pdf) | The same system as a 19-page print board for a design audience: mission, lockup, palette, specimen, the full mark set and the eight laws |
| [Shell reference](zsh.md) | Prompt, keybindings, aliases, oh-my-zsh plugins |
| [CLI tools](tools.md) | bat, ripgrep, fd, fzf, jq and the rest of the enhanced toolset |

## Under the hood

| Document | What it covers |
|---|---|
| [Hardening](hardening.md) | What is disabled, what is deliberately left alone, how to restore any of it |
| [Developer guide](dev.md) | Local CI levels, hardware configuration, pre-push checklist |
| [Testing](testing.md) | The test suite, which kind of test a change needs, and the rule that every feature ships with its tests |
| [Roadmap](roadmap.md) | Phase-by-phase progress and planned features |

---

Also in the repository root: [CONTRIBUTING.md](../CONTRIBUTING.md) for the branch
model and PR conventions, [SECURITY.md](../SECURITY.md) for security posture and
reporting, and [user/README.md](../user/README.md) for the override system in
full.
