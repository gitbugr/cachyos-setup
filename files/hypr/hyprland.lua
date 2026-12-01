-- Installed by cachyos-setup (steps/38-desktop.sh) as ~/.config/hypr/hyprland.lua.
-- Omarchy's desktop from plain parts: conf/*.lua carry Omarchy 4.5's look,
-- window rules and key layout; the current theme (theme-set) adds its border
-- colour; personal/*.lua are the other setup steps' additions (keyboard,
-- touchpad, monitors, capture keys...) and your own personal/local.lua.
-- Check before reloading: Hyprland --verify-config --config ~/.config/hypr/hyprland.lua

require("conf.apps")      -- your apps, from setup.conf
require("conf.env")
require("conf.looknfeel")
require("conf.windows")
require("conf.binds")
require("conf.autostart")

-- The theme's border colour, written by ~/.local/bin/theme-set.
local theme = os.getenv("HOME") .. "/.config/theme/current/theme/hyprland.lua"
local f = io.open(theme, "r")
if f then
  f:close()
  dofile(theme)
end

require("personal.init")
