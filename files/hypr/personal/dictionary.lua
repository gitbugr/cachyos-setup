-- Installed by cachyos-setup (steps/85-dictionary.sh). The dictionary runs
-- in the background so it opens at once; Super + D looks up the
-- highlighted word (or opens it empty).
hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm app -- qs -c dictionary -d")
end)
bind("SUPER + D", "Dictionary: look up the highlighted word", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/dictionary-lookup"))
