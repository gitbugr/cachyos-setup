// Stand-in for Omarchy shell's Color (the plugin's Color.* is renamed to
// Theme.* when it's installed): the current desktop theme's colours.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  property color foreground: "#cdd6f4"
  property color background: "#1e1e2e"
  property color accent: "#89b4fa"
  readonly property color accentText: background
  function reload() { file.reload() }
  FileView {
    id: file
    path: Quickshell.env("HOME") + "/.config/theme/current/theme/colors.toml"
    onLoaded: {
      const get = k => { const m = text().match(new RegExp("^" + k + "\\s*=\\s*\"([^\"]+)\"", "m")); return m ? m[1] : "" }
      if (get("foreground")) foreground = get("foreground")
      if (get("background")) background = get("background")
      if (get("accent")) accent = get("accent")
    }
  }
}
