// Stand-in for Omarchy shell's Panel: the plugin's root. `controller`
// shows and hides it; `opened` is what the host window follows.
import QtQuick

Item {
  id: root
  property string moduleName: ""
  property string ipcTarget: ""
  property bool manageIpc: false
  property var bar: null
  property bool opened: false
  property QtObject controller: QtObject {
    function show() { root.opened = true }
    function hide() { root.opened = false }
  }
}
