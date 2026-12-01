// Wi-Fi (as Omarchy 4.5's network panel): on/off, rescan, the networks with
// their signal; click one to connect (a password field opens for a new
// secured network) or, if connected, to disconnect. Through nmcli.
import QtQuick
import Quickshell
import Quickshell.Io

BarPopup {
  id: p
  title: "Wi-Fi"
  property bool radioOn: true
  property var networks: []      // {ssid, signal, secure, inUse, known}
  property string ethernet: ""
  property string asking: ""     // SSID waiting for a password
  property string busy: ""
  readonly property var bars: ["\u{F092F}", "\u{F091F}", "\u{F0922}", "\u{F0925}", "\u{F0928}"]

  // Cached networks at once, then a rescan in the background.
  onOpened: { asking = ""; refresh(false); rescanLater.restart() }
  Timer { id: rescanLater; interval: 300; onTriggered: p.refresh(true) }

  function refresh(rescan) {
    lister.command = ["sh", "-c",
      "nmcli -t -f WIFI radio; nmcli -t -f NAME connection show | sed 's/^/known:/'; "
      + "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device | awk -F: '$2==\"ethernet\" && $3==\"connected\" {print \"eth:\" $4} $2==\"wifi\" && $3==\"connected\" {print \"active:\" $4}'; "
      + "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan " + (rescan ? "yes" : "no")]
    lister.running = true
  }
  Process {
    id: lister
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = this.text.split("\n")
        p.radioOn = lines[0].trim() === "enabled"
        const known = {}, seen = {}, list = []
        let active = ""
        p.ethernet = ""
        for (const l of lines.slice(1)) {
          if (l.startsWith("known:")) { known[l.slice(6)] = true; continue }
          if (l.startsWith("eth:")) { p.ethernet = l.slice(4); continue }
          if (l.startsWith("active:")) { active = l.slice(7); continue }
          // IN-USE:SIGNAL:SECURITY:SSID (SSID last, may contain escaped colons)
          const m = l.match(/^(\*| ):(\d+):([^:]*):(.*)$/)
          if (!m) continue
          const ssid = m[4].replace(/\\:/g, ":")
          if (!ssid || seen[ssid]) continue
          seen[ssid] = true
          list.push({ ssid: ssid, signal: parseInt(m[2]), secure: m[3] !== "" && m[3] !== "--", inUse: m[1] === "*", known: false })
        }
        for (const n of list) { n.known = !!known[n.ssid]; n.inUse = n.inUse || n.ssid === active }
        list.sort((a, b) => (b.inUse - a.inUse) || (b.known - a.known) || (b.signal - a.signal))
        p.networks = list
      }
    }
  }
  Process {
    id: action
    stdout: StdioCollector {}
    stderr: StdioCollector { id: err }
    onExited: code => {
      if (code !== 0 && p.busy !== "") Quickshell.execDetached(["notify-send", "Wi-Fi", "Couldn't connect to " + p.busy + (err.text ? ": " + err.text.trim() : "")])
      p.busy = ""
      p.refresh(false)
    }
  }
  function nm(args, label) { busy = label || ""; action.command = ["nmcli"].concat(args); action.running = true }

  function pick(n) {
    if (n.inUse) nm(["connection", "down", "id", n.ssid])
    else if (n.known) nm(["connection", "up", "id", n.ssid], n.ssid)
    else if (n.secure) { asking = n.ssid; pw.text = ""; pw.forceActiveFocus() }
    else nm(["device", "wifi", "connect", n.ssid], n.ssid)
  }

  headerRight: [
    PButton { text: "Rescan"; visible: p.radioOn; onClicked: p.refresh(true) },
    PButton {
      text: p.radioOn ? "On" : "Off"
      active: p.radioOn
      onClicked: { Quickshell.execDetached(["nmcli", "radio", "wifi", p.radioOn ? "off" : "on"]); p.radioOn = !p.radioOn; refreshLater.restart() }
    }
  ]
  Timer { id: refreshLater; interval: 3000; onTriggered: p.refresh(true) }

  PRow {
    visible: p.ethernet !== ""
    icon: "\u{F0002}"
    text: "Ethernet"
    detail: p.ethernet
    current: true
  }
  PLabel { text: "Wi-Fi is off"; visible: !p.radioOn; opacity: 0.7 }
  PLabel { text: p.busy !== "" ? "Connecting to " + p.busy + "..." : ""; visible: p.busy !== ""; opacity: 0.7 }

  Column {
    width: parent.width
    visible: p.radioOn
    Repeater {
      model: p.networks.slice(0, 12)
      Column {
        required property var modelData
        width: parent.width
        PRow {
          icon: p.bars[Math.min(4, Math.floor(modelData.signal / 20))]
          text: modelData.ssid
          detail: modelData.inUse ? "Connected" : modelData.known ? "Saved" : modelData.secure ? "Secured" : "Open"
          current: modelData.inUse
          status: (modelData.secure ? " " : "") + modelData.signal + "%"
          onClicked: p.pick(modelData)
          onRightClicked: if (modelData.known) p.nm(["connection", "delete", "id", modelData.ssid])
        }
        Rectangle {
          visible: p.asking === modelData.ssid
          width: parent.width; height: visible ? 30 : 0
          color: "transparent"
          border.width: 1; border.color: Theme.accent
          TextInput {
            id: pw
            anchors.fill: parent; anchors.margins: 7
            color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.size
            echoMode: TextInput.Password
            clip: true
            onAccepted: { p.nm(["device", "wifi", "connect", modelData.ssid, "password", text], modelData.ssid); p.asking = "" }
            Keys.onEscapePressed: p.asking = ""
            PLabel { visible: !pw.text; text: "Password for " + modelData.ssid; opacity: 0.5; anchors.verticalCenter: parent.verticalCenter }
          }
        }
      }
    }
  }
}
