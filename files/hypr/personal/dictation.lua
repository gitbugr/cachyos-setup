-- Installed by cachyos-setup (steps/65-dictation.sh).
-- Voxtype dictation, keys as on Omarchy:
--   Alt + Right Alt (hold)   push-to-talk: speaks while held, types on release
--   Alt + Space              toggle recording
local held = false
local function start()
  held = true
  hl.exec_cmd("voxtype record start")
end
local function stop()
  if held then
    held = false
    hl.exec_cmd("voxtype status | grep -qx stopped || voxtype record stop")
  end
end

bind("ALT + Space", "Toggle dictation", hl.dsp.exec_cmd("voxtype record toggle"))
-- The modifier mask changes between press and release, so match the keysym
-- regardless of it, and let the release through to other bindings.
bind("ALT + Alt_R", "Dictation (hold to talk)", start, { ignore_mods = true })
bind("ALT + Alt_R", nil, stop, { release = true, transparent = true, ignore_mods = true, non_consuming = true })
