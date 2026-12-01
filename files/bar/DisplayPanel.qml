// Display (as Omarchy 4.5's panel): brightness, text size and screen scale.
// Text size is GNOME's text scaling factor (GTK apps); scale applies to the
// focused screen at once and is kept in ~/.config/hypr/personal/display.lua.
import QtQuick
import Quickshell
import Quickshell.Io

BarPopup {
  id: p
  title: "Display"
  readonly property var scales: ["1", "1.25", "1.6", "2", "3", "4"]
  readonly property var textSizes: [0.8, 0.9, 1.0, 1.1, 1.25, 1.5]
  property real brightness: 0.5
  property real textFactor: 1.0
  property string scale: ""
  property string output: ""

  onOpened: reader.running = true

  Process {
    id: reader
    command: ["sh", "-c", "brightnessctl -m | cut -d, -f4 | tr -d %; "
      + "gsettings get org.gnome.desktop.interface text-scaling-factor; "
      + "hyprctl monitors -j | jq -r '.[] | select(.focused) | \"\\(.name) \\(.scale)\"'"]
    stdout: StdioCollector {
      onStreamFinished: {
        const l = this.text.trim().split("\n")
        p.brightness = (parseFloat(l[0]) || 50) / 100
        p.textFactor = parseFloat(l[1]) || 1.0
        const m = (l[2] || "").split(" ")
        p.output = m[0] || ""
        p.scale = m[1] ? String(parseFloat(m[1])) : ""
      }
    }
  }

  function setBrightness(v) {
    brightness = Math.max(0.01, v)
    Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(brightness * 100) + "%"])
  }
  function setText(f) {
    textFactor = f
    Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "text-scaling-factor", String(f)])
  }
  function setScale(s) {
    scale = s
    const rule = "hl.monitor({ output = \"" + output + "\", mode = \"preferred\", position = \"auto\", scale = " + s + " })"
    Quickshell.execDetached(["hyprctl", "eval", rule])
    Quickshell.execDetached(["sh", "-c", "mkdir -p \"$HOME/.config/hypr/personal\" && printf '%s\\n' '-- Written by the bar'\"'\"'s Display panel: the screen scale you picked.' \"$1\" > \"$HOME/.config/hypr/personal/display.lua\"", "sh", rule])
  }

  PLabel { text: "Brightness  " + Math.round(p.brightness * 100) + "%" }
  PSlider { width: parent.width; value: p.brightness; onMoved: v => p.setBrightness(v) }

  PLabel { text: "Text size  " + Math.round(p.textFactor * 100) + "%" }
  Row {
    spacing: 4
    Repeater {
      model: p.textSizes
      PButton {
        required property real modelData
        width: (p.panelWidth - 28 - 20) / 6
        text: Math.round(modelData * 100) + ""
        active: Math.abs(p.textFactor - modelData) < 0.01
        onClicked: p.setText(modelData)
      }
    }
  }

  PLabel { text: "Scale" + (p.output ? "  (" + p.output + ")" : "") }
  Row {
    spacing: 4
    Repeater {
      model: p.scales
      PButton {
        required property string modelData
        width: (p.panelWidth - 28 - 20) / 6
        text: modelData + "x"
        active: p.scale === modelData
        onClicked: p.setScale(modelData)
      }
    }
  }
}
