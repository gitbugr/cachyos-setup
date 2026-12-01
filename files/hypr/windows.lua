-- Installed by cachyos-setup as ~/.config/hypr/conf/windows.lua. Omarchy 4.5's
-- window rules (default/hypr/windows.lua and apps/, MIT), the parts that
-- apply here.
local function rule(match, rules)
  if type(match) == "string" then match = { class = match } end
  local r = { match = match }
  for k, v in pairs(rules) do r[k] = v end
  hl.window_rule(r)
end

rule(".*", { suppress_event = "maximize" })

-- Fix some dragging issues with XWayland.
rule({ class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
  { no_focus = true })

-- Terminals are a touch see-through, as on Omarchy (opaque when focused
-- would be 1.0; Omarchy uses 0.985 focused, 0.96 unfocused).
rule("^(Alacritty|kitty|foot|com.mitchellh.ghostty|TUI\\..*)$", { opacity = "0.985 0.96" })

-- Floating windows: Omarchy's TUIs (Wi-Fi, Bluetooth, sound, btop from the
-- bar), previews, viewers, calculators, file dialogs.
local floats = "^(TUI\\.float|org\\.gnome\\.NautilusPreviewer|org\\.gnome\\.Evince|imv|mpv|"
  .. "org\\.gnome\\.Calculator|gnome-calculator|org\\.pulseaudio\\.pavucontrol|blueman-manager|"
  .. "nm-connection-editor|Bitwarden|xdg-desktop-portal-gtk)$"
rule(floats, { float = true, center = true })
rule("^(TUI\\.float)$", { size = { 875, 600 } })
-- File dialogs, in any app.
rule({
  title = "^(Open.*Files?|Open [F|f]older.*|Save.*Files?|Save.*As|Save|All Files|.*wants to [open|save].*|[C|c]hoose.*)",
}, { float = true })

-- The Quake console's terminal (binds.lua).
rule("^(qconsole)$", { opacity = "0.95 override" })
