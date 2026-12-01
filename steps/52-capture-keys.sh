# Screenshot / recording / OCR / colour-picker keys on Super + CAPTURE_KEY
# (setup.conf; default code:49, the key left of 1, for laptops without Print
# Screen), plus Print and Alt + Print:
#   Super + key                 region screenshot, saved + copied (click the notification to annotate)
#   Super + Ctrl + Shift + key  region screenshot to the clipboard only
#   Super + Alt + key           record a region (again to stop)
#   Super + Shift + key         colour picker
#   Super + Ctrl + key          OCR a region to the clipboard
# files/bin/capture does the work with grim, slurp, satty, gpu-screen-recorder,
# tesseract and hyprpicker.
# Undo: rm ~/.config/hypr/personal/capture.lua ~/.local/bin/capture
DESC="Screenshot/recording/OCR/colour-picker keys on Super + CAPTURE_KEY and Print"

source "$ROOT/lib/common.sh"

pkgs=(grim slurp satty gpu-screen-recorder tesseract tesseract-data-eng hyprpicker wl-clipboard libnotify xdg-user-dirs)
bin="$HOME/.local/bin/capture"

gen_capture() { sed "s|@KEY@|$CAPTURE_KEY|g" "$FILES/hypr/personal/capture.lua.in"; }
check() { have_pkgs "${pkgs[@]}" && cmp -s "$FILES/bin/capture" "$bin" && cmp -s <(gen_capture) "$PERSONAL/capture.lua"; }

apply() {
  pkg_add "${pkgs[@]}"
  install -Dm755 "$FILES/bin/capture" "$bin"
  mkdir -p "$PERSONAL"; gen_capture > "$PERSONAL/capture.lua"; hypr_reload
  ok "Super + § screenshot, +Ctrl+Shift clipboard only, +Alt record, +Shift colour, +Ctrl OCR"
}
