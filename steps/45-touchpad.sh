# Touchpad from setup.conf: NATURAL_SCROLL, TAP_TO_CLICK, CLICKFINGER (two
# fingers click = right click), adaptive pointer acceleration; written to
# ~/.config/hypr/personal/touchpad.lua.
# CachyOS's own gestures (3 fingers down closes the window, left floats it,
# up makes it full screen) go with its inputs.lua, which the desktop step
# replaces; the only gesture kept is 3-finger left/right for workspaces
# (in files/hypr/binds.lua).
# Hyprland's Lua config writes tap-to-click as tap_to_click, so after
# reloading this asks Hyprland for the live values instead of trusting it.
# Undo: rm ~/.config/hypr/personal/touchpad.lua
DESC="Touchpad settings from setup.conf (scrolling, tap-to-click, right-click)"

source "$ROOT/lib/common.sh"

b() { if is_on "$1"; then echo "$2"; else echo "$3"; fi; }
wanted=(
  "input:touchpad:natural_scroll $(b "$NATURAL_SCROLL" 1 0)"
  "input:touchpad:clickfinger_behavior $(b "$CLICKFINGER" 1 0)"
  "input:touchpad:tap-to-click $(b "$TAP_TO_CLICK" 1 0)"
)
dst="$PERSONAL/touchpad.lua"
gen_touchpad() {
  cat <<EOF
-- Written by cachyos-setup (steps/45-touchpad.sh) from setup.conf.
hl.config({
  input = {
    accel_profile = "adaptive",
    touchpad = {
      natural_scroll = $(b "$NATURAL_SCROLL" true false),
      clickfinger_behavior = $(b "$CLICKFINGER" true false),
      tap_to_click = $(b "$TAP_TO_CLICK" true false),
    },
  },
})
EOF
}

# The value in a "hyprctl getoption -j" reply as 0/1/number/string.
option_value() {
  jq -r '[.int, .bool, .value, .float, .str, .data] | map(select(. != null))
         | if length == 0 then empty else .[0] end
         | if . == true then 1 elif . == false then 0 else . end' <<<"$1" 2>/dev/null
}

live_ok() {
  hypr_running || return 0
  local entry opt want got raw
  for entry in "${wanted[@]}"; do
    read -r opt want <<<"$entry"
    raw=$(hyprctl getoption "$opt" -j 2>/dev/null)
    got=$(option_value "$raw")
    [[ $got == "$want" ]] || { echo "$opt is ${got:-unreadable}, want $want"; return 1; }
  done
}

check() { cmp -s <(gen_touchpad) "$dst" && live_ok >/dev/null; }

apply() {
  mkdir -p "$PERSONAL"
  gen_touchpad > "$dst"
  hypr_reload
  local why
  why=$(live_ok) || die "Hyprland didn't take the setting: $why"
  hypr_running && ok "natural scrolling $(b "$NATURAL_SCROLL" on off), two-finger right-click $(b "$CLICKFINGER" on off), tap-to-click $(b "$TAP_TO_CLICK" on off)"
  return 0
}
