# Swap for machines under 16 GB of RAM: zswap in front of a disk swapfile
# instead of CachyOS's zram (as on the Omarchy install).
#
# zram is swap that lives in RAM: swapped pages still occupy memory
# (compressed ~2:1) and nothing ever reaches disk. On 8 GB with a browser and
# a Docker Sandboxes VM, the VM's idle pages held ~2 GB of real RAM. zswap is
# a compressed cache in front of a disk swapfile: recent pages stay
# compressed in RAM and cold ones are written out, freeing the memory.
#
# CachyOS specifics: the installer creates no swap at all, so this makes a
# btrfs swapfile in its own subvolume (/swap, kept out of snapshots), turns
# zram off by replacing cachyos-settings' zram-generator.conf, and puts the
# zswap parameters on the kernel command line through limine-entry-tool.
#
# Needs a reboot: zram is only dropped and the cmdline only read at boot.
# Undo: sudo swapoff /swap/swapfile; remove its fstab line; sudo rm
#   /etc/systemd/zram-generator.conf /etc/limine-entry-tool.d/30-zswap.conf
#   /etc/sysctl.d/99-zz-zswap-sysctl.conf; sudo systemctl disable zswap-enable;
#   sudo limine-update; reboot.
DESC="zswap + disk swapfile instead of zram (machines under 16 GB RAM)"

source "$ROOT/lib/common.sh"

zram_dst=/etc/systemd/zram-generator.conf
sysctl_dst=/etc/sysctl.d/99-zz-zswap-sysctl.conf
unit_dst=/etc/systemd/system/zswap-enable.service
cmdline_dst=/etc/limine-entry-tool.d/30-zswap.conf
cmdline='KERNEL_CMDLINE[default]+=" zswap.enabled=1 zswap.compressor=zstd zswap.shrinker_enabled=1"'
swapfile=/swap/swapfile

# A "16 GB" machine reports ~15.3-15.6 GiB, so cut at 15 GiB.
ram_kib() { awk '/^MemTotal:/ {print $2}' /proc/meminfo; }
low_memory() { (( $(ram_kib) < 15 * 1024 * 1024 )); }
zram_active() { grep -q '^/dev/zram' /proc/swaps; }
swapfile_active() { awk -v f="$swapfile" '$1 == f {x = 1} END {exit !x}' /proc/swaps; }
root_is_btrfs() { [[ $(findmnt -no FSTYPE /) == btrfs ]]; }

# ZSWAP=auto: machines under 16 GB RAM. Needs btrfs root and Limine.
applies() { auto_on "$ZSWAP" low_ram && root_is_btrfs && command -v limine-update >/dev/null; }

check() {
  cmp -s "$FILES/zram-off.conf" "$zram_dst" &&
    cmp -s "$FILES/99-zz-zswap-sysctl.conf" "$sysctl_dst" &&
    cmp -s "$FILES/zswap-enable.service" "$unit_dst" &&
    cmp -s <(echo "$cmdline") "$cmdline_dst" &&
    systemctl is-enabled --quiet zswap-enable.service &&
    grep -q "^$swapfile " /etc/fstab &&
    swapfile_active &&
    [[ $(cat /sys/module/zswap/parameters/enabled) == Y ]] &&
    ! zram_active &&
    [[ $(sysctl -n vm.swappiness) == 100 ]]
}

make_swapfile() {
  [[ -f $swapfile ]] && return 0
  # Size: RAM rounded up to whole GiB (as Omarchy's hibernation-sized file).
  local gib=$(( ($(ram_kib) + 1024 * 1024 - 1) / (1024 * 1024) ))
  sudo btrfs subvolume create /swap
  sudo btrfs filesystem mkswapfile --size "${gib}g" --uuid clear "$swapfile"
  ok "created ${gib} GiB $swapfile"
}

apply() {
  make_swapfile
  grep -q "^$swapfile " /etc/fstab ||
    echo "$swapfile none swap defaults,pri=10 0 0" | sudo tee -a /etc/fstab >/dev/null
  swapfile_active || sudo swapon "$swapfile"

  sudo install -Dm644 "$FILES/zram-off.conf" "$zram_dst"
  sudo install -Dm644 "$FILES/99-zz-zswap-sysctl.conf" "$sysctl_dst"
  sudo install -Dm644 "$FILES/zswap-enable.service" "$unit_dst"
  echo "$cmdline" | sudo install -Dm644 /dev/stdin "$cmdline_dst"
  sudo systemctl daemon-reload
  sudo systemctl enable zswap-enable.service
  sudo limine-update
  sudo sysctl -p "$sysctl_dst" >/dev/null

  # Switch now only if zram is empty: swapoff faults every page back into RAM.
  if zram_active; then
    if [[ $(awk '$1 == "/dev/zram0" {print $4}' /proc/swaps) == 0 ]]; then
      sudo swapoff /dev/zram0
    else
      warn "zram is in use; reboot to switch to zswap"
      return 0
    fi
  fi
  sudo systemctl start zswap-enable.service
  ok "zswap on, swapfile $swapfile"
}
