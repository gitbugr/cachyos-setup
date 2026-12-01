// The dictionary (github.com/gitbugr/omarchy-dictionary: 23 Wiktionary
// editions, offline Webster's 1913) running outside Omarchy, as
// `qs -c dictionary` (cachyos-setup, steps/85-dictionary.sh). Commons/ and
// Ui/ stand in for the Omarchy shell parts it uses; the plugin itself is
// copied into plugin/ by the step.
//   qs -c dictionary ipc call dictionary toggle | close | search <word>
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import "plugin" as Dict

ShellRoot {
  PanelWindow {
    id: win
    screen: {
      const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
      return Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0]
    }
    visible: dict.opened
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dictionary"
    WlrLayershell.keyboardFocus: dict.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; onClicked: dict.close() }

    Dict.Panel {
      id: dict
      anchors.fill: parent
      // The plugin's footer offers to install its hotkey script; the setup
      // step does that, so tell it it's there.
      hostWidget: QtObject { property string installStatus: "installed"; property string installMessage: "" }
      onOpenedChanged: if (opened) Theme.reload()
    }
  }

  IpcHandler {
    target: "dictionary"
    function toggle(): void { dict.toggle() }
    function close(): void { dict.close() }
    function search(word: string): void { dict.openFromHotkey(); dict.search(word) }
  }
}
