#!/usr/bin/env bash
# Read-only report of fan, temperature, thermald and CPU power settings, to
# decide on fan curve / thermald tuning with real numbers. Changes nothing (--profile is switched back afterwards).
#
#   tools/thermal-report.sh            settings + current readings
#   tools/thermal-report.sh --load 90  also load every core for 90 s and log
#                                      temps, fan speed, clocks and throttling
#   ... --load 90 --profile performance   run the load test in that power
#                                      profile, then switch back
#
# Writes the report to ~/thermal-report-<time>.txt as well as the screen.

set -uo pipefail

load_secs=0 profile=""
while (($#)); do
  case $1 in
    --load) load_secs=${2:-90}; shift ;;
    --profile) profile=${2:?--profile needs power-saver, balanced or performance}; shift ;;
    -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
  esac
  shift
done
[[ -z $profile || $profile =~ ^(power-saver|balanced|performance)$ ]] ||
  { echo "--profile must be power-saver, balanced or performance" >&2; exit 2; }
[[ $load_secs =~ ^[0-9]+$ ]] || { echo "--load needs seconds" >&2; exit 2; }

home=$HOME
[[ -n ${SUDO_USER:-} ]] && home=$(getent passwd "$SUDO_USER" | cut -d: -f6)
out="$home/thermal-report-$(date +%Y%m%d-%H%M%S).txt"
exec > >(tee "$out") 2>&1

h() { printf '\n== %s\n' "$*"; }
show() { local v; v=$(tr -d '\n' <"$1" 2>/dev/null) && [[ -n $v ]] && printf '%-60s %s\n' "$1" "$v"; }
have() { command -v "$1" >/dev/null; }

h "Machine"
echo "model:   $(cat /sys/class/dmi/id/product_name 2>/dev/null)"
echo "cpu:     $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2-)"
echo "kernel:  $(uname -r)"
echo "cmdline: $(cat /proc/cmdline)"
echo "power:   $(cat /sys/class/power_supply/A*/online 2>/dev/null | head -1 | sed 's/1/on AC/;s/0/on battery/')"

h "Services that manage fans / power (more than one fan or CPU manager can fight)"
for s in t2fanrd t2fanrd-resume thermald power-profiles-daemon omarchy-powerprofiles-floor mbpfan tlp auto-cpufreq tuned; do
  en=$(systemctl is-enabled "$s" 2>/dev/null); ac=$(systemctl is-active "$s" 2>/dev/null)
  printf '%-30s enabled=%-10s active=%s\n' "$s" "${en:--}" "${ac:--}"
done
have pacman && pacman -Q t2fanrd thermald power-profiles-daemon omarchy-power-profiles-daemon intel-undervolt 2>/dev/null

h "t2fanrd config (/etc/t2fand.conf)"
cat /etc/t2fand.conf 2>/dev/null || echo "(missing)"

h "Fans"
mapfile -t fans < <(find /sys/devices -name 'fan[0-9]_input' 2>/dev/null | sort)
((${#fans[@]})) || echo "(no fan sensors found)"
for f in "${fans[@]}"; do
  d=${f%/*} n=$(basename "$f" _input)
  for k in input min max manual output label; do show "$d/${n}_$k"; done
done

h "Temperatures"
for hw in /sys/class/hwmon/hwmon*; do
  name=$(cat "$hw/name" 2>/dev/null)
  for t in "$hw"/temp*_input; do
    [[ -r $t ]] || continue
    b=${t%_input}
    printf '%-12s %-22s %5s°C  crit=%s\n' "$name" "$(cat "${b}_label" 2>/dev/null || basename "$b")" \
      "$(( $(cat "$t") / 1000 ))" "$(( $(cat "${b}_crit" 2>/dev/null || echo 0) / 1000 ))"
  done
done
for z in /sys/class/thermal/thermal_zone*; do
  [[ -r $z/type ]] || continue
  printf '%-40s %-16s %5s°C\n' "$z" "$(cat "$z/type")" "$(( $(cat "$z/temp" 2>/dev/null || echo 0) / 1000 ))"
done

h "CPU frequency / power policy"
show /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver
show /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor
show /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference
show /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_min_freq
show /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq
show /sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq
show /sys/devices/system/cpu/intel_pstate/status
show /sys/devices/system/cpu/intel_pstate/no_turbo
show /sys/devices/system/cpu/intel_pstate/min_perf_pct
show /sys/devices/system/cpu/intel_pstate/max_perf_pct
have powerprofilesctl && echo "power profile: $(powerprofilesctl get 2>/dev/null)"

h "RAPL power limits (what the CPU may draw; MSR and MMIO both apply, the lower wins)"
for z in /sys/class/powercap/intel-rapl:* /sys/class/powercap/intel-rapl-mmio:*; do
  [[ -r $z/name ]] || continue
  echo "$z ($(cat "$z/name")) enabled=$(cat "$z/enabled" 2>/dev/null)"
  for c in "$z"/constraint_*_name; do
    [[ -r $c ]] || continue
    i=${c%_name}
    printf '    %-12s limit=%sW window=%sms\n' "$(cat "$c")" \
      "$(( $(cat "${i}_power_limit_uw" 2>/dev/null || echo 0) / 1000000 ))" \
      "$(( $(cat "${i}_time_window_us" 2>/dev/null || echo 0) / 1000 ))"
  done
done

throttle() {
  local core=0 pkg=0 c
  for c in /sys/devices/system/cpu/cpu*/thermal_throttle; do
    core=$((core + $(cat "$c/core_throttle_count" 2>/dev/null || echo 0)))
    pkg=$(cat "$c/package_throttle_count" 2>/dev/null || echo "$pkg")
  done
  echo "$core $pkg"
}
h "Thermal throttling since boot"
read -r core pkg < <(throttle)
echo "core throttle events: $core   package throttle events: $pkg"

h "thermald (config and log this boot)"
ls /etc/thermald/ 2>/dev/null || echo "(no /etc/thermald)"
journalctl -b -u thermald --no-pager -n 25 2>/dev/null || echo "(can't read journal; run with a user in the wheel/systemd-journal group)"

h "t2fanrd log this boot"
journalctl -b -u t2fanrd --no-pager -n 15 2>/dev/null

if ((load_secs > 0)); then
  h "Load test: every core busy for ${load_secs}s, then 30s cool-down"
  pkg_temp() {
    local t
    for t in /sys/class/thermal/thermal_zone*; do
      [[ $(cat "$t/type" 2>/dev/null) == x86_pkg_temp ]] && { echo $(( $(cat "$t/temp") / 1000 )); return; }
    done
    echo "?"
  }
  fan_rpm() { local f s=""; for f in "${fans[@]}"; do s+="$(cat "$f") "; done; echo "${s:-?}"; }
  mhz() { awk '/^cpu MHz/ {s += $4; n++} END {if (n) printf "%d", s / n}' /proc/cpuinfo; }
  energy=/sys/class/powercap/intel-rapl:0/energy_uj
  if [[ $(cat /sys/class/power_supply/A*/online 2>/dev/null | head -1) == 0 ]]; then
    echo "WARNING: on battery; firmware and power profile hold the CPU back, plug in for real limits"
  fi
  old_profile=""
  if [[ -n $profile ]] && have powerprofilesctl; then
    old_profile=$(powerprofilesctl get)
    powerprofilesctl set "$profile" && echo "power profile for the test: $profile (was $old_profile)"
  fi
  echo "EPP during test: $(cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference 2>/dev/null)"
  read -r c0 p0 < <(throttle)

  pids=()
  for ((i = 0; i < $(nproc); i++)); do (while :; do :; done) & pids+=($!); done
  trap 'kill "${pids[@]}" 2>/dev/null; [[ -n $old_profile ]] && powerprofilesctl set "$old_profile"' EXIT

  printf '%6s %7s %8s %-14s %s\n' "t(s)" "pkg°C" "avg MHz" "fan rpm" "pkg W"
  prev_e=$(cat "$energy" 2>/dev/null || echo "")
  for ((t = 0; t <= load_secs + ${COOL:-30}; t += 3)); do
    if ((t > load_secs && ${#pids[@]} > 0)); then kill "${pids[@]}" 2>/dev/null; pids=(); echo "-- load stopped"; fi
    e=$(cat "$energy" 2>/dev/null || echo "")
    w="?"
    [[ -n $e && -n $prev_e && $e -ge $prev_e ]] && w=$(( (e - prev_e) / 3000000 ))
    prev_e=$e
    printf '%6s %7s %8s %-14s %s\n' "$t" "$(pkg_temp)" "$(mhz)" "$(fan_rpm)" "$w"
    sleep 3
  done
  read -r c1 p1 < <(throttle)
  echo "throttle events during test: core +$((c1 - c0))  package +$((p1 - p0))"
fi

printf '\nReport saved to %s\n' "$out"
[[ -n ${SUDO_USER:-} ]] && chown "$SUDO_USER": "$out"
