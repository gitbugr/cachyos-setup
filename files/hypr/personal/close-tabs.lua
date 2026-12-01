-- Installed by cachyos-setup (steps/55-close-tabs.sh).
-- Super + W closes the current tab in a browser (sends Ctrl + W; the browser
-- closes its window with the last tab). Other windows close as usual;
-- Super + Q still closes a whole browser window at once.
-- Browsers are matched by window class (Omarchy used its own tags).
local browsers = {
  "^helium", "^chromium", "^google%-chrome", "^brave", "^vivaldi", "^microsoft%-edge",
  "^zen", "^firefox", "^librewolf", "^org%.mozilla%.",
}

local function is_browser(window)
  local class = string.lower((window and (window.class or window.initial_class)) or "")
  -- Chromium web apps (class "chrome-<site>-Default") have one tab anyway.
  for _, pattern in ipairs(browsers) do
    if class:find(pattern) then return true end
  end
  return false
end

bind("SUPER + W", "Close tab, or window", function()
  local window = hl.get_active_window()
  if is_browser(window) then
    send_combo("CTRL", "W")()
  else
    hl.dispatch(hl.dsp.window.close())
  end
end)
