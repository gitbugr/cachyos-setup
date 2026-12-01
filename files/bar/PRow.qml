// A list row: icon, name, a dimmer detail line, a status on the right.
// Hovered: raised. `current` (connected, selected...): an accent stripe on
// the left and accent text. `highlighted`: keyboard selection.
import QtQuick

Rectangle {
  id: r
  property string icon: ""
  property url iconSource: ""
  property string text: ""
  property string detail: ""
  property string status: ""
  property bool current: false
  property bool highlighted: false
  signal clicked()
  signal rightClicked()
  width: parent ? parent.width : 300
  height: detail !== "" ? 40 : Theme.rowHeight
  color: highlighted ? Theme.selection : hover.hovered ? Theme.raised : "transparent"
  Behavior on color { ColorAnimation { duration: Theme.quick } }

  Rectangle { visible: r.current || r.highlighted; width: 2; height: parent.height; color: Theme.accent }

  Item {
    id: ic
    x: 10
    width: r.icon !== "" || r.iconSource != "" ? 18 : 0
    height: parent.height
    PLabel { anchors.centerIn: parent; visible: r.icon !== ""; text: r.icon; color: r.current ? Theme.accent : Theme.fg }
    Image {
      anchors.centerIn: parent
      visible: r.iconSource != ""
      source: r.iconSource
      sourceSize.width: 36; sourceSize.height: 36
      width: 18; height: 18
    }
  }
  Column {
    anchors.left: ic.right
    anchors.leftMargin: ic.width > 0 ? 10 : 0
    anchors.right: st.left
    anchors.rightMargin: Theme.gap
    anchors.verticalCenter: parent.verticalCenter
    spacing: 1
    PLabel { width: parent.width; text: r.text; color: r.current ? Theme.accent : Theme.fg }
    PLabel { width: parent.width; text: r.detail; visible: r.detail !== ""; color: Theme.muted; font.pixelSize: Theme.small }
  }
  PLabel {
    id: st
    anchors.right: parent.right
    anchors.rightMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    text: r.status
    color: Theme.muted
    font.pixelSize: Theme.small
  }
  HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
  TapHandler { acceptedButtons: Qt.LeftButton; onTapped: r.clicked() }
  TapHandler { acceptedButtons: Qt.RightButton; onTapped: r.rightClicked() }
}
