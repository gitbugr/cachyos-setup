// Notifications (as Omarchy 4.5's notifications plugin, in place of mako):
// popups in the top-right, identical ones merged with a count, inline action
// buttons, Do Not Disturb (urgent ones still show), and a history the bar's
// bell opens. Keys (binds.lua): Super + , dismiss, + Shift all, + Alt
// invoke, + Shift + Alt restore the last one, + Ctrl Do Not Disturb.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications

Scope {
  id: root
  property bool dnd: false
  property var popups: []      // {n, count, key}
  property var history: []     // newest first: {appName, summary, body, icon, time}
  readonly property int maxHistory: 50

  NotificationServer {
    id: server
    keepOnReload: true
    actionsSupported: true
    bodySupported: true
    bodyMarkupSupported: true
    imageSupported: true
    persistenceSupported: true
    onNotification: n => root.add(n)
  }

  function keyOf(n) { return n.appName + "\u0001" + n.summary + "\u0001" + n.body }
  function add(n) {
    n.tracked = true
    history = [{ appName: n.appName, summary: n.summary, body: n.body, icon: n.image || n.appIcon, time: new Date() }]
      .concat(history).slice(0, maxHistory)
    if (dnd && n.urgency !== NotificationUrgency.Critical) return
    const k = keyOf(n)
    const same = popups.find(p => p.key === k)
    if (same) { same.n.dismiss(); same.n = n; same.count += 1; popups = popups.slice(); return }
    popups = [{ n: n, count: 1, key: k }].concat(popups).slice(0, 5)
    n.closed.connect(() => { popups = popups.filter(p => p.n !== n) })
  }
  function dismissLast() { if (popups.length) popups[0].n.dismiss() }
  function dismissAll() { for (const p of popups.slice()) p.n.dismiss() }
  function invokeLast() {
    if (!popups.length) return
    const n = popups[0].n
    const def = n.actions.find(a => a.identifier === "default") || n.actions[0]
    if (def) def.invoke(); else n.dismiss()
  }
  function restoreLast() {
    const h = history[0]
    if (h) Quickshell.execDetached(["notify-send", "-a", h.appName || "Notification", h.summary, h.body])
  }
  function setDnd(on) {
    dnd = on
    Quickshell.execDetached(["notify-send", "-u", "low", "-a", "Notifications", on ? "Silenced notifications" : "Enabled notifications"])
  }
  function clearHistory() { history = [] }

  IpcHandler {
    target: "notifications"
    function dismiss(): void { root.dismissLast() }
    function dismissAll(): void { root.dismissAll() }
    function invoke(): void { root.invokeLast() }
    function restore(): void { root.restoreLast() }
    function toggleDnd(): void { root.setDnd(!root.dnd) }
  }

  PanelWindow {
    id: win
    screen: {
      const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
      return Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0]
    }
    visible: root.popups.length > 0
    anchors { top: true; right: true }
    margins { top: 10; right: 20 }
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "notifications"
    color: "transparent"
    implicitWidth: 420
    implicitHeight: Math.max(1, stack.implicitHeight)

    Column {
      id: stack
      width: parent.width
      spacing: 10
      Repeater {
        model: root.popups
        Rectangle {
          id: card
          required property var modelData
          readonly property var n: modelData.n
          width: stack.width
          implicitHeight: body.implicitHeight + 20
          color: Theme.bg
          border.width: 2
          border.color: n.urgency === NotificationUrgency.Critical ? Theme.warn : Theme.accent

          Timer {
            running: card.n.urgency !== NotificationUrgency.Critical && !hover.hovered
            interval: card.n.expireTimeout > 0 ? card.n.expireTimeout : 5000
            onTriggered: card.n.expire()
          }
          HoverHandler { id: hover }
          TapHandler {
            onTapped: {
              const def = card.n.actions.find(a => a.identifier === "default")
              if (def) def.invoke(); else card.n.dismiss()
            }
          }

          Row {
            id: body
            x: 15; y: 10
            width: parent.width - 30
            spacing: 12
            IconImage {
              visible: source != ""
              implicitSize: 32
              source: card.n.image || (card.n.appIcon ? Quickshell.iconPath(card.n.appIcon, true) : "")
            }
            Column {
              width: parent.width - (card.n.image || card.n.appIcon ? 44 : 0)
              spacing: 4
              Item {
                width: parent.width; height: title.implicitHeight
                PLabel {
                  id: title
                  width: parent.width - 20
                  text: card.n.summary + (card.modelData.count > 1 ? "  (" + card.modelData.count + ")" : "")
                  font.pixelSize: 14; font.bold: true
                }
                PLabel {
                  anchors.right: parent.right
                  text: ""; opacity: 0.6
                  TapHandler { onTapped: card.n.dismiss() }
                }
              }
              PLabel {
                width: parent.width
                visible: text !== ""
                text: card.n.body
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: 6
                font.pixelSize: 13
                opacity: 0.85
              }
              Row {
                spacing: 6
                visible: card.n.actions.filter(a => a.identifier !== "default").length > 0
                Repeater {
                  model: card.n.actions.filter(a => a.identifier !== "default")
                  PButton { required property var modelData; text: modelData.text; onClicked: modelData.invoke() }
                }
              }
            }
          }
        }
      }
    }
  }
}
