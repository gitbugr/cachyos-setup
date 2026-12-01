// One bar per screen (see shell.qml). Every item is a slot that can be
// dragged: press, move a few pixels, drop it among the others in any section.
// A click that doesn't move goes to the item.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray

PanelWindow {
  id: bar
  property var shell
  readonly property color fg: shell.fg
  readonly property color bg: shell.bg

  visible: shell.shown
  anchors { top: true; left: true; right: true }
  implicitHeight: 26
  color: bg

  readonly property string bin: shell.home + "/.local/bin/"
  function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
  function tui(cmd) { run(bin + "tui " + cmd) }

  // ------------------------------------------------------------ dragging --
  property string dragId: ""
  property real dragX: 0
  property string dropSection: ""
  property int dropIndex: -1

  function sectionAt(x) {
    if (x < centerRow.x - 20) return "left"
    if (x > centerRow.x + centerRow.width + 20) return "right"
    return "center"
  }
  function rowFor(s) { return s === "left" ? leftRow : s === "center" ? centerRow : rightRow }
  function indexAt(s, x) {
    const row = rowFor(s)
    const ids = shell.layout[s].filter(id => id !== dragId)
    let i = 0
    for (let c = 0; c < row.children.length; c++) {
      const ch = row.children[c]
      if (!ch.slotId || ch.slotId === dragId) continue
      const mid = row.x + ch.x + ch.width / 2
      if (x > mid) i++
    }
    return Math.min(i, ids.length)
  }
  function updateDrop(x) {
    dragX = x
    dropSection = sectionAt(x)
    dropIndex = indexAt(dropSection, x)
  }
  function finishDrag() {
    if (dragId !== "" && dropSection !== "") {
      const next = Object.assign({}, shell.layout, { left: shell.layout.left.slice(), center: shell.layout.center.slice(), right: shell.layout.right.slice() })
      for (const s of ["left", "center", "right"]) next[s] = next[s].filter(id => id !== dragId)
      next[dropSection].splice(dropIndex, 0, dragId)
      shell.saveLayout(next)
    }
    dragId = ""; dropSection = ""; dropIndex = -1
  }

  component Slot: Item {
    id: slot
    property string slotId
    property Item content: loader.item
    implicitWidth: loader.item ? loader.item.implicitWidth : 0
    implicitHeight: bar.implicitHeight
    opacity: bar.dragId === slotId ? 0.35 : 1

    Loader {
      id: loader
      anchors.verticalCenter: parent.verticalCenter
      sourceComponent: widgets[slot.slotId] || null
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      cursorShape: bar.dragId === slot.slotId ? Qt.ClosedHandCursor : Qt.PointingHandCursor
      property real pressX: 0
      property bool moved: false
      onPressed: m => { pressX = m.x; moved = false }
      onPositionChanged: m => {
        if (!(pressed && (pressedButtons & Qt.LeftButton))) return
        if (!moved && Math.abs(m.x - pressX) > 8) { moved = true; bar.dragId = slot.slotId }
        if (moved) bar.updateDrop(slot.mapToItem(null, m.x, 0).x)
      }
      onReleased: m => {
        if (moved) { bar.finishDrag(); return }
        const c = slot.content
        if (!c) return
        if (m.button === Qt.LeftButton && c.leftClick) c.leftClick(m.x, slot)
        else if (m.button === Qt.RightButton && c.rightClick) c.rightClick(m.x, slot)
        else if (m.button === Qt.MiddleButton && c.middleClick) c.middleClick(m.x, slot)
      }
      onWheel: w => { if (slot.content && slot.content.scroll) slot.content.scroll(w.angleDelta.y) }
    }
  }

  // Where a dragged item will land.
  Rectangle {
    visible: bar.dragId !== "" && bar.dropSection !== ""
    width: 2; height: 16
    anchors.verticalCenter: parent.verticalCenter
    color: shell.accent
    x: {
      if (!visible) return 0
      const row = bar.rowFor(bar.dropSection)
      const kids = []
      for (let c = 0; c < row.children.length; c++) {
        const ch = row.children[c]
        if (ch.slotId && ch.slotId !== bar.dragId) kids.push(ch)
      }
      if (kids.length === 0) return row.x
      if (bar.dropIndex >= kids.length) { const k = kids[kids.length - 1]; return row.x + k.x + k.width }
      return row.x + kids[bar.dropIndex].x - 1
    }
  }

  // Clicking empty bar space closes an open panel.
  MouseArea {
    anchors.fill: parent
    z: -1
    onClicked: { for (const o of [displayPanel, audioPanel, btPanel, wifiPanel, powerPanel, trayManage, notifPanel, remindersPanel]) if (o.visible) o.close() }
  }

  // --------------------------------------------------------------- layout --
  Row {
    id: leftRow
    anchors.left: parent.left
    anchors.leftMargin: 8
    height: parent.height
    Repeater { model: shell.layout.left; Slot { required property string modelData; slotId: modelData } }
  }
  Row {
    id: centerRow
    anchors.horizontalCenter: parent.horizontalCenter
    height: parent.height
    Repeater { model: shell.layout.center; Slot { required property string modelData; slotId: modelData } }
  }
  Row {
    id: rightRow
    anchors.right: parent.right
    anchors.rightMargin: 8
    height: parent.height
    Repeater { model: shell.layout.right; Slot { required property string modelData; slotId: modelData } }
  }

  // -------------------------------------------------------------- widgets --
  component Glyph: Text {
    color: bar.fg
    font.family: shell.fontFamily
    font.pixelSize: shell.fontSize
    verticalAlignment: Text.AlignVCenter
  }
  // An icon with Omarchy's 7.5 px either side.
  component IconItem: Item {
    id: icon
    property alias text: g.text
    property color tint: bar.fg
    implicitWidth: Math.max(12, g.implicitWidth) + 15
    implicitHeight: 26
    Glyph { id: g; anchors.centerIn: parent; color: icon.tint }
  }

  readonly property var widgets: ({
    menu: menuW, workspaces: workspacesW, clock: clockW, tray: trayW,
    dictionary: dictW, layout: layoutW, bluetooth: btW, network: netW,
    audio: audioW, display: displayW, cpu: cpuW, battery: batteryW,
    notifications: notifW, microphone: micW, reminders: remindersW
  })

  Component {
    id: notifW
    IconItem {
      readonly property var n: shell.notifs
      text: n.dnd ? "\u{F009B}" : n.history.length > 0 ? "\u{F009A}" : "\u{F009C}"
      tint: n.dnd ? Theme.warn : bar.fg
      function leftClick(x, slot) { bar.togglePanel(notifPanel, slot) }
      function rightClick() { n.setDnd(!n.dnd) }
    }
  }

  Component {
    id: micW
    IconItem {
      readonly property var src: Pipewire.defaultAudioSource
      readonly property bool muted: src && src.audio ? src.audio.muted : true
      // An app is recording when a capture stream is linked.
      readonly property bool inUse: Pipewire.nodes.values.some(n => n.isStream && n.isSink && n.audio)
      PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
      visible: src !== null
      width: visible ? implicitWidth : 0
      text: muted ? "\u{F036D}" : "\u{F036C}"
      tint: inUse && !muted ? Theme.warn : bar.fg
      function leftClick() { if (src && src.audio) src.audio.muted = !src.audio.muted }
      function rightClick(x, slot) { bar.togglePanel(audioPanel, slot) }
    }
  }

  Component {
    id: remindersW
    IconItem {
      readonly property int count: shell.reminders.pending.length
      visible: count > 0
      width: visible ? implicitWidth : 0
      text: "\u{F051B}" + (count > 1 ? " " + count : "")
      function leftClick(x, slot) { bar.togglePanel(remindersPanel, slot) }
      function rightClick() { shell.reminders.open() }
    }
  }

  Component {
    id: menuW
    IconItem {
      text: ""
      function leftClick() { bar.run("vicinae vicinae://toggle") }
      function rightClick() { bar.run("foot") }
    }
  }

  Component {
    id: workspacesW
    Row {
      id: ws
      readonly property int activeId: Hyprland.focusedMonitor && Hyprland.focusedMonitor.activeWorkspace ? Hyprland.focusedMonitor.activeWorkspace.id : 1
      readonly property var ids: {
        const s = [1, 2, 3, 4, 5]
        for (const w of Hyprland.workspaces.values) if (w.id > 0 && s.indexOf(w.id) < 0) s.push(w.id)
        return s.sort((a, b) => a - b)
      }
      function occupied(id) {
        for (const w of Hyprland.workspaces.values) if (w.id === id) return w.toplevels.values.length > 0
        return false
      }
      readonly property int cell: 21
      function leftClick(x) {
        const id = ids[Math.floor(x / cell)]
        if (id !== undefined) bar.run("hyprctl dispatch 'hl.dsp.focus({ workspace = " + id + " })'")
      }
      function scroll(d) { bar.run("hyprctl dispatch 'hl.dsp.focus({ workspace = \"e" + (d > 0 ? "-1" : "+1") + "\" })'") }
      Repeater {
        model: ws.ids
        Item {
          required property int modelData
          width: ws.cell; height: 26
          Glyph {
            anchors.centerIn: parent
            text: modelData === ws.activeId ? "\u{F14FB}" : (modelData === 10 ? "0" : String(modelData))
            opacity: modelData === ws.activeId || ws.occupied(modelData) ? 1 : 0.5
          }
        }
      }
    }
  }

  Component {
    id: clockW
    Item {
      property bool alt: false
      implicitWidth: t.implicitWidth + 18
      implicitHeight: 26
      SystemClock { id: clock; precision: SystemClock.Minutes }
      function week(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
        const day = t.getUTCDay() || 7
        t.setUTCDate(t.getUTCDate() + 4 - day)
        return Math.ceil(((t - new Date(Date.UTC(t.getUTCFullYear(), 0, 1))) / 86400000 + 1) / 7)
      }
      Glyph {
        id: t
        anchors.centerIn: parent
        text: parent.alt
          ? Qt.formatDate(clock.date, "dd MMMM") + " W" + parent.week(clock.date) + " " + Qt.formatDate(clock.date, "yyyy")
          : Qt.formatDateTime(clock.date, "dddd HH:mm")
      }
      function leftClick() { alt = !alt }
    }
  }

  Component {
    id: trayW
    Row {
      id: tray
      property bool open: false
      readonly property var all: SystemTray.items.values
      readonly property var pinnedIds: shell.layout.trayPinned || []
      readonly property var hiddenIds: shell.layout.trayHidden || []
      readonly property var pinned: all.filter(i => pinnedIds.indexOf(i.id) >= 0)
      readonly property var drawer: all.filter(i => pinnedIds.indexOf(i.id) < 0 && hiddenIds.indexOf(i.id) < 0)
      readonly property var shownItems: (open ? drawer : []).concat(pinned)
      IconItem {
        id: chevron
        text: tray.open ? "\uf054" : "\uf053"
      }
      Repeater {
        model: tray.shownItems
        Item {
          required property var modelData
          width: 29; height: 26
          IconImage { anchors.centerIn: parent; implicitSize: 12; source: modelData.icon }
        }
      }
      // The arrow opens the drawer (right-click: pin/hide apps); an icon
      // activates its app (right-click: the app's menu).
      function itemAt(x) {
        if (x < chevron.width) return null
        const i = Math.floor((x - chevron.width) / 29)
        return i < shownItems.length ? shownItems[i] : null
      }
      function leftClick(x) {
        const it = itemAt(x)
        if (it) it.activate(); else if (x < chevron.width) open = !open
      }
      function rightClick(x, slot) {
        const it = itemAt(x)
        if (it) { if (it.hasMenu) { const pt = slot.mapToItem(null, x, 26); it.display(bar, pt.x, pt.y) } }
        else bar.togglePanel(trayManage, slot)
      }
    }
  }

  Component {
    id: dictW
    // The book: the dictionary (DICTIONARY=yes) if it's installed, else
    // the LOOKUP_DEEPLINK command; right-click is the other one. Hidden when
    // neither is set up.
    IconItem {
      id: lookupItem
      property bool hasDictionary: false
      property bool hasLookup: false
      visible: hasDictionary || hasLookup
      width: visible ? implicitWidth : 0
      text: "\u{F05DA}"
      Process {
        running: true
        command: ["sh", "-c", "test -f \"$HOME/.config/quickshell/dictionary/shell.qml\" && echo d; test -x \"$HOME/.local/bin/lookup-selection\" && echo l; true"]
        stdout: StdioCollector {
          onStreamFinished: { lookupItem.hasDictionary = this.text.indexOf("d") >= 0; lookupItem.hasLookup = this.text.indexOf("l") >= 0 }
        }
      }
      function leftClick() { bar.run(hasDictionary ? "qs -c dictionary ipc call dictionary toggle" : bar.bin + "lookup-selection") }
      function rightClick() { bar.run(hasDictionary && hasLookup ? bar.bin + "lookup-selection" : bar.bin + "dictionary-lookup") }
    }
  }

  Component {
    id: layoutW
    IconItem {
      id: kb
      property string name: ""
      text: name.slice(0, 2).toLowerCase()
      Process {
        running: true
        command: ["sh", "-c", "hyprctl devices -j | jq -r '[.keyboards[] | select(.main)][0].active_keymap'"]
        stdout: StdioCollector { onStreamFinished: kb.name = this.text.trim() }
      }
      Connections {
        target: Hyprland
        function onRawEvent(e) { if (e.name === "activelayout") kb.name = e.data.split(",").slice(1).join(",") }
      }
      function leftClick() { bar.run("hyprctl switchxkblayout all next") }
    }
  }

  Component {
    id: btW
    IconItem {
      readonly property var adapter: Bluetooth.defaultAdapter
      readonly property int connected: Bluetooth.devices.values.filter(d => d.connected).length
      visible: adapter !== null
      width: visible ? implicitWidth : 0
      text: !adapter || !adapter.enabled ? "\u{F00B2}" : connected > 0 ? "\u{F00B1}" : ""
      function leftClick(x, slot) { bar.togglePanel(btPanel, slot) }
      function rightClick() { bar.tui("bluetui") }
    }
  }

  Component {
    id: netW
    IconItem {
      id: net
      property string state: "none"
      property int signal: 0
      readonly property var bars: ["\u{F092F}", "\u{F091F}", "\u{F0922}", "\u{F0925}", "\u{F0928}"]
      text: state === "wifi" ? bars[Math.min(4, Math.floor(signal / 20))] : state === "ethernet" ? "\u{F0002}" : "\u{F092E}"
      Process {
        id: poll
        command: ["sh", "-c", "s=$(nmcli -t -f TYPE,STATE device 2>/dev/null); "
          + "if echo \"$s\" | grep -q '^wifi:connected'; then echo wifi $(awk 'NR==3{print int($3*100/70)}' /proc/net/wireless); "
          + "elif echo \"$s\" | grep -q '^ethernet:connected'; then echo ethernet; else echo none; fi"]
        stdout: StdioCollector {
          onStreamFinished: { const f = this.text.trim().split(" "); net.state = f[0]; net.signal = parseInt(f[1] || "0") }
        }
      }
      Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: poll.running = true }
      function leftClick(x, slot) { bar.togglePanel(wifiPanel, slot) }
      function rightClick() { bar.tui("impala") }
    }
  }

  Component {
    id: audioW
    IconItem {
      readonly property var sink: Pipewire.defaultAudioSink
      readonly property real vol: sink && sink.audio ? sink.audio.volume : 0
      readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
      PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
      text: muted ? "" : vol < 0.34 ? "" : vol < 0.67 ? "" : ""
      function leftClick(x, slot) { bar.togglePanel(audioPanel, slot) }
      function rightClick() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted }
      function middleClick() { bar.tui("wiremix") }
      function scroll(d) { if (sink && sink.audio) sink.audio.volume = Math.max(0, Math.min(1, vol + (d > 0 ? 0.05 : -0.05))) }
    }
  }

  Component {
    id: displayW
    IconItem {
      id: disp
      text: "\u{F0379}"
      function leftClick(x, slot) { bar.togglePanel(displayPanel, slot) }
    }
  }

  Component {
    id: cpuW
    IconItem {
      text: "\u{F035B}"
      function leftClick() { bar.tui("btop") }
    }
  }

  Component {
    id: batteryW
    IconItem {
      readonly property var dev: UPower.displayDevice
      readonly property real pct: dev ? (dev.percentage > 1 ? dev.percentage : dev.percentage * 100) : 0
      readonly property bool charging: dev && dev.state === UPowerDeviceState.Charging
      readonly property bool full: dev && dev.state === UPowerDeviceState.FullyCharged
      readonly property var normal: ["\u{F007A}", "\u{F007B}", "\u{F007C}", "\u{F007D}", "\u{F007E}", "\u{F007F}", "\u{F0080}", "\u{F0081}", "\u{F0082}", "\u{F0079}"]
      readonly property var charge: ["\u{F089C}", "\u{F0086}", "\u{F0087}", "\u{F0088}", "\u{F089D}", "\u{F0089}", "\u{F089E}", "\u{F008A}", "\u{F008B}", "\u{F0085}"]
      readonly property int step: Math.max(0, Math.min(9, Math.floor(pct / 10)))
      visible: dev && dev.isLaptopBattery !== false
      text: full ? "\u{F0085}" : charging ? charge[step] : normal[step]
      tint: !charging && pct <= 20 ? "#a55555" : bar.fg
      function leftClick(x, slot) { bar.togglePanel(powerPanel, slot) }
      function rightClick() { bar.run("vicinae vicinae://toggle") }
    }
  }

  // One panel at a time: close any other first (their focus grabs would
  // otherwise close the new one at once), then open this one.
  function togglePanel(panel, slot) {
    const all = [displayPanel, audioPanel, btPanel, wifiPanel, powerPanel, trayManage, notifPanel, remindersPanel]
    if (panel.visible) { panel.close(); return }
    let closed = false
    for (const o of all) if (o !== panel && o.visible) { o.close(); closed = true }
    if (closed) { pendingPanel = panel; pendingSlot = slot; openLater.restart() } else panel.toggle(slot)
  }
  property var pendingPanel: null
  property var pendingSlot: null
  Timer { id: openLater; interval: 150; onTriggered: if (bar.pendingPanel) { bar.pendingPanel.toggle(bar.pendingSlot); bar.pendingPanel = null } }

  function slotFor(id) {
    for (const row of [leftRow, centerRow, rightRow])
      for (let c = 0; c < row.children.length; c++)
        if (row.children[c].slotId === id) return row.children[c]
    return null
  }
  Connections {
    target: shell
    function onPanelRequested(name) {
      if (bar.screen !== Quickshell.screens[0]) return
      const map = { display: [displayPanel, "display"], audio: [audioPanel, "audio"], bluetooth: [btPanel, "bluetooth"],
                    network: [wifiPanel, "network"], battery: [powerPanel, "battery"], tray: [trayManage, "tray"],
                    notifications: [notifPanel, "notifications"], reminders: [remindersPanel, "reminders"] }
      const m = map[name]
      if (m) bar.togglePanel(m[0], bar.slotFor(m[1]))
    }
  }

  DisplayPanel { id: displayPanel; barWindow: bar }
  AudioPanel { id: audioPanel; barWindow: bar }
  BluetoothPanel { id: btPanel; barWindow: bar }
  WifiPanel { id: wifiPanel; barWindow: bar }
  PowerPanel { id: powerPanel; barWindow: bar }
  TrayManage { id: trayManage; barWindow: bar; shell: bar.shell }
  NotificationsPanel { id: notifPanel; barWindow: bar; notifs: bar.shell.notifs }
  RemindersPanel { id: remindersPanel; barWindow: bar; reminders: bar.shell.reminders }
}
