# Super + W closes the browser tab first (Ctrl + W), then the window with the
# last tab; other windows close as usual; Super + Q closes a whole browser
# window. Browsers are matched by window class (Helium, Chromium, Chrome,
# Brave, Vivaldi, Edge, Zen, Firefox, LibreWolf).
# If Zen keeps an empty window after its last tab, set
# browser.tabs.closeWindowWithLastTab to true in about:config.
# Undo: rm ~/.config/hypr/personal/close-tabs.lua
DESC="Super + W closes the browser tab first, then the window"

source "$ROOT/lib/common.sh"

check() { personal_installed close-tabs; }
apply() { personal_install close-tabs; }
