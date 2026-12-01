// Stand-in for Omarchy shell's Style (sizes and fonts) so the dictionary
// plugin runs outside Omarchy (cachyos-setup, steps/85-dictionary.sh).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
  function space(n) { return n }
  readonly property int cornerRadius: 0
  readonly property QtObject font: QtObject {
    readonly property string family: "JetBrainsMono Nerd Font"
    readonly property int caption: 11
    readonly property int body: 13
    readonly property int title: 15
    readonly property int display: 24
  }
  readonly property QtObject spacing: QtObject { readonly property int hairline: 1 }
}
