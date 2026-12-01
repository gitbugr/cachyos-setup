// Image picker for themes and backgrounds (cachyos-setup, steps/38-desktop.sh),
// installed as ~/.config/quickshell/picker and run by ~/.local/bin/image-picker
// as `qs -c picker`. Modelled on Omarchy 4.5's image picker
// (shell/plugins/image-picker/ImagePicker.qml, MIT): slanted slices either
// side of a large preview, the selected one 768x475 with a 3 px border, its
// name below. Left/Right or Tab move, typing filters, Enter applies, Esc
// closes. The list is a TSV file of label <tab> image <tab> command, given in
// PICKER_LIST; PICKER_SELECTED names the entry to start on.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
  id: root

  property var entries: []
  property string filterText: ""
  property int selectedIndex: 0
  readonly property var shown: filterText === "" ? entries
    : entries.filter(e => e.label.toLowerCase().indexOf(filterText.toLowerCase()) >= 0)

  readonly property color fg: Quickshell.env("PICKER_FG") || "#cdd6f4"
  readonly property color bg: Quickshell.env("PICKER_BG") || "#1e1e2e"
  readonly property color accent: Quickshell.env("PICKER_ACCENT") || fg

  readonly property int expandedWidth: 768
  readonly property int expandedHeight: 475
  readonly property int sliceWidth: 108
  readonly property int sliceHeight: 432
  readonly property int sliceSpacing: -30
  readonly property int skew: 28

  FileView {
    path: Quickshell.env("PICKER_LIST")
    onLoaded: {
      const want = Quickshell.env("PICKER_SELECTED") || ""
      const list = []
      for (const line of text().split("\n")) {
        const f = line.split("\t")
        if (f.length >= 3 && f[1] !== "") list.push({ label: f[0], image: f[1], command: f[2] })
      }
      root.entries = list
      const i = list.findIndex(e => e.label === want || e.image === want)
      root.selectedIndex = Math.max(0, i)
    }
  }

  function move(step) {
    if (shown.length === 0) return
    selectedIndex = (selectedIndex + step + shown.length) % shown.length
  }
  function apply() {
    const e = shown[selectedIndex]
    if (e) Quickshell.execDetached(["sh", "-c", e.command])
    Qt.quit()
  }
  onFilterTextChanged: selectedIndex = 0

  PanelWindow {
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "image-picker"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

    Item {
      id: carousel
      focus: true
      anchors.centerIn: parent
      anchors.verticalCenterOffset: -30
      width: root.expandedWidth + 13 * (root.sliceWidth + root.sliceSpacing)
      height: root.expandedHeight
      readonly property real step: root.sliceWidth + root.sliceSpacing
      readonly property real previewX: (width - root.expandedWidth) / 2

      Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
          if (root.filterText !== "") root.filterText = ""; else Qt.quit()
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          root.apply()
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
          root.move(-1)
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
          root.move(1)
        } else if (event.key === Qt.Key_Backspace) {
          root.filterText = root.filterText.slice(0, -1)
        } else if (event.text.length === 1 && event.text.charCodeAt(0) >= 32) {
          root.filterText += event.text
        } else {
          return
        }
        event.accepted = true
      }

      Repeater {
        model: root.shown.length
        delegate: Item {
          id: item
          required property int index
          readonly property var entry: root.shown[index]
          readonly property int rel: index - root.selectedIndex
          readonly property bool selected: rel === 0
          visible: Math.abs(rel) <= 7

          x: selected ? carousel.previewX
            : rel < 0 ? carousel.previewX + rel * carousel.step
            : carousel.previewX + root.expandedWidth + root.sliceSpacing + (rel - 1) * carousel.step
          y: selected ? 0 : (root.expandedHeight - root.sliceHeight) / 2
          width: selected ? root.expandedWidth : root.sliceWidth
          height: selected ? root.expandedHeight : root.sliceHeight
          z: selected ? 100 : 50 - Math.abs(rel)

          readonly property real tl: root.skew
          readonly property real tr: width
          readonly property real br: width - root.skew
          readonly property real bl: 0

          Item {
            id: mask
            anchors.fill: parent
            visible: false
            layer.enabled: true
            Shape {
              anchors.fill: parent
              antialiasing: true
              preferredRendererType: Shape.CurveRenderer
              ShapePath {
                fillColor: "white"; strokeColor: "transparent"
                startX: item.tl; startY: 0
                PathLine { x: item.tr; y: 0 }
                PathLine { x: item.br; y: item.height }
                PathLine { x: item.bl; y: item.height }
                PathLine { x: item.tl; y: 0 }
              }
            }
          }

          Item {
            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect {
              maskEnabled: true
              maskSource: mask
              maskThresholdMin: 0.3
              maskSpreadAtMin: 0.3
            }
            Rectangle { anchors.fill: parent; color: root.bg }
            Image {
              anchors.fill: parent
              source: item.entry ? "file://" + item.entry.image : ""
              sourceSize.width: root.expandedWidth * 2
              sourceSize.height: root.expandedHeight * 2
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              smooth: true
            }
            Rectangle {
              anchors.fill: parent
              color: root.bg
              opacity: item.selected ? 0 : 0.42
            }
          }

          Shape {
            anchors.fill: parent
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
              fillColor: "transparent"
              strokeColor: item.selected ? root.accent : Qt.alpha(root.fg, 0.35)
              strokeWidth: item.selected ? 3 : 1
              startX: item.tl; startY: 0
              PathLine { x: item.tr; y: 0 }
              PathLine { x: item.br; y: item.height }
              PathLine { x: item.bl; y: item.height }
              PathLine { x: item.tl; y: 0 }
            }
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: item.selected ? root.apply() : (root.selectedIndex = item.index)
          }
        }
      }
    }

    Text {
      id: label
      anchors.top: carousel.bottom
      anchors.topMargin: 16
      anchors.horizontalCenter: carousel.horizontalCenter
      width: root.expandedWidth
      text: root.shown.length ? root.shown[root.selectedIndex].label : (root.filterText ? "No matches" : "")
      color: root.fg
      style: Text.Outline
      styleColor: Qt.alpha(root.bg, 0.7)
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: 24
      font.weight: Font.DemiBold
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideRight
    }

    Text {
      anchors.top: label.bottom
      anchors.topMargin: 8
      anchors.horizontalCenter: carousel.horizontalCenter
      visible: root.filterText !== ""
      text: root.filterText
      color: root.fg
      opacity: 0.85
      style: Text.Outline
      styleColor: Qt.alpha(root.bg, 0.7)
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: 14
    }
  }
}
