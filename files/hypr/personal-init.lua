-- Installed by cachyos-setup (steps/38-desktop.sh) as ~/.config/hypr/personal/init.lua.
-- Loads each personal/<name>.lua that setup steps installed, in this order.
-- hyprland.lua requires this last, after conf/*.lua and the theme.
-- Missing files are skipped; a file with an error stops the config with
-- Hyprland's usual error bar, so mistakes show.
local dir = os.getenv("HOME") .. "/.config/hypr/personal/"
local order = {
  "monitors",      -- 38-desktop (Retina 2x)
  "display",       -- the bar's Display panel (scale you picked)
  "keyboard",      -- 40-keyboard-layout
  "touchpad",      -- 45-touchpad
  "capture",       -- 52-capture-keys
  "close-tabs",    -- 55-close-tabs
  "dictation",     -- 65-dictation
  "raycast",       -- 80-raycast-extensions
  "dictionary",    -- 85-dictionary
  "local",         -- yours: never written by setup
}
for _, name in ipairs(order) do
  local path = dir .. name .. ".lua"
  local f = io.open(path, "r")
  if f then
    f:close()
    dofile(path)
  end
end

if write_keybind_sheet then write_keybind_sheet() end
