#!/bin/bash
# Vicinae script command (cachyos-setup, steps/38-desktop.sh).
# @raycast.schemaVersion 1
# @raycast.title Toggle Do Not Disturb
# @raycast.description Silence notifications
# @raycast.mode silent
# @raycast.packageName Desktop

qs -c bar ipc call notifications toggleDnd
