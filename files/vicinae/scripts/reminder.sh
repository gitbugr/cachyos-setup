#!/bin/bash
# Vicinae script command (cachyos-setup, steps/38-desktop.sh).
# @raycast.schemaVersion 1
# @raycast.title New Reminder
# @raycast.description Remind me about something later
# @raycast.mode silent
# @raycast.packageName Desktop

qs -c bar ipc call overlay reminder
