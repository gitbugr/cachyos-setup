// The top bar (cachyos-setup, steps/38-desktop.sh), installed as
// ~/.config/quickshell/bar and run as `qs -c bar`. Modelled on Omarchy 4.5's
// bar: 26 px, flat, JetBrains Mono 12 px, Omarchy's icons; drag any item to
// move it (left, centre or right; the order is saved in
// ~/.config/desktop-bar/layout.json); a Display button for brightness, text
// size and scale. Colours come from the current theme's colors.toml.
//   qs -c bar ipc call bar reloadTheme   (theme-set does this)
//   qs -c bar ipc call bar toggle        (Super + Shift + Space)
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
  id: root

  // Theme colours (Omarchy's colors.toml keys).
  property color fg: "#cdd6f4"
  property color bg: "#1e1e2e"
  property color accent: "#89b4fa"
  property bool shown: true

  readonly property string fontFamily: "JetBrainsMono Nerd Font"
  readonly property int fontSize: 12
  readonly property string home: Quickshell.env("HOME")

  readonly property var defaultLayout: ({
    left: ["menu", "workspaces"],
    center: ["clock", "reminders"],
    right: ["tray", "dictionary", "layout", "notifications", "microphone", "bluetooth", "network", "audio", "display", "cpu", "battery"]
  })
  property var layout: defaultLayout
  signal panelRequested(string name)

  FileView {
    id: colors
    path: root.home + "/.config/theme/current/theme/colors.toml"
    onLoaded: {
      const get = key => {
        const m = text().match(new RegExp("^" + key + "\\s*=\\s*\"([^\"]+)\"", "m"))
        return m ? m[1] : ""
      }
      if (get("foreground")) root.fg = get("foreground")
      if (get("background")) root.bg = get("background")
      root.accent = get("accent") || root.fg
      Theme.fg = root.fg; Theme.bg = root.bg; Theme.accent = root.accent
    }
  }

  FileView {
    id: layoutFile
    path: root.home + "/.config/desktop-bar/layout.json"
    printErrors: false
    onLoaded: {
      try {
        const l = JSON.parse(text())
        // Keep only known items, and add any new ones to the right.
        const known = [].concat(root.defaultLayout.left, root.defaultLayout.center, root.defaultLayout.right)
        const seen = {}
        const clean = s => (l[s] || []).filter(id => known.indexOf(id) >= 0 && !seen[id] && (seen[id] = true))
        const next = { left: clean("left"), center: clean("center"), right: clean("right"),
                       trayPinned: l.trayPinned || [], trayHidden: l.trayHidden || [] }
        // New items go where they sit by default.
        for (const s of ["left", "center", "right"])
          for (const id of root.defaultLayout[s]) if (!seen[id]) next[s].push(id)
        root.layout = next
      } catch (e) {
        root.layout = root.defaultLayout
      }
    }
  }

  function saveLayout(next) {
    layout = next
    saver.command = ["sh", "-c", "mkdir -p \"$HOME/.config/desktop-bar\" && printf '%s\\n' \"$1\" > \"$HOME/.config/desktop-bar/layout.json\"", "sh", JSON.stringify(next, null, 2)]
    saver.running = true
  }
  Process { id: saver }

  IpcHandler {
    target: "bar"
    function reloadTheme(): void { colors.reload() }
    function toggle(): void { root.shown = !root.shown }
    function resetLayout(): void { root.saveLayout(root.defaultLayout) }
    // Open a panel: display, audio, bluetooth, network, battery, tray.
    function panel(name: string): void { root.panelRequested(name) }
  }

  // Omarchy 4.5's built-in plugins, rebuilt here.
  Notifications { id: notifService }
  Reminders { id: reminderOverlay }
  readonly property var notifs: notifService
  readonly property var reminders: reminderOverlay

  IpcHandler {
    target: "overlay"
    function reminder(): void { reminderOverlay.toggle() }
  }

  Variants {
    model: Quickshell.screens
    Bar {
      required property var modelData
      screen: modelData
      shell: root
    }
  }
}
