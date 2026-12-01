# The desktop: Omarchy's look and keys on CachyOS's Hyprland, built the way
# Omarchy 3 was, from plain packages and Omarchy's own config files (MIT):
#   - the bar (files/bar, Quickshell): Omarchy 4.5's bar and its built-in
#     plugins rebuilt: drag items to reorder them; panels for display, sound,
#     Bluetooth, Wi-Fi, battery, tray (pin/hide), notifications, reminders;
#     it is also the notification daemon
#   - Vicinae (files/vicinae), the launcher on Super + Space: apps, the
#     desktop's actions as script commands, files (also offered when nothing
#     matches), clipboard history, emoji, calculator; styled like the bar
#     (square, 1 px edge, compact, the desktop theme's colours)
#   - SwayOSD volume/brightness pop-ups, hyprlock + hypridle, swaybg wallpaper
#   - Hyprland (files/hypr): Omarchy 4.5's look, animations, window rules and
#     key layout; the other steps add personal/*.lua
#   - themes: Omarchy 3's 19 themes and their wallpapers, fetched from its
#     v3.8.4 release into ~/.local/share/desktop-themes; theme-set renders
#     Omarchy's per-app colour templates (files/themed) from a theme's
#     colors.toml for Vicinae, SwayOSD, hyprlock, kitty, foot, btop and the
#     window border (the bar reads colors.toml itself). Catppuccin first (Totoro background).
#     Super + Ctrl + Shift + Space picks a theme, Super + Ctrl + Space the
#     next background.
#   - your apps (TERMINAL, BROWSER, FILE_MANAGER, EDITOR in setup.conf):
#     written to ~/.config/hypr/conf/apps.lua, ~/.local/bin/tui (floating
#     terminal apps) and the session env; Adwaita cursor; JetBrains Mono as
#     the monospace font
# Files that were in the way are kept as <name>.orig. Noctalia (CachyOS's
# Hyprland edition shell) and mako are removed: the bar replaces them, and
# the notification daemons can't share the bus name. Noctalia's greeter
# still runs the login screen.
DESC="The desktop: bar and panels, Vicinae launcher, notifications, themes, Omarchy-style keys"

source "$ROOT/lib/common.sh"
app_presets

pkgs=(quickshell vicinae-bin wtype wl-clipboard swayosd hyprlock hypridle swaybg hyprsunset hyprpolkitagent
  impala bluetui wiremix btop power-profiles-daemon
  xdg-desktop-portal-hyprland uwsm xorg-xhost libnotify playerctl brightnessctl jq git
  "$TERM_PKG" "$FM_PKG" "$BROWSER_PKG" "$EDITOR_PKG" fuzzel gnome-calculator xdg-utils
  adwaita-cursors yaru-icon-theme papirus-icon-theme
  ttf-jetbrains-mono-nerd noto-fonts noto-fonts-cjk noto-fonts-emoji)

# repo file -> destination (mode 644 unless under bin/)
declare -A placed=(
  [hypr/hyprland.lua]="$HYPR/hyprland.lua"
  [hypr/env.lua]="$HYPR/conf/env.lua"
  [hypr/looknfeel.lua]="$HYPR/conf/looknfeel.lua"
  [hypr/windows.lua]="$HYPR/conf/windows.lua"
  [hypr/binds.lua]="$HYPR/conf/binds.lua"
  [hypr/autostart.lua]="$HYPR/conf/autostart.lua"
  [hypr/hyprlock.conf]="$HYPR/hyprlock.conf"
  [hypr/hypridle.conf]="$HYPR/hypridle.conf"
  [hypr/personal-init.lua]="$PERSONAL/init.lua"
  [picker/shell.qml]="$HOME/.config/quickshell/picker/shell.qml"
  [swayosd/config.toml]="$HOME/.config/swayosd/config.toml"
  [swayosd/style.css]="$HOME/.config/swayosd/style.css"
  [kitty.conf]="$HOME/.config/kitty/kitty.conf"
  [foot.ini]="$HOME/.config/foot/foot.ini"
  [fuzzel.ini]="$HOME/.config/fuzzel/fuzzel.ini"
  [environment.d-local-bin.conf]="$HOME/.config/environment.d/10-local-bin.conf"
  [fontconfig-monospace.conf]="$HOME/.config/fontconfig/conf.d/60-monospace.conf"
  [bin/keybinds]="$HOME/.local/bin/keybinds"
  [vicinae/cachyos-setup.json]="$HOME/.config/vicinae/cachyos-setup.json"
  [bin/theme-set]="$HOME/.local/bin/theme-set"
  [bin/theme-bg-next]="$HOME/.local/bin/theme-bg-next"
  [bin/theme-bg-set]="$HOME/.local/bin/theme-bg-set"
  [bin/image-picker]="$HOME/.local/bin/image-picker"
)

THEMES="$HOME/.local/share/desktop-themes"
TEMPLATES="$HOME/.local/share/theme-templates"
CURRENT="$HOME/.config/theme/current"
OMARCHY_TAG=v3.8.4
first_theme=$THEME

# Files written from setup.conf: destination -> generator.
declare -A generated=(
  ["$HYPR/conf/apps.lua"]=gen_apps
  ["$HOME/.local/bin/tui"]=gen_tui
  ["$HOME/.config/uwsm/env"]=gen_env
  ["$PERSONAL/monitors.lua"]=gen_monitors
)
gen_apps() {
  cat <<EOF
-- Written by cachyos-setup (steps/38-desktop.sh) from setup.conf: change
-- that and run ./setup.sh desktop. Globals: binds.lua and personal/*.lua use them.
TERMINAL        = "$TERMINAL"
TERMINAL_CLASS  = "$TERM_CLASS"
BROWSER         = "$BROWSER_CMD"
BROWSER_PRIVATE = "$BROWSER_CMD${BROWSER_PRIVATE:+ $BROWSER_PRIVATE}"
FILE_MANAGER    = "$FM_CMD"
EDITOR          = "$TERMINAL -e $EDITOR"
CALCULATOR      = "gnome-calculator"
QUAKE_KEY       = "$QUAKE_KEY"
EOF
}
gen_tui() {
  printf '#!/bin/bash\n# tui <command...>: runs it in a floating terminal (class TUI.float). From setup.conf.\nexec %s %sTUI.float -e "$@"\n' "$TERMINAL" "$TERM_CLASS"
}
gen_env() {
  local gdk=""
  [[ $MONITOR_SCALE =~ ^[2-9]$ ]] && gdk="# XWayland apps draw at 1x; GTK honours whole numbers (MONITOR_SCALE).
export GDK_SCALE=$MONITOR_SCALE"
  sed -e "s|@BROWSER@|$BROWSER_CMD|; s|@TERMINAL@|$TERMINAL|; s|@EDITOR@|$EDITOR|" "$FILES/uwsm-env.in" |
    awk -v g="$gdk" '/^@GDK_SCALE@$/ {if (g != "") print g; next} {print}'
}
gen_monitors() {
  echo "-- Written by cachyos-setup (steps/38-desktop.sh) from setup.conf (MONITOR_SCALE)."
  echo "-- The Display panel's choice (personal/display.lua) loads after this and wins."
  echo 'hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })'
  if [[ $MONITOR_SCALE != auto ]]; then
    echo "-- The built-in screen."
    local o
    for o in eDP-1 eDP-2; do
      echo "hl.monitor({ output = \"$o\", mode = \"preferred\", position = \"auto\", scale = $MONITOR_SCALE })"
    done
  fi
}

applies() { [[ -f $HYPR/hyprland.lua ]] || have_pkgs hyprland; }

BAR="$HOME/.config/quickshell/bar"
VSCRIPTS="$HOME/.local/share/vicinae/scripts"
files_ok() {
  local src t
  for src in "${!placed[@]}"; do cmp -s "$FILES/$src" "${placed[$src]}" || return 1; done
  for t in "$FILES"/bar/*; do cmp -s "$t" "$BAR/${t##*/}" || return 1; done
  for t in "$FILES"/vicinae/scripts/*; do cmp -s "$t" "$VSCRIPTS/${t##*/}" || return 1; done
  grep -q 'cachyos-setup.json' "$HOME/.config/vicinae/settings.json" 2>/dev/null || return 1
  local dst
  for dst in "${!generated[@]}"; do cmp -s <("${generated[$dst]}") "$dst" || return 1; done
  for t in "$FILES"/themed/*.tpl; do cmp -s "$t" "$TEMPLATES/${t##*/}" || return 1; done
}
in_hyprland() { command -v hyprctl >/dev/null && hyprctl version >/dev/null 2>&1; }

check() {
  have_pkgs "${pkgs[@]}" || return 1
  ! have_pkgs noctalia || return 1
  files_ok || return 1
  [[ -f $THEMES/$first_theme/colors.toml && -s $CURRENT/theme.name ]] || return 1
  ! have_pkgs mako || return 1
  systemctl --user is-enabled --quiet vicinae.service || return 1
  [[ $(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null) == "'Adwaita'" ]] || return 1
  ! in_hyprland || { pgrep -f '(^|/)qs -c bar' >/dev/null && ! pgrep -x mako >/dev/null && ! pgrep -x waybar >/dev/null; }
}

# Omarchy 3's themes: colours, wallpapers, previews (MIT). Data only.
fetch_themes() {
  local src="$HOME/.cache/cachyos-setup/omarchy-$OMARCHY_TAG"
  if [[ ! -d $src/themes ]]; then
    rm -rf "$src"
    git clone -q --depth 1 --branch "$OMARCHY_TAG" --filter=blob:none --sparse \
      https://github.com/basecamp/omarchy.git "$src" &&
      git -C "$src" sparse-checkout set themes || return 1
  fi
  mkdir -p "$THEMES"
  cp -rf "$src"/themes/* "$THEMES/"
  cp -f "$src/LICENSE" "$THEMES/OMARCHY-LICENSE"
}

# Swap the running session over (autostart only runs at login).
switch_session() {
  pkill -x noctalia 2>/dev/null || true
  pkill -x hypridle 2>/dev/null || true
  pkill -x waybar 2>/dev/null || true
  pkill -x mako 2>/dev/null || true      # the bar is the notification daemon now
  pkill -f '(^|/)qs -c bar' 2>/dev/null || true
  sleep 0.5
  local c
  for c in "qs -c bar" swayosd-server hypridle; do
    pgrep -f "(^|/)$c" >/dev/null || hyprctl dispatch "hl.dsp.exec_cmd(\"uwsm app -- $c\")" >/dev/null
  done
  "$HOME/.local/bin/theme-bg-set"
  systemctl --user start hyprpolkitagent 2>/dev/null || true
}

apply() {
  aur_add "${pkgs[@]}"
  if have_pkgs noctalia || have_pkgs cachyos-hypr-noctalia; then
    pkill -x noctalia 2>/dev/null || true
    # Just these two, not their dependencies (Hyprland uses them too).
    sudo pacman -R --noconfirm $(pacman -Qq noctalia cachyos-hypr-noctalia 2>/dev/null)
    ok "Noctalia removed (its login screen, noctalia-greeter, stays)"
  fi

  local src mode t
  for src in "${!placed[@]}"; do
    mode=644; [[ $src == bin/* ]] && mode=755
    replace_keep_orig "$mode" "$FILES/$src" "${placed[$src]}"
  done
  local dst tmp
  for dst in "${!generated[@]}"; do
    tmp=$(mktemp); "${generated[$dst]}" > "$tmp"
    mode=644; [[ $dst == */bin/* ]] && mode=755
    replace_keep_orig "$mode" "$tmp" "$dst"; rm -f "$tmp"
  done
  mkdir -p "$TEMPLATES"
  for t in "$FILES"/themed/*.tpl; do install -m644 "$t" "$TEMPLATES/"; done
  rm -f "$TEMPLATES"/{mako.ini,waybar.css}.tpl
  mkdir -p "$BAR"
  for t in "$FILES"/bar/*; do install -m644 "$t" "$BAR/"; done
  # mako is replaced by the bar's notifications (both can't own the name).
  if have_pkgs mako; then pkill -x mako 2>/dev/null || true; sudo pacman -R --noconfirm mako; fi
  rm -f "$HOME/.config/mako/config"
  # Vicinae: our settings imported by its own settings.json (which its
  # settings window writes, so yours win); the desktop's actions as script
  # commands; its daemon as a user service.
  mkdir -p "$VSCRIPTS"
  for t in "$FILES"/vicinae/scripts/*; do install -m755 "$t" "$VSCRIPTS/"; done
  local vs="$HOME/.config/vicinae/settings.json"
  if [[ ! -s $vs ]]; then
    printf '{\n  "imports": ["./cachyos-setup.json"]\n}\n' > "$vs"
  elif ! grep -q 'cachyos-setup.json' "$vs"; then
    sed -i '0,/{/s//{\n  "imports": ["\.\/cachyos-setup.json"],/' "$vs"
  fi
  systemctl --user daemon-reload
  systemctl --user enable --now vicinae.service
  mkdir -p "$HOME/.config/theme/themes" "$HOME/.config/theme/backgrounds"
  fc-cache -f >/dev/null
  ok "configs installed"

  fetch_themes || die "couldn't fetch Omarchy's themes (network?)"
  ok "Omarchy $OMARCHY_TAG themes in $THEMES"

  # Apps that read the current theme's files.
  mkdir -p "$HOME/.config/btop/themes"
  ln -sfn "$CURRENT/theme/btop.theme" "$HOME/.config/btop/themes/current.theme"
  if [[ -f $HOME/.config/btop/btop.conf ]]; then
    sed -i 's/^color_theme = .*/color_theme = "current"/' "$HOME/.config/btop/btop.conf"
  else
    printf 'color_theme = "current"\ntheme_background = False\n' > "$HOME/.config/btop/btop.conf"
  fi

  gsettings set org.gnome.desktop.interface cursor-theme Adwaita
  gsettings set org.gnome.desktop.interface cursor-size 24
  xdg-mime default "$BROWSER_DESKTOP" x-scheme-handler/http x-scheme-handler/https text/html
  xdg-mime default "$FM_DESKTOP" inode/directory
  xdg-settings set default-web-browser "$BROWSER_DESKTOP" 2>/dev/null || true

  local out
  if ! out=$(Hyprland --verify-config --config "$HYPR/hyprland.lua" 2>&1); then
    err "Hyprland config problems:"; echo "$out" | tail -20; return 1
  fi

  if in_hyprland; then
    hypr_reload
    switch_session
  fi
  if [[ ! -s $CURRENT/theme.name ]]; then
    "$HOME/.local/bin/theme-set" "$first_theme"
    ok "theme: $first_theme"
  else
    THEME_SKIP_BACKGROUND=1 "$HOME/.local/bin/theme-set" "$(<"$CURRENT/theme.name")"
  fi
  if in_hyprland; then
    sleep 1
    pgrep -f '(^|/)qs -c bar' >/dev/null || die "the bar didn't start: run qs -c bar in a terminal to see why"
    ok "running: the bar (notifications, reminders), SwayOSD, Vicinae"
  else
    warn "not in Hyprland: the new desktop starts at next login"
  fi
}
