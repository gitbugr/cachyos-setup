# Stop NetworkManager retrying DHCP on the T2's internal USB ethernet (Apple
# iBridge): it never gets a lease. chwd renames it t2_ncm and turns off NM's
# automatic connection for it; this marks it unmanaged outright, as on Omarchy.
# See files/90-t2-ibridge-unmanaged.rules.
# Undo: sudo rm /etc/udev/rules.d/90-t2-ibridge-unmanaged.rules; reboot.
DESC="NetworkManager ignores the T2's internal ethernet"

source "$ROOT/lib/common.sh"

dst=/etc/udev/rules.d/90-t2-ibridge-unmanaged.rules

ibridge_if() {
  local d
  for d in /sys/class/net/*; do
    udevadm info -q property "$d" 2>/dev/null | grep -q '^ID_VENDOR_ID=05ac$' &&
      udevadm info -q property "$d" | grep -q '^ID_MODEL_ID=8233$' &&
      { basename "$d"; return 0; }
  done
  return 1
}

applies() { is_t2_mac; }

check() {
  cmp -s "$FILES/90-t2-ibridge-unmanaged.rules" "$dst" || return 1
  local i; i=$(ibridge_if) || return 0
  [[ $(nmcli -g GENERAL.STATE device show "$i" 2>/dev/null) == *unmanaged* ]]
}

apply() {
  sudo install -Dm644 "$FILES/90-t2-ibridge-unmanaged.rules" "$dst"
  sudo udevadm control --reload
  local i
  if i=$(ibridge_if); then
    sudo udevadm trigger --action=change "/sys/class/net/$i"
    sudo udevadm settle
    sudo nmcli device set "$i" managed no
    sleep 1
    ok "$i: $(nmcli -g GENERAL.STATE device show "$i")"
  fi
}
