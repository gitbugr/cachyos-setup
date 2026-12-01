// Stand-in for Omarchy shell's Dropdown: the current option; click for the
// list ({value, label} options); `changed(value)` on a pick.
import QtQuick
import qs.Commons

Item {
  id: d
  property var value
  property var options: []
  property bool showLabel: true
  signal changed(var newValue)
  implicitWidth: 120
  implicitHeight: 26
  readonly property var current: options.find(o => o.value === value)
  property bool open: false

  Rectangle {
    anchors.fill: parent
    color: "transparent"
    border.width: 1
    border.color: Qt.alpha(Theme.foreground, 0.24)
    Text {
      x: 8; anchors.verticalCenter: parent.verticalCenter
      width: parent.width - 24; elide: Text.ElideRight
      text: d.current ? d.current.label : String(d.value || "")
      color: Theme.foreground; font.family: Style.font.family; font.pixelSize: Style.font.caption
    }
    Text { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: ""; color: Qt.alpha(Theme.foreground, 0.6); font.family: Style.font.family; font.pixelSize: 9 }
    TapHandler { onTapped: d.open = !d.open }
  }
  Rectangle {
    visible: d.open
    z: 100
    y: d.height + 2
    width: d.width
    height: Math.min(list.contentHeight, 260)
    color: Theme.background
    border.width: 1
    border.color: Qt.alpha(Theme.foreground, 0.24)
    ListView {
      id: list
      anchors.fill: parent
      anchors.margins: 1
      clip: true
      model: d.options
      delegate: Rectangle {
        required property var modelData
        width: list.width; height: 24
        color: modelData.value === d.value ? Qt.alpha(Theme.accent, 0.2) : rowHover.hovered ? Qt.alpha(Theme.foreground, 0.08) : "transparent"
        Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: modelData.label; color: Theme.foreground; font.family: Style.font.family; font.pixelSize: Style.font.caption }
        HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: { d.open = false; if (modelData.value !== d.value) d.changed(modelData.value) } }
      }
    }
  }
}
