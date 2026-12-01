# Proactively page out idle app memory on machines under 16 GB RAM, so apps
# you've left open get swapped out while idle instead of during a stall.
# The kernel only reclaims under pressure; files/idle-reclaim asks it to
# reclaim ~1% of the apps' anonymous memory a minute (coldest pages first,
# into zswap and then the swapfile), backing off as soon as apps stall on
# memory and stopping at 50% of RAM available. See files/idle-reclaim.
# Only touches app.slice (apps, terminals, the sandbox VM), never the
# compositor, audio or other session services.
# Watch: journalctl --user -u idle-reclaim -f
# Undo: systemctl --user disable --now idle-reclaim.timer
DESC="Page out idle app memory each minute (machines under 16 GB RAM)"

source "$ROOT/lib/common.sh"

bin="$HOME/.local/bin/idle-reclaim"
units="$HOME/.config/systemd/user"
cg=/sys/fs/cgroup/user.slice/user-$UID.slice/user@$UID.service/app.slice

# IDLE_RECLAIM=auto: machines under 16 GB RAM.
applies() {
  auto_on "$IDLE_RECLAIM" low_ram &&
    [[ -w $cg/memory.reclaim ]] &&
    # swappiness=max (anon-only reclaim) needs a recent kernel.
    echo "1 swappiness=max" > "$cg/memory.reclaim" 2>/dev/null
}

check() {
  cmp -s "$FILES/idle-reclaim" "$bin" &&
    cmp -s "$FILES/idle-reclaim.service" "$units/idle-reclaim.service" &&
    cmp -s "$FILES/idle-reclaim.timer" "$units/idle-reclaim.timer" &&
    systemctl --user is-enabled --quiet idle-reclaim.timer &&
    systemctl --user is-active --quiet idle-reclaim.timer
}

apply() {
  install -Dm755 "$FILES/idle-reclaim" "$bin"
  install -Dm644 "$FILES/idle-reclaim.service" "$units/idle-reclaim.service"
  install -Dm644 "$FILES/idle-reclaim.timer" "$units/idle-reclaim.timer"
  systemctl --user daemon-reload
  systemctl --user enable --now idle-reclaim.timer
  ok "$("$bin")"
}
