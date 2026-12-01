-- Installed by cachyos-setup (steps/38-desktop.sh) as ~/.config/hypr/conf/autostart.lua.
-- Omarchy 3's session parts, all plain packages:
--   qs -c bar   the bar (files/bar)   swayosd-server  volume/brightness pop-ups
--   (the bar also does notifications and reminders)
--   Vicinae, the launcher, runs as a systemd user service (vicinae.service).
--   swaybg      the wallpaper         hypridle         idle -> hyprlock
--   hyprpolkitagent  password prompts
-- hyprland.start fires once per session, never on `hyprctl reload`.
hl.on("hyprland.start", function()
  -- Session environment to systemd/D-Bus first, so apps start quickly.
  hl.exec_cmd("dbus-update-activation-environment --systemd --all")
  hl.exec_cmd("uwsm app -- qs -c bar")
  hl.exec_cmd("uwsm app -- swayosd-server")
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/theme-bg-set")
  hl.exec_cmd("uwsm app -- hypridle")
  hl.exec_cmd("systemctl --user start hyprpolkitagent")
  -- Root GUI apps (e.g. a pkexec'd editor) can reach the display.
  hl.exec_cmd("xhost +SI:localuser:root")
end)
