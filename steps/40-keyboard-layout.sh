# Keyboard layouts from setup.conf (KB_LAYOUT, KB_VARIANT, KB_OPTIONS),
# switched with KB_SWITCH_KEY when there's more than one; written to
# ~/.config/hypr/personal/keyboard.lua.
# WELSH_LAYOUT=yes adds "Cymraeg (Macintosh)" (files/xkb-gbcy): gb(mac) plus
# Welsh on Right Option, placed as on macOS:
#     Right Option + w / y           ŵ ŷ   (+ Shift: Ŵ Ŷ)
#     Right Option + i, then letter  â ê î ô û ŵ ŷ   (to bach)
#     Right Option + e / ` / u, then letter   acute / grave / diaeresis
#   XKB has no Welsh layout; gbcy goes in ~/.config/xkb/symbols/ (libxkbcommon
#   looks there by name) and files/xkb-evdev.xml registers it for layout lists.
# CONSOLE_KEYMAP sets the TTY / disk-unlock prompt keymap (e.g. uk, mac-uk).
# Undo: rm ~/.config/hypr/personal/keyboard.lua ~/.config/xkb/symbols/gbcy
DESC="Keyboard layouts from setup.conf (+ optional Welsh layout)"

source "$ROOT/lib/common.sh"

sym="$HOME/.config/xkb/symbols/gbcy"
reg="$HOME/.config/xkb/rules/evdev.xml"
dst="$PERSONAL/keyboard.lua"

layouts() { if is_on "$WELSH_LAYOUT"; then echo "$KB_LAYOUT,gbcy"; else echo "$KB_LAYOUT"; fi; }
variants() { if is_on "$WELSH_LAYOUT"; then echo "$KB_VARIANT,"; else echo "$KB_VARIANT"; fi; }

gen_keyboard() {
  cat <<EOF
-- Written by cachyos-setup (steps/40-keyboard-layout.sh) from setup.conf.
hl.config({
  input = {
    kb_layout = "$(layouts)",
    kb_variant = "$(variants)",
    kb_options = "$KB_OPTIONS",
  },
})
EOF
  if [[ $(layouts) == *,* ]]; then
    echo "bind(\"$KB_SWITCH_KEY\", \"Switch keyboard layout\", hl.dsp.exec_cmd(\"hyprctl switchxkblayout all next\"))"
  fi
}

console_ok() { [[ -z $CONSOLE_KEYMAP ]] || grep -qx "KEYMAP=$CONSOLE_KEYMAP" /etc/vconsole.conf 2>/dev/null; }
welsh_ok() { ! is_on "$WELSH_LAYOUT" || { cmp -s "$FILES/xkb-gbcy" "$sym" && cmp -s "$FILES/xkb-evdev.xml" "$reg"; }; }

check() { cmp -s <(gen_keyboard) "$dst" && welsh_ok && console_ok; }

main_keyboard() { hyprctl devices -j | jq -r '[.keyboards[] | select(.main)][0].name // empty'; }

apply() {
  if is_on "$WELSH_LAYOUT"; then
    install -Dm644 "$FILES/xkb-gbcy" "$sym"
    if [[ -f $reg ]] && ! cmp -s "$FILES/xkb-evdev.xml" "$reg" && ! grep -q 'cachyos-setup' "$reg"; then
      die "$reg exists with other content; add the gbcy <layout> from files/xkb-evdev.xml to it by hand"
    fi
    install -Dm644 "$FILES/xkb-evdev.xml" "$reg"
  fi
  if ! console_ok; then
    sudo localectl set-keymap --no-convert "$CONSOLE_KEYMAP"
    rebuild_boot
    ok "console keymap: $CONSOLE_KEYMAP (also at the disk-unlock prompt)"
  fi
  mkdir -p "$PERSONAL"
  gen_keyboard > "$dst"
  hypr_reload
  hypr_running || return 0
  # A layout libxkbcommon can't load isn't a config error: Hyprland silently
  # keeps the old keymap. Switch through them and read back what's live.
  local kb n i names=()
  kb=$(main_keyboard)
  [[ -n $kb ]] || { warn "no main keyboard in 'hyprctl devices'"; return 0; }
  IFS=, read -ra n <<<"$(layouts)"
  for ((i = 0; i < ${#n[@]}; i++)); do
    hyprctl switchxkblayout "$kb" "$i" >/dev/null
    names+=("$(hyprctl devices -j | jq -r --arg k "$kb" '.keyboards[] | select(.name == $k) | .active_keymap')")
  done
  hyprctl switchxkblayout "$kb" 0 >/dev/null
  local list; list=$(printf '%s / ' "${names[@]}"); ok "layouts: ${list% / }"
}
