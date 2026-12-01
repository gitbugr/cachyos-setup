// A centred card over everything (launcher, clipboard, emojis, reminders):
// a search field on top, content below; fades and settles in. Esc or a
// click outside closes.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
  id: o
  property int cardWidth: 600
  property int cardHeight: 420
  property string placeholder: "Search..."
  property string icon: ""
  property alias query: input.text
  property alias input: input
  default property alias content: area.data
  signal accepted()
  signal moved(int step)      // Up/Down (or Left/Right with `horizontal`)
  signal backspaceEmpty()
  signal keyPressed(var event) // anything else, before the field sees it
  property bool horizontal: false
  property bool shown: false
  signal opened()

  visible: shown || card.opacity > 0
  screen: {
    const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    return Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0]
  }
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "overlay"
  WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  color: "transparent"

  function open() { input.text = ""; shown = true; input.forceActiveFocus(); opened() }
  function close() { shown = false }
  function toggle() { if (shown) close(); else open() }

  MouseArea { anchors.fill: parent; enabled: o.shown; onClicked: o.close() }

  Rectangle {
    id: card
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(parent.height * 0.2)
    width: o.cardWidth
    height: o.cardHeight
    color: Theme.bg
    border.width: 1
    border.color: Theme.edge
    opacity: o.shown ? 1 : 0
    scale: o.shown ? 1 : 0.98
    Behavior on opacity { NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }
    MouseArea { anchors.fill: parent }   // clicks inside don't close

    Item {
      id: field
      x: 1; y: 1
      width: parent.width - 2
      height: 46
      PLabel { id: glyph; x: Theme.pad + 2; anchors.verticalCenter: parent.verticalCenter; text: o.icon; color: Theme.muted; font.pixelSize: 14 }
      TextInput {
        id: input
        anchors.left: glyph.right; anchors.leftMargin: 10
        anchors.right: parent.right; anchors.rightMargin: Theme.pad
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.fg
        selectionColor: Theme.selection
        font.family: Theme.font
        font.pixelSize: 14
        clip: true
        Keys.onPressed: e => {
          o.keyPressed(e)
          if (e.accepted) return
          if (e.key === Qt.Key_Escape) { o.close(); e.accepted = true }
          else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { o.accepted(); e.accepted = true }
          else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab || (o.horizontal && e.key === Qt.Key_Right)) { o.moved(1); e.accepted = true }
          else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || (o.horizontal && e.key === Qt.Key_Left)) { o.moved(-1); e.accepted = true }
          else if (e.key === Qt.Key_Backspace && input.text === "") { o.backspaceEmpty(); e.accepted = true }
        }
        PLabel { visible: !input.text; text: o.placeholder; color: Theme.muted; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
      }
      Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
    }
    Item {
      id: area
      x: Theme.pad / 2; y: field.height + 1 + Theme.pad / 2
      width: parent.width - Theme.pad
      height: parent.height - y - Theme.pad / 2
      clip: true
    }
  }
}
