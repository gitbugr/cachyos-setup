// The reminders clock's panel: what's pending, when; cancel one, or add one.
import QtQuick
import Quickshell

BarPopup {
  id: p
  property var reminders
  title: "Reminders"
  headerRight: PButton { text: "New"; onClicked: { p.close(); p.reminders.open() } }

  PLabel { text: "Nothing pending"; visible: p.reminders.pending.length === 0; opacity: 0.7 }
  Repeater {
    model: p.reminders.pending
    PRow {
      required property var modelData
      icon: "\u{F051B}"
      text: modelData.text || "Reminder"
      detail: Qt.formatTime(modelData.at, "HH:mm")
      status: "Cancel"
      onClicked: p.reminders.cancel(modelData.unit)
    }
  }
}
