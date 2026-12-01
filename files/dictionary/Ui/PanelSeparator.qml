import QtQuick

Rectangle {
  property color foreground: "white"
  width: parent ? parent.width : 100
  height: 1
  color: Qt.alpha(foreground, 0.12)
}
