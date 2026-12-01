# Broadcom BCM4364 Wi-Fi firmware for T2 Macs. The firmware is Apple's and
# can't be shipped by distros, so CachyOS has none. If T2_FIRMWARE in
# setup.conf names a tarball of it (the files as they go in
# /usr/lib/firmware/brcm, e.g. taken from another Linux install), that's
# used; otherwise it is pulled out of Apple's macOS Sonoma Recovery image,
# renamed with the logic from t2linux's firmware script.
# chwd's T2 profile writes /etc/modprobe.d/brcmfmac.conf (the WPA handshake
# quirk); it is written here too in case chwd didn't run.
DESC="T2 Mac Wi-Fi firmware (from T2_FIRMWARE, or Apple's recovery image)"

source "$ROOT/lib/common.sh"

quirk=/etc/modprobe.d/brcmfmac.conf

applies() { is_t2_mac; }
check() {
  compgen -G '/usr/lib/firmware/brcm/brcmfmac4364*' >/dev/null &&
    grep -q 'feature_disable=0x82000' "$quirk" 2>/dev/null
}

reload_driver() {
  sudo modprobe -r brcmfmac_wcc 2>/dev/null || true
  sudo modprobe -r brcmfmac 2>/dev/null || true
  sudo modprobe brcmfmac
  sleep 3
}

from_tarball() {
  local tar; tar=$(config_path "$T2_FIRMWARE")
  [[ -n $T2_FIRMWARE ]] || return 1
  [[ -f $tar ]] || die "T2_FIRMWARE not found: $tar"
  sudo tar -xC /usr/lib/firmware/brcm --no-same-owner -f "$tar"
  ok "firmware installed from $tar"
}

from_apple() {
  aur_add dmg2img
  local work="$HOME/t2fw-work" mnt
  mkdir -p "$work"
  mnt=$(mktemp -d)
  trap "sudo umount '$mnt' 2>/dev/null || true; rmdir '$mnt' 2>/dev/null || true; rm -f '$work/part.img'" EXIT
  cd "$work"
  if [[ ! -f BaseSystem.dmg ]]; then
    echo "    Downloading macOS Sonoma Recovery image from Apple (~750 MB)"
    curl -fsSL -o fetch-macOS-v2.py https://raw.githubusercontent.com/kholia/OSX-KVM/master/fetch-macOS-v2.py
    python3 -I fetch-macOS-v2.py -s sonoma -o .
  fi
  [[ -f BaseSystem.dmg ]] || die "Download failed"
  local num fstype opts
  num=$(dmg2img -l BaseSystem.dmg 2>&1 | grep -E 'Apple_(HFS|APFS)' | head -1 | sed -E 's/^partition ([0-9]+):.*/\1/')
  [[ $num =~ ^[0-9]+$ ]] || die "No HFS/APFS partition in the image"
  dmg2img -s -p "$num" BaseSystem.dmg part.img
  fstype=$(blkid -p -o value -s TYPE part.img)
  sudo modprobe "$fstype"
  opts=loop,ro
  if [[ $fstype == hfsplus ]]; then
    be32() { od -An -tu1 -j "$1" -N4 part.img | awk '{print $1*16777216+$2*65536+$3*256+$4}'; }
    opts+=",sizelimit=$(( $(be32 1064) * $(be32 1068) ))"
  fi
  sudo mount -o "$opts" -t "$fstype" part.img "$mnt"
  # Rename to the brcmfmac4364b2-pcie.apple,<island>... names the driver asks for.
  sudo python3 -I "$FILES/t2-firmware-rename.py" "$mnt/usr/share/firmware" "$work/firmware.tar"
  sudo tar -xC /usr/lib/firmware/brcm --no-same-owner -f "$work/firmware.tar"
  ok "firmware installed from Apple's recovery image"
}

apply() {
  if ! compgen -G '/usr/lib/firmware/brcm/brcmfmac4364*' >/dev/null; then
    from_tarball || from_apple
  fi
  grep -q 'feature_disable=0x82000' "$quirk" 2>/dev/null ||
    printf '# Written by cachyos-setup: brcmfmac firmware handshake fails on Apple hardware.\noptions brcmfmac feature_disable=0x82000\n' |
    sudo tee "$quirk" >/dev/null
  reload_driver
  if ip -br link | grep -q '^wl'; then ok "Wi-Fi interface is up"
  else warn "firmware installed but no wl* interface yet; reboot and check"; fi
}
