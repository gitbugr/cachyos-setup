// A thin slider, 0..1, with a square handle; `moved` while dragging,
// clicking or scrolling. `enabled: false` makes it a plain meter.
import QtQuick

Item {
  id: s
  property real value: 0
  signal moved(real v)
  implicitHeight: 14
  readonly property real v: Math.max(0, Math.min(1, value))
  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width; height: 4
    color: Theme.sunken
    Rectangle { width: parent.width * s.v; height: parent.height; color: Theme.accent }
  }
  Rectangle {
    visible: s.enabled
    width: 10; height: 10
    anchors.verticalCenter: parent.verticalCenter
    x: Math.max(0, Math.min(parent.width - width, parent.width * s.v - width / 2))
    color: Theme.fg
  }
  MouseArea {
    anchors.fill: parent
    enabled: s.enabled
    cursorShape: Qt.PointingHandCursor
    function at(x) { return Math.max(0, Math.min(1, x / width)) }
    onPressed: m => s.moved(at(m.x))
    onPositionChanged: m => { if (pressed) s.moved(at(m.x)) }
    onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
  }
}
