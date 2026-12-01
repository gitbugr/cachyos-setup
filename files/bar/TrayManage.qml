// Right-click the tray's < arrow (as on Omarchy 4.5): pin an app to show its
// icon on the bar all the time, or hide it; the rest sit in the drawer the
// arrow opens. Saved with the bar layout.
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

BarPopup {
  id: p
  property var shell
  title: "Tray"
  readonly property var items: SystemTray.items.values
  readonly property var pinned: shell.layout.trayPinned || []
  readonly property var hidden: shell.layout.trayHidden || []

  function setList(key, id, on) {
    const next = Object.assign({}, shell.layout)
    const l = (next[key] || []).filter(x => x !== id)
    if (on) l.push(id)
    next[key] = l
    // Pinned and hidden exclude each other.
    const other = key === "trayPinned" ? "trayHidden" : "trayPinned"
    if (on) next[other] = (next[other] || []).filter(x => x !== id)
    shell.saveLayout(next)
  }

  PLabel { text: "No tray apps running"; visible: p.items.length === 0; opacity: 0.7 }
  Repeater {
    model: p.items
    Item {
      required property var modelData
      readonly property string id: modelData.id
      width: parent.width; height: 28
      IconImage { x: 4; anchors.verticalCenter: parent.verticalCenter; implicitSize: 14; source: modelData.icon }
      PLabel {
        x: 26; width: parent.width - 26 - buttons.width - 8
        anchors.verticalCenter: parent.verticalCenter
        text: modelData.tooltipTitle || modelData.title || modelData.id
        opacity: p.hidden.indexOf(id) >= 0 ? 0.5 : 1
      }
      Row {
        id: buttons
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        PButton {
          text: p.pinned.indexOf(id) >= 0 ? "Unpin" : "Pin"
          active: p.pinned.indexOf(id) >= 0
          onClicked: p.setList("trayPinned", id, p.pinned.indexOf(id) < 0)
        }
        PButton {
          text: p.hidden.indexOf(id) >= 0 ? "Show" : "Hide"
          active: p.hidden.indexOf(id) >= 0
          onClicked: p.setList("trayHidden", id, p.hidden.indexOf(id) < 0)
        }
      }
    }
  }
}
