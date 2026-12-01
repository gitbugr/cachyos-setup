// The design system for the bar, its panels, overlays, notifications and the
// launcher: one set of colours (from the current theme's colors.toml, filled
// in by shell.qml), spacing, type sizes and motion, so every surface matches.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
  // From the theme.
  property color fg: "#cdd6f4"
  property color bg: "#1e1e2e"
  property color accent: "#89b4fa"
  readonly property color warn: "#e06c75"

  // Derived.
  readonly property color raised: Qt.tint(bg, Qt.alpha(fg, 0.05))      // cards, hovered rows
  readonly property color sunken: Qt.tint(bg, Qt.alpha("#000000", 0.25)) // fields, tracks
  readonly property color line: Qt.alpha(fg, 0.12)                       // dividers
  readonly property color edge: Qt.alpha(fg, 0.24)                       // card borders
  readonly property color muted: Qt.alpha(fg, 0.55)                      // secondary text
  readonly property color selection: Qt.alpha(accent, 0.16)

  // Type.
  readonly property string font: "JetBrainsMono Nerd Font"
  readonly property int small: 11
  readonly property int size: 12
  readonly property int strong: 13
  readonly property int title: 16

  // Spacing and motion.
  readonly property int gap: 8
  readonly property int pad: 12
  readonly property int rowHeight: 30
  readonly property int quick: 120
}
