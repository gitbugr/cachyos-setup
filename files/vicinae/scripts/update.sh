#!/bin/bash
# Vicinae script command (cachyos-setup, steps/38-desktop.sh).
# @raycast.schemaVersion 1
# @raycast.title Update System
# @raycast.description Update every package (paru -Syu)
# @raycast.mode silent
# @raycast.packageName Desktop

setsid "$HOME/.local/bin/tui" bash -c 'paru -Syu; echo; read -rsn1 -p "Done. Press any key to close."' >/dev/null 2>&1 &
