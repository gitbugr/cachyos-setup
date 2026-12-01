// Stand-in for Omarchy shell's KeyboardPanel: the bordered card the
// dictionary draws in, centred near the top of the screen.
import QtQuick
import qs.Commons

Item {
  id: kp
  property var anchorItem: null
  property var owner: null
  property var bar: null
  property bool open: false
  property bool centerOnBar: true
  property Item focusTarget: null
  property real contentWidth: 420
  property real contentHeight: 300
  default property alias content: inner.data
  function fittedContentWidth(w) { return w }
  function fittedContentHeight(h, max) { return Math.min(h, max) }

  anchors.fill: parent
  visible: open
  onOpenChanged: if (open && focusTarget) Qt.callLater(() => focusTarget.forceActiveFocus())

  Rectangle {
    id: card
    anchors.horizontalCenter: parent.horizontalCenter
    y: 46
    width: kp.contentWidth + 32
    height: kp.contentHeight + 32
    color: Theme.background
    border.width: 1
    border.color: Qt.alpha(Theme.foreground, 0.24)
    MouseArea { anchors.fill: parent }   // clicks inside don't close it
    Flickable {
      x: 16; y: 16
      width: kp.contentWidth
      height: kp.contentHeight
      contentHeight: inner.childrenRect.height
      clip: true
      Item { id: inner; width: parent.width; height: childrenRect.height }
    }
  }
}
