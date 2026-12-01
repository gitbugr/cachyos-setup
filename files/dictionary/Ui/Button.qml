// Stand-in for Omarchy shell's Button: flat, a quiet border when
// `bordered`, an optional icon, a tooltip-free version of the original.
import QtQuick
import qs.Commons

Rectangle {
  id: b
  property string text: ""
  property string iconText: ""
  property string tooltipText: ""
  property bool bordered: false
  property color foreground: Theme.foreground
  property string fontFamily: Style.font.family
  property int fontSize: Style.font.caption
  property int iconSize: Style.font.body
  property int horizontalPadding: 8
  property int verticalPadding: 4
  signal clicked()
  implicitWidth: row.implicitWidth + horizontalPadding * 2
  implicitHeight: Math.max(24, row.implicitHeight + verticalPadding * 2)
  opacity: enabled ? 1 : 0.4
  color: hover.hovered && enabled ? Qt.alpha(foreground, 0.08) : "transparent"
  border.width: bordered ? 1 : 0
  border.color: Qt.alpha(foreground, 0.24)
  Row {
    id: row
    anchors.centerIn: parent
    spacing: 6
    Text { visible: b.iconText !== ""; text: b.iconText; color: b.foreground; font.family: b.fontFamily; font.pixelSize: b.iconSize; anchors.verticalCenter: parent.verticalCenter }
    Text { visible: b.text !== ""; text: b.text; color: b.foreground; font.family: b.fontFamily; font.pixelSize: b.fontSize; anchors.verticalCenter: parent.verticalCenter }
  }
  HoverHandler { id: hover; cursorShape: b.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
  TapHandler { enabled: b.enabled; onTapped: b.clicked() }
}
