#!/bin/bash
# Vicinae script command (cachyos-setup, steps/38-desktop.sh).
# @raycast.schemaVersion 1
# @raycast.title Battery & Power Profile
# @raycast.description Charge, power profile, CPU and memory
# @raycast.mode silent
# @raycast.packageName Desktop

qs -c bar ipc call bar panel battery
