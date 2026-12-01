// Bluetooth (as Omarchy 4.5's panel): on/off, scans while open, devices
// with connect/disconnect (pairs new ones); right-click a paired one to
// forget it.
import QtQuick
import Quickshell
import Quickshell.Bluetooth

BarPopup {
  id: p
  title: "Bluetooth"
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool on: adapter !== null && adapter.enabled
  // Paired and connected devices, plus nearby ones that have a real name
  // (not just an address).
  readonly property var devices: Bluetooth.devices.values
    .filter(d => d.paired || d.connected || (d.name && !/^([0-9A-F]{2}[-:]){5}[0-9A-F]{2}$/i.test(d.name)))
    .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))

  onOpened: if (on) adapter.discovering = true
  onVisibleChanged: if (!visible && adapter && adapter.discovering) adapter.discovering = false

  headerRight: PButton {
    visible: p.adapter !== null
    text: p.on ? "On" : "Off"
    active: p.on
    onClicked: { p.adapter.enabled = !p.adapter.enabled; if (p.adapter.enabled) p.adapter.discovering = true }
  }

  PLabel { text: "No Bluetooth adapter"; visible: p.adapter === null; opacity: 0.7 }
  PLabel { text: "Bluetooth is off"; visible: p.adapter !== null && !p.on; opacity: 0.7 }
  PLabel { text: "Scanning..."; visible: p.on && p.devices.length === 0; opacity: 0.7 }

  Column {
    width: parent.width
    visible: p.on
    Repeater {
      model: p.devices
      PRow {
        required property var modelData
        icon: modelData.connected ? "\u{F00B1}" : ""
        text: modelData.name || modelData.address
        detail: modelData.connected ? "Connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "")
          : modelData.paired ? "Paired" : "Available"
        current: modelData.connected
        status: modelData.state === BluetoothDeviceState.Connecting ? "connecting..."
          : modelData.state === BluetoothDeviceState.Disconnecting ? "disconnecting..."
          : modelData.connected ? "Disconnect" : modelData.paired ? "Connect" : "Pair"
        onClicked: {
          if (modelData.connected) modelData.disconnect()
          else if (modelData.paired) modelData.connect()
          else modelData.pair()
        }
        onRightClicked: if (modelData.paired) modelData.forget()
      }
    }
  }
}
