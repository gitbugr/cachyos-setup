#!/bin/bash
# Vicinae script command (cachyos-setup, steps/38-desktop.sh).
# @raycast.schemaVersion 1
# @raycast.title Toggle Nightlight
# @raycast.description Warmer screen colours
# @raycast.mode silent
# @raycast.packageName Desktop

if pkill -x hyprsunset; then notify-send -u low "Nightlight off"; else setsid uwsm app -- hyprsunset -t 4000 >/dev/null 2>&1 & notify-send -u low "Nightlight on"; fi
