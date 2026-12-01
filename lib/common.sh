# Helpers shared by setup.sh and every step. Sourced, not executed.
# Steps also get $ROOT (repo root) and $FILES (repo files/ directory).

# --- Config ------------------------------------------------------------------
# defaults.conf, then setup.conf (next to setup.sh, or in
# ~/.config/cachyos-setup/, or $SETUP_CONFIG). Paths in it are relative to
# the repo.
source "$ROOT/defaults.conf"
for _c in "${SETUP_CONFIG:-}" "$ROOT/setup.conf" "${XDG_CONFIG_HOME:-$HOME/.config}/cachyos-setup/setup.conf"; do
  [[ -n $_c && -f $_c ]] && { source "$_c"; SETUP_CONFIG_FILE=$_c; break; }
done
unset _c
# yes/no switches: is_on "$NETBIRD".
is_on() { [[ ${1,,} =~ ^(yes|y|true|on|1)$ ]]; }
# auto/yes/no switches: auto_on "$ZSWAP" low_ram (auto runs the test).
auto_on() { # <value> <test...>
  local v=${1,,}; shift
  [[ $v == auto ]] && { "$@"; return; }
  is_on "$v"
}
low_ram() { (( $(awk '/^MemTotal:/ {print $2}' /proc/meminfo) < 15 * 1024 * 1024 )); }
# A path from the config, relative to the repo unless absolute.
config_path() { [[ -z $1 || $1 == /* ]] && echo "$1" || echo "$ROOT/$1"; }

# The apps the config names, resolved to commands, packages and desktop
# files. Unknown names are used as they are (command = package = name).
app_presets() {
  case $BROWSER in
    helium)        BROWSER_CMD=helium-browser;        BROWSER_PKG=helium-browser-bin; BROWSER_DESKTOP=helium.desktop;          BROWSER_PRIVATE=--incognito ;;
    firefox)       BROWSER_CMD=firefox;               BROWSER_PKG=firefox;            BROWSER_DESKTOP=firefox.desktop;         BROWSER_PRIVATE=--private-window ;;
    chromium)      BROWSER_CMD=chromium;              BROWSER_PKG=chromium;           BROWSER_DESKTOP=chromium.desktop;        BROWSER_PRIVATE=--incognito ;;
    brave)         BROWSER_CMD=brave;                 BROWSER_PKG=brave-bin;          BROWSER_DESKTOP=brave-browser.desktop;   BROWSER_PRIVATE=--incognito ;;
    zen)           BROWSER_CMD=zen-browser;           BROWSER_PKG=zen-browser-bin;    BROWSER_DESKTOP=zen.desktop;             BROWSER_PRIVATE=--private-window ;;
    google-chrome) BROWSER_CMD=google-chrome-stable;  BROWSER_PKG=google-chrome;      BROWSER_DESKTOP=google-chrome.desktop;   BROWSER_PRIVATE=--incognito ;;
    vivaldi)       BROWSER_CMD=vivaldi;               BROWSER_PKG=vivaldi;            BROWSER_DESKTOP=vivaldi-stable.desktop;  BROWSER_PRIVATE=--incognito ;;
    *)             BROWSER_CMD=$BROWSER;              BROWSER_PKG=$BROWSER;           BROWSER_DESKTOP=$BROWSER.desktop;        BROWSER_PRIVATE="" ;;
  esac
  # TERM_CLASS: the option that sets the window's app-id/class (TUIs float by it).
  case $TERMINAL in
    foot)      TERM_PKG=foot;      TERM_CLASS="--app-id=" ;;
    kitty)     TERM_PKG=kitty;     TERM_CLASS="--class=" ;;
    alacritty) TERM_PKG=alacritty; TERM_CLASS="--class=" ;;
    ghostty)   TERM_PKG=ghostty;   TERM_CLASS="--class=" ;;
    *)         TERM_PKG=$TERMINAL; TERM_CLASS="--class=" ;;
  esac
  case $FILE_MANAGER in
    nautilus) FM_CMD="nautilus --new-window"; FM_PKG=nautilus; FM_DESKTOP=org.gnome.Nautilus.desktop ;;
    thunar)   FM_CMD=thunar;                  FM_PKG=thunar;   FM_DESKTOP=thunar.desktop ;;
    dolphin)  FM_CMD=dolphin;                 FM_PKG=dolphin;  FM_DESKTOP=org.kde.dolphin.desktop ;;
    nemo)     FM_CMD=nemo;                    FM_PKG=nemo;     FM_DESKTOP=nemo.desktop ;;
    *)        FM_CMD=$FILE_MANAGER;           FM_PKG=$FILE_MANAGER; FM_DESKTOP=$FILE_MANAGER.desktop ;;
  esac
  case $EDITOR in
    nvim) EDITOR_PKG=neovim ;;
    *)    EDITOR_PKG=$EDITOR ;;
  esac
}

say()      { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
ok()       { printf '    \033[32m%s\033[0m\n' "$*"; }
warn()     { printf '    \033[33m%s\033[0m\n' "$*"; }
err()      { printf '    \033[31m%s\033[0m\n' "$*" >&2; }
skip_msg() { printf '    \033[2m%s\033[0m\n' "$*"; }
die()      { err "$*"; exit 1; }

# True on Intel Macs with the Apple T2 chip (PCI IDs 106b:1801/1802).
is_t2_mac() { lspci -nn 2>/dev/null | grep -qE '106b:180[12]'; }
# SETUP_ASSUME_APPLE=1 runs the Apple-keyboard steps elsewhere (VM tests).
is_apple()  { [[ -n ${SETUP_ASSUME_APPLE:-} || $(cat /sys/class/dmi/id/sys_vendor 2>/dev/null) == Apple* ]]; }

# Install a repo file to a system path only if it differs. Returns 0 if it
# changed something, 1 if it was already identical.
install_if_changed() { # <mode> <src> <dst>
  cmp -s "$2" "$3" && return 1
  sudo install -Dm"$1" "$2" "$3"
}

# Append a block to a user config file unless a marker line is already there.
append_once() { # <file> <marker-regex> <block>
  local file=$1 marker=$2 block=$3
  grep -qE -e "$marker" "$file" 2>/dev/null && return 1
  mkdir -p "$(dirname "$file")"
  [[ -f $file ]] && cp "$file" "$file.bak.$(date +%s)"
  printf '\n%s\n' "$block" >> "$file"
}

hypr_running() { command -v hyprctl >/dev/null && hyprctl version >/dev/null 2>&1; }

# Reload Hyprland and fail if the config has errors. No-op outside Hyprland.
hypr_reload() {
  hypr_running || return 0
  hyprctl reload >/dev/null
  sleep 1
  local errs; errs=$(hyprctl configerrors)
  if [[ -n ${errs//[[:space:]]/} && $errs != *"no errors"* ]]; then
    err "Hyprland config errors:"; echo "$errs"; return 1
  fi
  ok "Hyprland reloaded, no config errors"
}

# Run a command outside any mise wrapper this process was started under.
fresh_env() { env -u __MISE_ACTIVE_WRAPPERS -u __MISE_SHIM "$@"; }

# --- Packages (CachyOS: pacman for repo packages, paru for the AUR) ----------

have_pkgs() { pacman -Qq "$@" &>/dev/null; }

# Install repo packages that are missing. Fails on a name no repo has.
pkg_add() { # <pkg>...
  local missing=() p
  for p in "$@"; do pacman -Qq "$p" &>/dev/null || missing+=("$p"); done
  ((${#missing[@]})) || return 0
  sudo pacman -S --needed --noconfirm "${missing[@]}"
}

# Install packages from the repos or, failing that, the AUR (via paru).
aur_add() { # <pkg>...
  local missing=() p
  for p in "$@"; do pacman -Qq "$p" &>/dev/null || missing+=("$p"); done
  ((${#missing[@]})) || return 0
  command -v paru >/dev/null || pkg_add paru
  paru -S --needed --noconfirm --skipreview "${missing[@]}"
}

# Rebuild every initramfs and boot entry: limine-mkinitcpio on CachyOS with
# Limine, plain mkinitcpio otherwise.
rebuild_boot() {
  if command -v limine-mkinitcpio >/dev/null; then sudo limine-mkinitcpio
  else sudo mkinitcpio -P; fi
}

# --- Hyprland user config ----------------------------------------------------
# CachyOS's Hyprland edition copies its Lua config into ~/.config/hypr from
# /etc/skel: hyprland.lua requires config/*.lua. Those copies belong to the
# user, not to a package, so the desktop step replaces some of them (keeping
# the original as <file>.orig). Each other step adds its own file,
# ~/.config/hypr/personal/<step>.lua, loaded by personal/init.lua.

HYPR="$HOME/.config/hypr"
PERSONAL="$HYPR/personal"

# Install files/hypr/personal/<name>.lua and reload Hyprland.
personal_install() { # <name>
  local src="$FILES/hypr/personal/$1.lua" dst="$PERSONAL/$1.lua"
  cmp -s "$src" "$dst" && return 0
  install -Dm644 "$src" "$dst"
  hypr_reload
}
personal_installed() { cmp -s "$FILES/hypr/personal/$1.lua" "$PERSONAL/$1.lua"; }

# Replace a user file with a repo copy, keeping the first original as
# <file>.orig. No-op if already identical.
replace_keep_orig() { # <mode> <src> <dst>
  cmp -s "$2" "$3" && return 0
  mkdir -p "$(dirname "$3")"
  [[ -f $3 && ! -f $3.orig ]] && cp "$3" "$3.orig"
  install -m"$1" "$2" "$3"
}

# The same for system files.
sudo_replace_keep_orig() { # <mode> <src> <dst>
  cmp -s "$2" "$3" && return 0
  sudo mkdir -p "$(dirname "$3")"
  if [[ -f $3 ]] && ! sudo test -f "$3.orig"; then sudo cp "$3" "$3.orig"; fi
  sudo install -m"$1" "$2" "$3"
}
