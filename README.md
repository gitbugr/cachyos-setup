# cachyos-setup

An Omarchy-style desktop for [CachyOS](https://cachyos.org)'s Hyprland
edition, built from plain packages and config files: a Quickshell bar with
drop-down panels, the [Vicinae](https://github.com/vicinaehq/vicinae)
launcher, Omarchy's themes and key layout, plus hardware fixes for T2 Macs
and low-memory machines. Every step checks first and skips what's done, so
it's safe to run again, after updates, or on a fresh install.

What you get:

- **Bar** (Quickshell): workspaces, clock, tray, and icons that open panels
  for sound (outputs, per-app volume), Wi-Fi, Bluetooth, display
  (brightness, text size, scale), battery and power profile, notifications,
  reminders. Drag items to rearrange them; right-click the tray's `<` to pin
  or hide apps. It is also the notification daemon.
- **Launcher** (Vicinae, Super + Space): apps, files (offered when nothing
  else matches), clipboard history, emoji, calculator, and the desktop's
  actions (theme, Wi-Fi, lock, restart...). Runs Raycast extensions.
- **Themes**: Omarchy 3's 19 themes and wallpapers, applied to the bar,
  launcher, terminals, lock screen, btop, GTK and window borders at once.
  Super + Ctrl + Shift + Space picks one.
- **Omarchy's key layout** on Hyprland (Super + K lists every key).
- **T2 Macs** (auto-detected): Wi-Fi firmware, keyboard at the disk-unlock
  prompt, fans, the iBridge, WPA3 workaround, kernel parameters.

## Quick start

On a fresh CachyOS install with the **Hyprland** desktop:

```
git clone <this repo> ~/cachyos-setup && cd ~/cachyos-setup
cp examples/macbook-pro-2018-welsh.conf setup.conf   # or start empty
$EDITOR setup.conf                                   # your apps, keyboard, extras
./setup.sh --list                                    # what will run
./setup.sh                                           # run it (asks for sudo when needed)
```

Log out and back in at the end.

```
./setup.sh --list              # each step: done / todo / n/a
./setup.sh desktop touchpad    # only these steps
./setup.sh --skip apps         # everything except these
./setup.sh --force desktop     # re-apply even if done
```

## Configuration

`defaults.conf` documents every setting. Put the ones you want to change in
`setup.conf` (next to `setup.sh`, or `~/.config/cachyos-setup/setup.conf`);
it isn't committed. `examples/macbook-pro-2018-welsh.conf` is a complete
real config.

| Setting | Default | What |
|---|---|---|
| `TERMINAL` `BROWSER` `FILE_MANAGER` `EDITOR` | foot, firefox, nautilus, nvim | The apps keys and panels open. Browsers: firefox, helium, chromium, brave, zen, google-chrome, vivaldi |
| `THEME` | catppuccin | First theme (`theme-set list`) |
| `MONITOR_SCALE` | auto | e.g. `2` for a Retina laptop screen |
| `KB_LAYOUT` `KB_VARIANT` `KB_OPTIONS` | us, -, caps:escape | XKB settings; several layouts comma-separated |
| `CONSOLE_KEYMAP` | (installed) | Keymap at the disk-unlock prompt |
| `WELSH_LAYOUT` | no | Adds Cymraeg (Macintosh): Welsh accents on Right Option |
| `CAPTURE_KEY` `QUAKE_KEY` | code:49, code:94 | Screenshot keys (Super + key) and the drop-down terminal |
| `NATURAL_SCROLL` `TAP_TO_CLICK` `CLICKFINGER` | yes, yes, yes | Touchpad |
| `ZSWAP` `IDLE_RECLAIM` | auto | Memory tuning; auto = under 16 GB RAM |
| `PACKAGES_FILE` `MISE_TOOLS` | - | Extra packages (one per line) and mise tools |
| `LOGIN_SHELL` | keep | `bash` for bash + starship, zoxide, eza, fzf |
| `AUTOPERF` `NETBIRD` `DICTATION` `DOCKER_SANDBOXES` `CLAUDE_SANDBOX` | no | Optional extras |
| `DICTIONARY` | no | Dictionary popup on Super + D: 23 Wiktionary editions, English offline (Webster's 1913) |
| `RAYCAST_EXTENSIONS` `RAYCAST_KEYS` `LOOKUP_DEEPLINK` `LOOKUP_KEY` | - | Raycast extensions to build into Vicinae, keys for them, and a "look up the selection" command (Super + D unless the dictionary has it) |

Your own Hyprland tweaks go in `~/.config/hypr/personal/local.lua`, which
setup never touches.

## Steps

| Step | Runs when | What it does |
|---|---|---|
| `wifi`, `wifi-wpa2`, `boot-keyboard`, `t2-cmdline`, `t2-ibridge`, `fans` | T2 Mac | Wi-Fi firmware (from Apple's recovery image, or `T2_FIRMWARE`); WPA3 networks saved as WPA2 (the BCM4364 can't do WPA3); keyboard at the unlock prompt; kernel parameters; ignore the iBridge NIC; fan control that survives suspend |
| `thermals` | MacBookPro15,2 | Power cap 26.5/38 W, quieter fan curve |
| `zswap`, `idle-reclaim` | under 16 GB RAM | zswap + swapfile instead of zram; page out idle memory |
| `video-accel` | Intel graphics | VA-API |
| `desktop` | always | Bar, Vicinae, notifications, SwayOSD, hyprlock/hypridle, themes, Omarchy's look and keys, your apps |
| `keyboard-layout`, `touchpad`, `capture-keys`, `close-tabs` | always | From setup.conf; Super + W closes the browser tab first |
| `apps` | always | `PACKAGES_FILE`, `MISE_TOOLS`, power profiles, Bluetooth |
| `shell`, `netbird`, `dictation`, `sbx`, `sandbox-claude`, `autoperf`, `raycast-extensions`, `dictionary` | when enabled | The optional extras above |

## Keys

Super + K shows them all. The main ones:

| Keys | |
|---|---|
| Super + Space | Launcher (Super + Alt + Space: files) |
| Super + Return / Shift + B / Shift + F | Terminal / browser / file manager |
| Super + Q, F, T, O | Close, full screen, float, pop out |
| Super + 1-0, Tab | Workspaces |
| Super + C / V / X / A | Copy / paste / cut / select all, in any app |
| Super + W | Close the browser tab, else the window |
| Super + Ctrl + V / E / R | Clipboard history / emoji / reminder |
| Super + Ctrl + Shift + Space, Ctrl + Space, Ctrl + W | Theme, next background, pick background |
| Super + Comma (+ Shift, Ctrl, Alt) | Dismiss / dismiss all / silence / act on notifications |
| Super + CAPTURE_KEY (+ Ctrl + Shift, Alt, Shift, Ctrl) | Screenshot / to clipboard / record / colour picker / OCR |
| Super + Shift + Space | Hide the bar |
| Super + Ctrl + L, Super + Escape | Lock, launcher (for restart, shut down...) |

## Layout

```
setup.sh            runs steps/*.sh in order
defaults.conf       every setting, documented; setup.conf overrides it
lib/common.sh       helpers shared by the steps (config, packages, files)
steps/NN-name.sh    one step per file
files/              what the steps install: bar/ (Quickshell), hypr/,
                    vicinae/, themed/ (theme templates), bin/ (theme-set,
                    capture, ...)
examples/           configs and a package list to start from
tests/              python3 -m unittest discover tests; check-packages.sh
tools/              thermal-report.sh, throttle-why.sh
```

## Adding a step

Create `steps/NN-name.sh` (NN sets the order):

```bash
# What this fixes and why: the comment is the documentation.
DESC="One-line description shown in --list and while running"

source "$ROOT/lib/common.sh"

applies() { is_on "$MY_SETTING"; }  # optional: n/a otherwise
check()   { [[ -f /etc/x.conf ]]; }  # done?
apply()   { install_if_changed 644 "$FILES/x.conf" /etc/x.conf; }
```

Each hook runs in its own bash with `set -eo pipefail`; after `apply`,
`check` runs again to confirm. Add new settings to `defaults.conf`.

## Credits

- [Omarchy](https://github.com/basecamp/omarchy) (MIT): the key layout,
  window look, themes and wallpapers (fetched at install), theme templates,
  SwayOSD/hyprlock/kitty settings; the bar, panels and picker are modelled
  on Omarchy 4's.
- [t2linux](https://t2linux.org) / arch-mact2 (MIT): the T2 Wi-Fi firmware
  renaming (`files/t2-firmware-rename.py`) and much T2 know-how.
- [Vicinae](https://github.com/vicinaehq/vicinae),
  [Quickshell](https://quickshell.org), [CachyOS](https://cachyos.org).

## Licence

MIT, see [LICENSE](LICENSE).
