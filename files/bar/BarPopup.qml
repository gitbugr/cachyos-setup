// A panel that drops from a bar item: square card, quiet 1 px edge, title
// row with a divider, slides and fades in. Clicking outside closes it.
import QtQuick
import Quickshell
import Quickshell.Hyprland

PopupWindow {
  id: popup
  property var barWindow
  property Item anchorItem: null
  property string title: ""
  property int panelWidth: 340
  default property alias content: col.data
  property alias headerRight: headerRight.data
  signal opened()

  visible: false
  color: "transparent"
  implicitWidth: panelWidth
  implicitHeight: box.implicitHeight + 8
  anchor.window: barWindow
  anchor.rect.x: anchorItem
    ? Math.max(8, Math.min(barWindow.width - implicitWidth - 8, anchorItem.mapToItem(null, 0, 0).x + anchorItem.width / 2 - implicitWidth / 2))
    : 0
  anchor.rect.y: barWindow.height + 4

  function toggle(item) {
    if (visible) { visible = false; return }
    anchorItem = item
    visible = true
    opened()
  }
  function close() { visible = false }

  // Click anywhere else and the panel closes. The grab only takes once the
  // panel's window is actually mapped; the bar is part of it, so clicking
  // another bar item switches panels in one click.
  HyprlandFocusGrab {
    windows: [popup, popup.barWindow]
    active: popup.visible && popup.backingWindowVisible
    onCleared: popup.visible = false
  }

  Rectangle {
    id: box
    width: popup.implicitWidth
    implicitHeight: col.implicitHeight + Theme.pad * 2
    color: Theme.bg
    border.width: 1
    border.color: Theme.edge

    // Open: fade in and drop into place.
    opacity: popup.visible ? 1 : 0
    y: popup.visible ? 0 : -6
    Behavior on opacity { NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }
    Behavior on y { NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }

    Column {
      id: col
      x: Theme.pad; y: Theme.pad
      width: parent.width - Theme.pad * 2
      spacing: Theme.gap

      Item {
        width: parent.width
        height: popup.title !== "" ? 30 : 0
        visible: popup.title !== ""
        PLabel {
          anchors.verticalCenter: parent.verticalCenter
          anchors.verticalCenterOffset: -3
          text: popup.title
          font.pixelSize: Theme.strong
          font.weight: Font.DemiBold
        }
        Row {
          id: headerRight
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.verticalCenterOffset: -3
          spacing: 4
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
      }
    }
  }
}
