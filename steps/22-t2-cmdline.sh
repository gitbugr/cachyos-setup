# Kernel parameters for the T2 MacBook, in Limine's boot entries.
# chwd's T2 profile only writes its parameters for GRUB and systemd-boot, so
# with Limine (the CachyOS default) they are missing:
#   intel_iommu=on iommu=pt   the T2 bridge needs the IOMMU in passthrough
#   pcie_ports=compat         what chwd adds for the T2
#   pm_async=off              suspend/resume on T2 Macs (from the Omarchy
#   mem_sleep_default=deep    install, where suspend worked)
# They go in a drop-in that limine-entry-tool reads, then the entries are
# regenerated and read back from limine.conf.
# Undo: sudo rm /etc/limine-entry-tool.d/20-t2.conf && sudo limine-update
DESC="T2 kernel parameters in the Limine boot entries"

source "$ROOT/lib/common.sh"

dst=/etc/limine-entry-tool.d/20-t2.conf
params="intel_iommu=on iommu=pt pcie_ports=compat pm_async=off mem_sleep_default=deep"

applies() { is_t2_mac && command -v limine-update >/dev/null; }

limine_conf() {
  local esp
  esp=$(sed -n 's/^ESP_PATH="\{0,1\}\([^"]*\)"\{0,1\}$/\1/p' /etc/default/limine 2>/dev/null)
  echo "${esp:-/boot}/limine.conf"
}

# Every non-snapshot cmdline in limine.conf carries every parameter.
entries_ok() {
  local lines line p
  lines=$(sudo grep -E '^[[:space:]]*cmdline:' "$(limine_conf)" 2>/dev/null | grep -v '/\.snapshots/') || return 1
  [[ -n $lines ]] || return 1
  while IFS= read -r line; do
    for p in $params; do [[ " $line " == *" $p "* ]] || return 1; done
  done <<<"$lines"
}

check() { cmp -s <(printf 'KERNEL_CMDLINE[default]+=" %s"\n' "$params") "$dst" 2>/dev/null && entries_ok; }

apply() {
  printf 'KERNEL_CMDLINE[default]+=" %s"\n' "$params" | sudo install -Dm644 /dev/stdin "$dst"
  sudo limine-update
  entries_ok || die "limine.conf entries don't carry: $params (see $(limine_conf))"
  ok "boot entries carry: $params"
}
