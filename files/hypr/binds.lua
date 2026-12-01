-- Installed by cachyos-setup (steps/38-desktop.sh) as ~/.config/hypr/conf/binds.lua,
-- Omarchy's key layout, so the muscle memory carries over: Omarchy 4.5's keys
-- with Omarchy 3's parts behind them (Walker menus, mako notifications,
-- SwayOSD pop-ups, the theme scripts in ~/.local/bin).
--
-- Each entry: { keys, description, action[, options] }. The table is also
-- written to ~/.cache/hypr-keybinds.tsv for the Super + K cheat sheet.
-- Add your own in ~/.config/hypr/personal/local.lua with bind(...).

-- Your apps (TERMINAL, BROWSER, FILE_MANAGER...) come from conf/apps.lua,
-- which the desktop step writes from setup.conf.

local bin = os.getenv("HOME") .. "/.local/bin/"
local app = "uwsm app -- "

local function exec(cmd) return hl.dsp.exec_cmd(cmd) end
local function launch(cmd) return hl.dsp.exec_cmd(app .. cmd) end

-- Keys by physical position, so they work on any layout (gb, gbcy).
-- Digit d -> evdev keycode: 1..9 => 10..18, 0 => 19.
local function digit(d) return "code:" .. (d == 0 and 19 or 9 + d) end

local sheet = {}
function bind(keys, desc, action, opts)
  hl.bind(keys, action, opts)
  if desc then sheet[#sheet + 1] = keys .. "\t" .. desc end
end

-- Send a key combination to the focused window (down, then up 50 ms later,
-- so the held Super doesn't leak into it and the key never sticks).
function send_combo(mods, key)
  return function()
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

------------------------------------------------------------------- apps
-- Vicinae (the launcher): apps, actions, files, clipboard, emoji, calculator.
local vic = "vicinae vicinae://"
bind("SUPER + Space",            "Launcher (apps, actions, files)", exec(vic .. "toggle"))
bind("SUPER + ALT + Space",      "Search files",              exec(vic .. "launch/files/search"))
bind("SUPER + K",                "Keybindings",               exec(bin .. "keybinds"))
bind("SUPER + Return",           "Terminal",                  launch(TERMINAL))
bind("SUPER + ALT + Return",     "Tmux",                      launch(TERMINAL .. " -e tmux new -A -s Work"))
bind("SUPER + SHIFT + Return",   "Browser",                   launch(BROWSER))
bind("SUPER + SHIFT + B",        "Browser",                   launch(BROWSER))
bind("SUPER + SHIFT + ALT + B",  "Browser (private)",         launch(BROWSER_PRIVATE))
bind("SUPER + SHIFT + F",        "File manager",              launch(FILE_MANAGER))
bind("SUPER + Escape",           "Launcher (lock, restart, shut down...)", exec(vic .. "toggle"))
bind("SUPER + CTRL + L",         "Lock",                      exec("loginctl lock-session"))
bind("SUPER + CTRL + SHIFT + Space", "Theme",                 exec(bin .. "image-picker theme"))
bind("SUPER + CTRL + Space",     "Next background",           exec(bin .. "theme-bg-next"))
bind("SUPER + CTRL + W",         "Background",                exec(bin .. "image-picker background"))
local qs = "qs -c bar ipc call "
bind("SUPER + CTRL + V",         "Clipboard history",         exec(vic .. "launch/clipboard/history"))
bind("SUPER + CTRL + E",         "Emojis",                    exec(vic .. "launch/core/search-emojis"))
bind("SUPER + CTRL + R",         "New reminder",              exec(qs .. "overlay reminder"))
-- Notifications (Omarchy's keys; the bar is the notification daemon).
bind("SUPER + Comma",            "Dismiss last notification", exec(qs .. "notifications dismiss"))
bind("SUPER + SHIFT + Comma",    "Dismiss all notifications", exec(qs .. "notifications dismissAll"))
bind("SUPER + CTRL + Comma",     "Silence notifications",     exec(qs .. "notifications toggleDnd"))
bind("SUPER + ALT + Comma",      "Invoke last notification",  exec(qs .. "notifications invoke"))
bind("SUPER + SHIFT + ALT + Comma", "Restore last notification", exec(qs .. "notifications restore"))
bind("SUPER + SHIFT + Space",    "Toggle the bar",            exec("qs -c bar ipc call bar toggle"))

---------------------------------------------------------------- windows
bind("SUPER + Q",                "Close window",              hl.dsp.window.close())
bind("SUPER + F",                "Full screen",               hl.dsp.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + ALT + F",          "Full width",                hl.dsp.window.fullscreen({ mode = "maximized" }))
bind("SUPER + T",                "Toggle floating/tiling",    hl.dsp.window.float({ action = "toggle" }))
bind("SUPER + J",                "Toggle split",              hl.dsp.layout("togglesplit"))
bind("SUPER + O",                "Pop window out (float, centre)", function()
  hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
  hl.dispatch(hl.dsp.window.center())
end)
bind("SUPER + C",                "Universal copy",            send_combo("CTRL", "Insert"))
bind("SUPER + V",                "Universal paste",           send_combo("SHIFT", "Insert"))
bind("SUPER + X",                "Universal cut",             send_combo("CTRL", "X"))
bind("SUPER + A",                "Select all",                send_combo("CTRL", "A"))

for _, d in ipairs({ { "Left", "l", "left" }, { "Right", "r", "right" }, { "Up", "u", "above" }, { "Down", "d", "below" } }) do
  bind("SUPER + " .. d[1],         "Focus " .. d[3] .. " window", hl.dsp.focus({ direction = d[2] }))
  bind("SUPER + SHIFT + " .. d[1], "Swap window " .. d[3],        hl.dsp.window.swap({ direction = d[2] }))
end
bind("ALT + Tab",                "Next window",               hl.dsp.window.cycle_next())
bind("SHIFT + ALT + Tab",        "Previous window",           hl.dsp.window.cycle_next({ next = false }))
bind("CTRL + ALT + Tab",         "Next monitor",              hl.dsp.focus({ monitor = "+1" }))
bind("SHIFT + CTRL + ALT + Tab", "Previous monitor",          hl.dsp.focus({ monitor = "-1" }))

bind("SUPER + mouse:272",        "Move window (drag)",        hl.dsp.window.drag())
bind("SUPER + mouse:273",        "Resize window (drag)",      hl.dsp.window.resize())

-- Resize: Minus/Equal = width, +Shift = height; +Alt a little, +Ctrl a lot.
for _, m in ipairs({ { "", 100, "" }, { "ALT + ", 25, " a little" }, { "CTRL + ", 300, " a lot" } }) do
  bind("SUPER + " .. m[1] .. "Minus",         "Expand window left" .. m[3], hl.dsp.window.resize({ x = m[2], y = 0, relative = true }), { repeating = true })
  bind("SUPER + " .. m[1] .. "Equal",         "Shrink window left" .. m[3], hl.dsp.window.resize({ x = -m[2], y = 0, relative = true }), { repeating = true })
  bind("SUPER + SHIFT + " .. m[1] .. "Equal", "Expand window down" .. m[3], hl.dsp.window.resize({ x = 0, y = m[2], relative = true }), { repeating = true })
  bind("SUPER + SHIFT + " .. m[1] .. "Minus", "Shrink window up" .. m[3],   hl.dsp.window.resize({ x = 0, y = -m[2], relative = true }), { repeating = true })
end

------------------------------------------------------------- workspaces
for i = 1, 10 do
  local key = digit(i % 10)
  bind("SUPER + " .. key,               "Workspace " .. i,                hl.dsp.focus({ workspace = tostring(i) }))
  bind("SUPER + SHIFT + " .. key,       "Move window to workspace " .. i, hl.dsp.window.move({ workspace = tostring(i) }))
  bind("SUPER + SHIFT + ALT + " .. key, "Move window silently to " .. i,  hl.dsp.window.move({ workspace = tostring(i), follow = false }))
end
bind("SUPER + Tab",              "Next workspace",            hl.dsp.focus({ workspace = "e+1" }))
bind("SUPER + SHIFT + Tab",      "Previous workspace",        hl.dsp.focus({ workspace = "e-1" }))
bind("SUPER + CTRL + Tab",       "Former workspace",          hl.dsp.focus({ workspace = "previous_per_monitor" }))
bind("SUPER + mouse_down",       nil,                         hl.dsp.focus({ workspace = "e+1" }))
bind("SUPER + mouse_up",         nil,                         hl.dsp.focus({ workspace = "e-1" }))

bind("SUPER + S",                "Toggle scratchpad",         hl.dsp.workspace.toggle_special("scratchpad"))
bind("SUPER + ALT + S",          "Move window to scratchpad", hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))

-- Quake console on Super + ` (the key left of Z on the UK Mac keyboard,
-- keycode 94): a terminal on its own special workspace, started on first use.
hl.on("workspace.created", function(ws)
  if ws and ws.name == "special:qconsole" and ws.is_empty then
    hl.exec_cmd(app .. TERMINAL .. " " .. TERMINAL_CLASS .. "qconsole", { workspace = "special:qconsole silent" })
  end
end)
bind("SUPER + " .. QUAKE_KEY,         "Toggle Quake console",      hl.dsp.workspace.toggle_special("qconsole"))
bind("SUPER + SHIFT + " .. QUAKE_KEY, "Move window to Quake console", hl.dsp.window.move({ workspace = "special:qconsole", follow = false }))

--------------------------------------------------------------- hardware
local locked = { locked = true }
local held = { locked = true, repeating = true }
-- SwayOSD shows the pop-up (Omarchy 3's media keys).
local osd = "swayosd-client "
bind("XF86AudioRaiseVolume",     nil, exec(osd .. "--output-volume raise"), held)
bind("XF86AudioLowerVolume",     nil, exec(osd .. "--output-volume lower"), held)
bind("ALT + XF86AudioRaiseVolume", nil, exec(osd .. "--output-volume +1"), held)
bind("ALT + XF86AudioLowerVolume", nil, exec(osd .. "--output-volume -1"), held)
bind("XF86AudioMute",            nil, exec(osd .. "--output-volume mute-toggle"), locked)
bind("XF86AudioMicMute",         nil, exec(osd .. "--input-volume mute-toggle"), locked)
bind("XF86AudioPlay",            nil, exec(osd .. "--playerctl play-pause"), locked)
bind("XF86AudioPause",           nil, exec(osd .. "--playerctl play-pause"), locked)
bind("XF86AudioNext",            nil, exec(osd .. "--playerctl next"), locked)
bind("XF86AudioPrev",            nil, exec(osd .. "--playerctl previous"), locked)
bind("XF86MonBrightnessUp",      nil, exec(osd .. "--brightness raise"), held)
bind("XF86MonBrightnessDown",    nil, exec(osd .. "--brightness lower"), held)
bind("ALT + XF86MonBrightnessUp",  nil, exec(osd .. "--brightness +1"), held)
bind("ALT + XF86MonBrightnessDown", nil, exec(osd .. "--brightness -1"), held)
-- Keyboard backlight (T2: apple::kbd_backlight).
bind("XF86KbdBrightnessUp",      nil, exec("brightnessctl -d '*::kbd_backlight' set +10%"), held)
bind("XF86KbdBrightnessDown",    nil, exec("brightnessctl -d '*::kbd_backlight' set 10%-"), held)

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Cheat sheet for Super + K. personal/*.lua files add to it through bind();
-- personal/init.lua writes it once they have all loaded.
function write_keybind_sheet()
  local f = io.open(os.getenv("HOME") .. "/.cache/hypr-keybinds.tsv", "w")
  if f then
    f:write(table.concat(sheet, "\n"), "\n")
    f:close()
  end
end
