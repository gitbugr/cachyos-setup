// A flat button: quiet until hovered; accent-filled when `active`.
import QtQuick

Rectangle {
  id: b
  property string text: ""
  property bool active: false
  signal clicked()
  implicitWidth: label.implicitWidth + 16
  implicitHeight: 24
  color: active ? Theme.accent : hover.hovered ? Theme.raised : "transparent"
  border.width: 1
  border.color: active ? Theme.accent : hover.hovered ? Theme.edge : Theme.line
  Behavior on color { ColorAnimation { duration: Theme.quick } }
  PLabel {
    id: label
    anchors.centerIn: parent
    text: b.text
    font.pixelSize: Theme.small
    color: b.active ? Theme.bg : Theme.fg
  }
  HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
  TapHandler { onTapped: b.clicked() }
}
