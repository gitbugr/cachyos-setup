#!/bin/bash
# Vicinae script command (cachyos-setup, steps/38-desktop.sh).
# @raycast.schemaVersion 1
# @raycast.title Toggle Idle Lock
# @raycast.description Lock (or not) when idle
# @raycast.mode silent
# @raycast.packageName Desktop

if pkill -x hypridle; then notify-send -u low "No longer locking when idle"; else setsid uwsm app -- hypridle >/dev/null 2>&1 & notify-send -u low "Locking when idle"; fi
