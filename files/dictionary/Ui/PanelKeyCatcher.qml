// Stand-in for Omarchy shell's PanelKeyCatcher: Esc closes, Tab switches,
// printable keys go to the panel (the dictionary focuses its search).
import QtQuick

Item {
  id: c
  property bool blocked: false
  signal closeRequested()
  signal tabRequested(int direction)
  signal textKey(string t)
  focus: true
  Keys.onPressed: e => {
    if (e.key === Qt.Key_Escape) { c.closeRequested(); e.accepted = true; return }
    if (c.blocked) return
    if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) { c.tabRequested(e.key === Qt.Key_Backtab ? -1 : 1); e.accepted = true }
    else if (e.text.length === 1 && e.text.charCodeAt(0) >= 32) { c.textKey(e.text); e.accepted = true }
  }
}
