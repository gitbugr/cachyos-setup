#!/bin/bash
# Vicinae script command (cachyos-setup, steps/38-desktop.sh).
# @raycast.schemaVersion 1
# @raycast.title Toggle Top Bar
# @raycast.description Hide or show the bar
# @raycast.mode silent
# @raycast.packageName Desktop

qs -c bar ipc call bar toggle
