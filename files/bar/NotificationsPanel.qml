// The bell's panel: notification history, Do Not Disturb, clear.
import QtQuick
import Quickshell

BarPopup {
  id: p
  property var notifs
  title: "Notifications"

  function ago(t) {
    const m = Math.round((Date.now() - t.getTime()) / 60000)
    return m < 1 ? "now" : m < 60 ? m + "m" : Math.floor(m / 60) + "h"
  }

  headerRight: [
    PButton { text: "Clear"; visible: p.notifs.history.length > 0; onClicked: p.notifs.clearHistory() },
    PButton { text: "Do Not Disturb"; active: p.notifs.dnd; onClicked: p.notifs.setDnd(!p.notifs.dnd) }
  ]

  PLabel { text: "No notifications"; visible: p.notifs.history.length === 0; opacity: 0.7 }
  Repeater {
    model: p.notifs.history.slice(0, 12)
    PRow {
      required property var modelData
      text: modelData.summary || modelData.appName
      detail: modelData.body.replace(/<[^>]+>/g, "")
      status: p.ago(modelData.time)
    }
  }
}
