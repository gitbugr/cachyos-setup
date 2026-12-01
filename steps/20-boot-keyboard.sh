# Make the internal keyboard work at the disk-unlock prompt: the T2 bridge
# drivers (t2bce_*) and the HID drivers must be in every initramfs. chwd's T2
# profile adds the t2bce modules (/etc/mkinitcpio.conf.d/11-chwd.conf);
# files/zz-t2-kernel-modules.conf adds the HID/USB ones, removes duplicates
# and copes with kernels that still call the bridge apple-bce.
# Check: each installed kernel's initramfs really contains t2bce_vhci (or
# apple-bce), read back with lsinitcpio.
DESC="Internal keyboard at the disk-unlock prompt (T2 modules in every initramfs)"

source "$ROOT/lib/common.sh"

dst=/etc/mkinitcpio.conf.d/zz-t2-kernel-modules.conf

applies() { is_t2_mac; }

# Initramfs images for the installed kernels (Limine keeps them on the ESP
# under /boot/<machine-id>/<kernel>/, mkinitcpio defaults to /boot).
initramfs_images() {
  sudo find /boot -name 'initramfs-*.img' ! -name '*fallback*' 2>/dev/null
}

check() {
  cmp -s "$FILES/zz-t2-kernel-modules.conf" "$dst" || return 1
  local img n=0
  while IFS= read -r img; do
    n=$((n + 1))
    sudo lsinitcpio "$img" 2>/dev/null | grep -qE '/(t2bce_vhci|apple-bce)\.ko' || return 1
  done < <(initramfs_images)
  ((n > 0))
}

apply() {
  sudo install -Dm644 "$FILES/zz-t2-kernel-modules.conf" "$dst"
  rebuild_boot
  ok "initramfs rebuilt; the keyboard works at the unlock prompt from next boot"
}
