// Stand-in for Omarchy shell's Dropdown: the current option; click for the
// list ({value, label} options); `changed(value)` on a pick. The list is
// drawn on a layer over the whole window, so nothing in the panel covers it;
// a click anywhere else closes it. Arrows + Enter work while it's open.
import QtQuick
import QtQuick.Window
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
  property int hovered: -1
  readonly property Item overlay: Window.window ? Window.window.contentItem : null

  function pick(v) { open = false; if (v !== value) changed(v) }
  function toggle() {
    if (!open && overlay) {
      const p = d.mapToItem(overlay, 0, d.height + 2)
      // Open upwards if there's no room below.
      const h = Math.min(options.length * 24 + 2, 300)
      list.x = Math.min(p.x, overlay.width - list.width - 8)
      list.y = p.y + h > overlay.height - 8 ? p.y - d.height - 4 - h : p.y
      hovered = Math.max(0, options.findIndex(o => o.value === value))
    }
    open = !open
    if (open) Qt.callLater(() => { view.positionViewAtIndex(hovered, ListView.Contain); keys.forceActiveFocus() })
  }

  Rectangle {
    anchors.fill: parent
    color: tap.pressed ? Qt.alpha(Theme.foreground, 0.08) : "transparent"
    border.width: 1
    border.color: d.open ? Theme.accent : Qt.alpha(Theme.foreground, 0.24)
    Text {
      x: 8; anchors.verticalCenter: parent.verticalCenter
      width: parent.width - 26; elide: Text.ElideRight
      text: d.current ? d.current.label : String(d.value || "")
      color: Theme.foreground; font.family: Style.font.family; font.pixelSize: Style.font.caption
    }
    Text {
      anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
      text: d.open ? "" : ""
      color: Qt.alpha(Theme.foreground, 0.6); font.family: Style.font.family; font.pixelSize: 9
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: d.toggle() }
  }

  // Click-away catcher, under the list, over everything else.
  MouseArea {
    parent: d.overlay
    visible: d.open
    anchors.fill: parent
    z: 9998
    onClicked: d.open = false
  }

  Rectangle {
    id: list
    parent: d.overlay
    visible: d.open
    z: 9999
    width: Math.max(d.width, 160)
    height: Math.min(d.options.length * 24 + 2, 300)
    color: Theme.background
    border.width: 1
    border.color: Qt.alpha(Theme.foreground, 0.24)

    Item {
      id: keys
      focus: d.open
      Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) d.open = false
        else if (e.key === Qt.Key_Down) d.hovered = Math.min(d.options.length - 1, d.hovered + 1)
        else if (e.key === Qt.Key_Up) d.hovered = Math.max(0, d.hovered - 1)
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (d.options[d.hovered]) d.pick(d.options[d.hovered].value) }
        else return
        view.positionViewAtIndex(d.hovered, ListView.Contain)
        e.accepted = true
      }
    }

    ListView {
      id: view
      anchors.fill: parent
      anchors.margins: 1
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      model: d.options
      delegate: Rectangle {
        required property var modelData
        required property int index
        width: view.width - (bar.visible ? 6 : 0); height: 24
        color: index === d.hovered ? Qt.alpha(Theme.accent, 0.18) : "transparent"
        Rectangle { visible: modelData.value === d.value; width: 2; height: parent.height; color: Theme.accent }
        Text {
          x: 10; anchors.verticalCenter: parent.verticalCenter
          text: modelData.label
          color: modelData.value === d.value ? Theme.accent : Theme.foreground
          font.family: Style.font.family; font.pixelSize: Style.font.caption
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) d.hovered = index }
        TapHandler { onTapped: d.pick(modelData.value) }
      }
      // A thin scroll indicator.
      Rectangle {
        id: bar
        visible: view.contentHeight > view.height
        anchors.right: parent.right
        width: 3
        y: view.visibleArea.yPosition * view.height
        height: view.visibleArea.heightRatio * view.height
        color: Qt.alpha(Theme.foreground, 0.3)
      }
    }
  }
}
