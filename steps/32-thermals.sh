# Thermal tuning for the 13" 2018 MacBook Pro (MacBookPro15,2, i5-8259U),
# from tools/thermal-report.sh load tests on this machine (under Omarchy):
#   - Firmware leaves the power limit at 100 W (PL1) / 125 W (PL2). Flat out
#     the CPU drew 41 W, hit 100 °C within 45 s and throttled 23k times,
#     while both fans at max only carry away ~22-25 W. Cap it at 26.5 W
#     sustained / 38 W bursts: short tasks stay fast, long ones stop sitting
#     at TjMax. 25 W held 91-94 °C at 2.8-2.9 GHz with no 400 MHz dips;
#     26.5 W trades ~2 °C for ~3% speed.
#   - thermald has no config on a Mac (no DPTF tables) and only risks fighting
#     the RAPL limits. CachyOS doesn't install it; disabled if present.
#   - Fan curve 60->85 °C (t2fanrd): reaches max under sustained load but is
#     quieter for bursts than 55->75.
# Tune: PL values in files/rapl-limits.service, curve in files/t2fand.conf,
# then ./setup.sh --force thermals. Verify with:
#   sudo tools/thermal-report.sh --load 120 --profile performance
# Undo: sudo systemctl disable --now rapl-limits; restore /etc/t2fand.conf.orig; reboot.
DESC="Power cap 26.5/38 W, thermald off, quieter fan curve (MacBookPro15,2)"

source "$ROOT/lib/common.sh"

rapl=/sys/class/powercap/intel-rapl:0

# Tuned on (and only for) the 13" 2018 MacBook Pro; other models are left alone.
applies() { [[ $(cat /sys/class/dmi/id/product_name 2>/dev/null) == MacBookPro15,2 ]] && [[ -d $rapl || -e /sys/module/intel_rapl_msr ]]; }

limits_now() { echo "$(cat $rapl/constraint_0_power_limit_uw 2>/dev/null) $(cat $rapl/constraint_1_power_limit_uw 2>/dev/null)"; }
limits_wanted() {
  sed -n 's/^ExecStart=.*rapl-limits \([0-9.]*\) \([0-9.]*\)$/\1 \2/p' "$FILES/rapl-limits.service" |
    awk '{ printf "%d %d", $1 * 1000000 + 0.5, $2 * 1000000 + 0.5 }'
}
# The CPU stores limits in 1/8 W steps, so allow that much rounding.
limits_match() { # <now pl1> <now pl2> <want pl1> <want pl2>
  awk -v a="$1" -v b="$2" -v c="$3" -v d="$4" 'BEGIN {
    exit !(a != "" && b != "" && (a - c)^2 <= 125000^2 && (b - d)^2 <= 125000^2) }'
}
watts() { awk -v u="$1" 'BEGIN { printf "%g", u / 1000000 }'; }
thermald_off() {
  ! systemctl is-enabled --quiet thermald.service 2>/dev/null && ! systemctl is-active --quiet thermald.service
}

check() {
  cmp -s "$FILES/rapl-limits" /usr/local/bin/rapl-limits &&
    cmp -s "$FILES/rapl-limits.service" /etc/systemd/system/rapl-limits.service &&
    systemctl is-enabled --quiet rapl-limits.service &&
    limits_match $(limits_now) $(limits_wanted) &&
    cmp -s "$FILES/t2fand.conf" /etc/t2fand.conf &&
    thermald_off
}

apply() {
  # thermald first: when it stops it writes back the PL1 it found at startup.
  thermald_off || { sudo systemctl disable --now thermald.service; ok "thermald disabled"; }

  sudo install -Dm755 "$FILES/rapl-limits" /usr/local/bin/rapl-limits
  sudo install -m644 "$FILES/rapl-limits.service" /etc/systemd/system/rapl-limits.service
  sudo systemctl daemon-reload
  sudo systemctl enable rapl-limits.service
  sudo systemctl restart rapl-limits.service ||
    die "couldn't set the power limits (firmware may lock them): journalctl -u rapl-limits"
  sleep 1
  read -r pl1 pl2 < <(limits_now)
  limits_match "$pl1" "$pl2" $(limits_wanted) ||
    die "limits didn't stick (now PL1 $(watts "$pl1") W, PL2 $(watts "$pl2") W): something else writes them"
  ok "power limits now: PL1 $(watts "$pl1") W, PL2 $(watts "$pl2") W"

  if ! cmp -s "$FILES/t2fand.conf" /etc/t2fand.conf; then
    sudo_replace_keep_orig 644 "$FILES/t2fand.conf" /etc/t2fand.conf
    sudo systemctl restart t2fanrd.service 2>/dev/null || true
    ok "fan curve: 60->85 °C"
  fi
}
