-- Installed by cachyos-setup as ~/.config/hypr/conf/env.lua. Session
-- environment and base input (the keyboard layout and touchpad come from
-- personal/keyboard.lua and personal/touchpad.lua).
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
-- Omarchy's cursor: GNOME's Adwaita at 24.
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

hl.config({
  input = {
    follow_mouse = 1,
    repeat_rate = 40,
    repeat_delay = 250,
  },
})
