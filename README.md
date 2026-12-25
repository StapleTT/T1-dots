# T1 dotfiles

Hyprland (Lua config) with [end-4's illogical-impulse](https://github.com/end-4/dots-hyprland) Quickshell desktop, trimmed and modified, with Material You colours generated from the wallpaper. Arch Linux, one monitor (ASUS XG27ACDMS, 2560x1440), AMD iGPU + RTX 5070 Ti that a Windows 11 VM can take over.

This repo holds the setup; `install.sh` puts it on a fresh machine (see [Install](#install)). The earlier self-written single-file shell (`shell.qml`) is in the git history, up to commit `eafa889`.

## Repo layout

```
install.sh                 the installer; asks for minimal / desktop / full, --vm adds the T1-only VM passthrough
packages/repo.txt          official-repo packages (every install)
packages/aur.txt           AUR packages (every install)
packages/python.txt        Python packages for the shell's colour scripts (from end-4's dots-hyprland)
packages/desktop.txt       desktop and full: gdm
packages/full.txt          full only: mpv, 1password, localsend, net-merge, zed, fuck
packages/vm.txt            T1 only (--vm): libvirt, qemu-full, virt-manager
home/                      mirrors ~; every file is symlinked into place, so edits land in the repo
seed/                      also mirrors ~, but copied once if missing: files that apps replace on every save
system/                    T1-only files under /etc, /usr/local/bin, plus zen.desktop (copied, not linked)
```

Editing a linked file with `sed -i` replaces the symlink with a plain copy, so the change never reaches the repo; use `sed -i --follow-symlinks`. `mimeapps.list` can be replaced the same way by apps. Changes to the `seed/` files (shell settings, `kdeglobals`) have to be copied back by hand; in `config.json`, write the home directory as `@HOME@`.

## Structure

```
~/
├── Pictures/Wallpapers/                bridge.jpg (in use), glass.jpg, both Golden Gate wallpapers
├── .config/
│   ├── hypr/
│   │   ├── hyprland.lua                compositor config
│   │   ├── hypridle.conf               idle lock / screen off
│   │   ├── hyprlock.conf               fallback lock screen
│   │   ├── hyprland/scripts/           helpers from dots-hyprland (geoclue agent, emoji list, app launcher)
│   │   ├── scripts/screenshot.sh       screenshots (grim/slurp)
│   │   └── igpu-card, nvidia-card      symlinks into /dev/dri/by-path (machine-specific, not in the repo)
│   ├── quickshell/ii/                  the desktop shell (GPL-3.0, see its LICENSE)
│   ├── illogical-impulse/config.json   shell settings (from seed/)
│   ├── matugen/                        colour templates: shell, Hyprland, hyprlock, GTK 3/4, fuzzel
│   ├── kde-material-you-colors/        Qt / KDE colours from the same palette
│   ├── kdeglobals, darklyrc            Qt fonts, icons and Darkly style (kdeglobals from seed/)
│   ├── kitty/                          kitty.conf, search.py + scroll_mark.py (ctrl+f search kitten)
│   ├── mpv/mpv.conf                    video player with HDR passthrough
│   ├── starship.toml, fish/, zshrc.d/  prompt and shells
│   ├── xdg-desktop-portal/             hyprland portal, GTK file chooser
│   ├── fontconfig/fonts.conf           greyscale antialiasing
│   ├── autostart/                      1Password, LocalSend, net-merge (mirrored in hyprland.lua)
│   └── mimeapps.list                   default apps
├── .local/share/icons/MacOS-Tahoe-Cursor/   cursor theme
└── .zshrc, .zprofile                   interactive Zsh setup and tty1 Hyprland startup
```

Generated on every wallpaper change, so not in the repo: `~/.config/gtk-3.0/gtk.css`, `~/.config/gtk-4.0/gtk.css`, `~/.config/hypr/hyprland/colors.lua`, `~/.config/hypr/hyprlock/colors.conf`, and everything under `~/.local/state/quickshell/user/generated/` (including kitty's theme).

## Quickshell

`~/.config/quickshell/ii`, started by `qs -c ii` from `hyprland.lua`. It is a modified copy of the `ii` shell from [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland), licensed GPL-3.0. Settings live in `~/.config/illogical-impulse/config.json`.

Differences from upstream:

- **Panels cut** in `panelFamilies/IllogicalImpulseFamily.qml`: dock, on-screen keyboard, overlay, region selector, screen translator. The bar's screen-snip button and quick toggle run `~/.config/hypr/scripts/screenshot.sh region` instead.
- **AI sidebar** can chat through logged-in subscription CLIs (`services/ai/CliApiStrategy.qml`): Claude through `claude -p` with no tools or user settings, ChatGPT through `codex exec` in a read-only sandbox.
- **Launcher / overview** (`modules/ii/overview/Overview.qml`) has an opening and closing animation.
- **Keep awake** (`services/Idle.qml`) maps a 1x1 surface, because Hyprland ignores an inhibitor on a 0x0 one, and restores its state after a shell restart.
- Changes to the bar, wallpaper selector, background and resource usage; compare with upstream using `diff -r`.

**Colours**: picking a wallpaper (SUPER+SHIFT+T) runs `scripts/colors/switchwall.sh`, which generates a palette with matugen and a Python environment in `~/.local/state/quickshell/.venv`, then applies it to the shell, Hyprland borders, GTK, Qt and kitty. To regenerate for the current wallpaper: `~/.config/quickshell/ii/scripts/colors/switchwall.sh --noswitch`.

## Hyprland

- **GPU section** (top of `hyprland.lua`): sets `AQ_DRM_DEVICES` to the 5070 Ti when it's bound to nvidia, otherwise the iGPU (the win11 VM has the card). Works with the libvirt hook. Only read at login.
- **Monitors**: ASUS XG27ACDMS at 2560x1440@279.96, 10-bit HDR on the iGPU only; on the 5070 Ti it runs 8-bit sRGB, because 10-bit buffers fail to allocate on resume and the screen freezes. A Hisense TV runs at 1080p60, the most its HDMI input advertises above 30 Hz. Others use the catch-all rule.
- **Input**: flat mouse accel, sensitivity -0.25, key repeat 250 ms / 35 per s, numlock on; touchpad with natural scroll and clickfinger.
- **Gestures**: 3 fingers drag a window or pinch to fullscreen; 4 fingers sideways switch workspace, up/down toggle the overview.
- **Look**: end-4's gaps, rounding, blur, shadows and animation curves; border colours come from matugen.
- **Lock**: SUPER+L or 5 min idle uses the shell's lock screen; `hyprlock` is the fallback if the shell is down.
- **Crash recovery**: after a crash, `start-hyprland` restarts Hyprland with `--safe-mode`, which skips autostart. Log out and back in.

| Keys | Action |
|---|---|
| SUPER+Space | Search / launcher |
| SUPER+Tab | Workspace overview |
| SUPER+SHIFT+V | Clipboard history |
| SUPER+Period | Emoji picker |
| SUPER+A / SUPER+N | Left sidebar (AI, translator) / right sidebar (quick settings, notifications) |
| SUPER+Slash | Cheatsheet of all binds |
| SUPER+SHIFT+T | Wallpaper picker |
| SUPER+SHIFT+S | Screenshot a region (SHIFT+Print screen, ALT+Print window; add CTRL to also save) |
| SUPER+T, SUPER+Return / W / E / C | kitty / Zen / Nautilus / Zed |
| SUPER+Q / V / F | Close / float / fullscreen |
| SUPER+L, CTRL+ALT+Delete | Lock, session menu |
| CTRL+SUPER+R | Restart the shell |

## AirDrop (omdrop)

AirDrop with iPhones, iPads and Macs, from the [omdrop plugin](https://github.com/netmojo-systems/omdrop-plugin) (built for Omarchy; only its CLI and receiver are used here, not its Omarchy panel).

- **Radio**: `omdrop-owl` (AUR) runs AWDL in userspace through OWL on this Wi-Fi card. omdrop-core (the Rust version) doesn't support owl yet, so the plugin's bash/Python programs run.
- **CLI**: `~/omdrop-plugin` (git clone), linked as `~/.local/bin/omdrop`. `omdrop doctor` checks everything. Receiver needs `python-libarchive-c` and `keyutils`. Identity keys in `~/.omdrop/keys`, settings in `~/.config/airdrop/config.toml`, user unit `airdrop-receiver.service` (started for each receive window by `omdrop on`, never enabled).
- **Use**: from the CLI (the current shell has no AirDrop button): `omdrop on`, `omdrop status`, `omdrop name`, `omdrop senders add EMAIL`, `omdrop sound on|off`.
- **Updating**: `git -C ~/omdrop-plugin pull`, then `omdrop doctor`. Turn AirDrop off and on again afterwards so the receiver restarts on the new version.

## System (outside the home directory)

| Path | Notes |
|---|---|
| `/etc/libvirt/hooks/qemu` | Only for the `win11` VM, whose GPU hostdevs must be `managed='no'`. Before it starts: stops GDM, kills anything still holding the 5070 Ti, binds the card to vfio-pci, unmounts the ROCKET NVMe (`/mnt/rocket`, passed to the VM as a raw disk). Once started: GDM back on (iGPU only), a `systemd-inhibit` unit blocks sleep, the Quest is handed over. After it ends: uninhibit, remount ROCKET, start `win11-gpu-return` |
| `/etc/udev/rules.d/70-quest-vm.rules` | Quest 3S on any USB port: runs `win11-quest-attach` on every (re)connect to hand it to the win11 VM |
| `/usr/local/bin/` | `win11-gpu-return` (gives the 5070 Ti back to nvidia after the VM, once nobody is logged in; a running desktop would lock up the machine), `win11-quest-attach`, `zen` -> `/opt/zen/zen` |
| `/etc/modprobe.d/amd-sev.conf`, `kvm-amd.conf` | KVM options for the VM |
| `/etc/pacman.conf` | Extra `[net-merge]` repository (for `net-merge`), signing key pinned by fingerprint |
| GDM | Desktop and full installs (also forced by `--vm`, because the libvirt hook stops and restarts it): display manager. Pulls in gnome-shell/mutter as its greeter |

## Installed / used

`packages/*.txt` are the source of truth for what gets installed. Not from a package:

| Thing | Source |
|---|---|
| Zen browser | Full installs: release tarball in `/opt/zen`, with `zen.desktop` from `system/` |
| Google Sans Flex | git clone of `end-4/google-sans-flex` in `~/.local/share/fonts/` |
| omdrop plugin | git clone in `~/omdrop-plugin` |
| MacOS Tahoe Cursor v1.4 | https://store.kde.org/p/2300466, unmodified copy in `home/.local/share/icons/`. License CC BY-NC-ND |
| `quickshell/ii`, `matugen/`, `hypr/hyprland/scripts/` | [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland), GPL-3.0, modified |

## Install

Assumes a base Arch install, a user in `wheel` with sudo, and network access. Run as that user, not root:

```bash
git clone https://github.com/StapleTT/T1-dots.git ~/T1-dots
~/T1-dots/install.sh             # asks for the install type
~/T1-dots/install.sh --full --vm # T1
```

Install types (each includes the one before it; pass `--minimal`, `--desktop` or `--full` to skip the question):

- **minimal**: Hyprland, Quickshell and what the desktop needs (terminal, file manager, audio, network, Bluetooth, AirDrop, fonts and themes). No display manager: log in on tty1 and Zsh starts Hyprland.
- **desktop**: minimal + GDM.
- **full**: desktop + apps: Zen, 1Password, LocalSend, net-merge, mpv, Zed, thefuck.
- **`--vm`** (T1 only, with any type): Win11 VM passthrough; raises minimal to desktop, since the libvirt hook restarts GDM.

Keep the clone where it is: everything in `~` links into it. Safe to re-run; files it would replace are moved to `*.bak`.

What it does, in order:

1. `base-devel`, then `yay` (from `yay-bin`) if missing.
2. Full only: adds the `[net-merge]` repository to `/etc/pacman.conf`, importing its key and signing it by fingerprint `0168C7AB77721656904811AE904F61E7F4F1C2A1` (aborts if the downloaded key doesn't match).
3. `yay -Syu --needed` over `packages/repo.txt` and `packages/aur.txt`, plus `desktop.txt` (desktop, full), `full.txt` (full) and `vm.txt` (`--vm`).
4. Full only: Zen release tarball into `/opt/zen` if missing, `/usr/local/bin/zen` link, `zen.desktop`.
5. Google Sans Flex font, and the shell's Python environment (`packages/python.txt`, with `uv`) in `~/.local/state/quickshell/.venv`.
6. Symlinks every file under `home/` into `~`, copies the ones under `seed/` that are missing, then `fc-cache -f`.
7. If `~/.config/hypr/igpu-card` is missing, points it at the first `/dev/dri/by-path/*-card`. Check it on multi-GPU machines, and create `nvidia-card` there if the GPU section applies; drop the GPU section on machines that don't need it.
8. Enables NetworkManager and bluetooth, `chsh` to Zsh, adds you to `i2c`, loads `i2c-dev` at boot, sets gsettings (`adw-gtk3-dark`, `prefer-dark`, `Gabarito 11`, `MacOS-Tahoe-Cursor`) through `dbus-run-session` so it works from a TTY.
9. Clones `~/omdrop-plugin`, runs `omdrop setup` and `omdrop dir ~`.
10. Desktop and full: enables `gdm`.
11. `--vm` only: installs everything under `system/` (except `zen.desktop`) with its file modes, reloads udev, enables `libvirtd`.

Then reboot: log in on tty1 (minimal; Zsh starts Hyprland) or from GDM. Press SUPER+SHIFT+T and pick a wallpaper once to generate the colours; until then the shell uses its defaults and GTK, Qt and kitty are unthemed.

Still by hand:

- **Sunshine**: Hyprland starts the Sunshine user service on T1. Install Sunshine separately if you use game streaming.

- **AirDrop**: `omdrop name T1` on T1 (otherwise the hostname is used), `omdrop doctor` should say "Ready to receive". Copy `~/.omdrop/keys` from the old machine first if Contacts Only senders should keep recognising this computer (never commit them).
- **ddcutil**: log in again for the `i2c` group, then check `ddcutil detect` sees the monitor.
- **win11 VM** (T1): `virsh define` an exported domain (`virsh dumpxml win11` on the old machine).
- **Wallpapers** beyond the four included images, and SGDBoop.

## Notes

- **Keep hyprlock working**: it's the way in if the shell's lock screen breaks.
- **AI sidebar CLIs** (`claude`, `codex`) aren't installed by `install.sh`; install and log in to them separately.
