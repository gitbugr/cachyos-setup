# Fan control: t2fanrd (CachyOS repo; chwd's T2 profile installs it) drives
# both fans from the CPU temperature. It sets fanN_manual=1 only at startup
# and the SMC resets that in deep sleep, so it is restarted after resume.
# Check includes that applesmc exposes the fans; a CachyOS forum report had
# t2fanrd finding no fans on a kernel without applesmc.
DESC="Fan control (t2fanrd), and it keeps working after suspend"

source "$ROOT/lib/common.sh"

unit=/etc/systemd/system/t2fanrd-resume.service

applies() { is_t2_mac; }

# applesmc puts the fan controls on the SMC's ACPI device (APP0001).
smc=/sys/bus/acpi/devices/APP0001:00
fans_visible() { compgen -G "$smc/fan*_manual" >/dev/null; }

check() {
  have_pkgs t2fanrd &&
    cmp -s "$FILES/t2fanrd-resume.service" "$unit" &&
    systemctl is-enabled --quiet t2fanrd.service &&
    systemctl is-active --quiet t2fanrd.service &&
    systemctl is-enabled --quiet t2fanrd-resume.service &&
    fans_visible
}

apply() {
  pkg_add t2fanrd
  fans_visible || sudo modprobe applesmc || true
  fans_visible || die "applesmc shows no fans ($smc/fan*); t2fanrd can't work on this kernel"
  sudo install -m644 "$FILES/t2fanrd-resume.service" "$unit"
  sudo systemctl daemon-reload
  sudo systemctl enable --now t2fanrd.service
  sudo systemctl enable t2fanrd-resume.service
  sleep 2
  systemctl is-active --quiet t2fanrd.service || die "t2fanrd isn't running: journalctl -u t2fanrd"
  ok "fans: $(cat "$smc/fan1_input" 2>/dev/null) / $(cat "$smc/fan2_input" 2>/dev/null) rpm"
}
