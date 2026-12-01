#!/usr/bin/env bash
# Read-only: log why the CPU is held below its normal clocks, once a second.
# Reads the Intel "core perf limit reasons" MSR (0x64F) and whether the CPU
# obeys the platform's BD PROCHOT line (MSR 0x1FC bit 0). Writes nothing.
#
#   sudo tools/throttle-why.sh          sample for 30 s
#   sudo tools/throttle-why.sh 120      sample for 120 s
#
# Keep a core busy meanwhile (e.g. a video, a build) so a clamp shows up as a
# low clock under load rather than plain idle.
#
# The battery column is signed watts (+ charging, - discharging). On AC, a
# battery that discharges during PROCHOT means the charger isn't supplying
# enough; one that keeps charging means the charger is keeping up and the
# Mac is asserting PROCHOT for some other reason.

set -uo pipefail
secs=${1:-30}
[[ $EUID -eq 0 ]] || { echo "Run with sudo (reading MSRs needs root)." >&2; exit 1; }
[[ -e /dev/cpu/0/msr ]] || modprobe msr || { echo "can't load the msr module" >&2; exit 1; }

rdmsr() { # <cpu> <reg>  -> decimal value
  dd if="/dev/cpu/$1/msr" bs=8 count=1 skip=$(($2)) iflag=skip_bytes status=none | od -An -tu8 | tr -d ' '
}

# Status bits (0-15) of MSR_CORE_PERF_LIMIT_REASONS on Skylake..Coffee Lake.
names=([0]=PROCHOT [1]=THERMAL [4]=RESIDENCY [5]=AVG-THERMAL [6]=VR-THERM
       [7]=VR-CURRENT [8]=ELECTRICAL [10]=PL1 [11]=PL2 [12]=MAX-TURBO
       [13]=TURBO-ATTEN)

pc=$(rdmsr 0 0x1FC)
echo "BD PROCHOT (CPU obeys the board's slow-down line): $(( pc & 1 ? 1 : 0 ))  [MSR 0x1FC=$(printf %#x "$pc")]"
echo "AC online: $(cat /sys/class/power_supply/ADP1/online 2>/dev/null || echo ?)"
echo
bat=/sys/class/power_supply/BAT0
# Battery power in watts, + charging / - discharging.
bat_w() {
  local v i s
  v=$(<"$bat/voltage_now") i=$(<"$bat/current_now") s=$(<"$bat/status")
  [[ $s == Discharging ]] && i=$(( -${i#-} ))
  awk -v v="$v" -v i="$i" 'BEGIN { printf "%+.1fW", v * i / 1e12 }'
}

printf '%-8s %-3s %-8s %-6s %-5s %s\n' time AC battery maxMHz temp "limit reasons now"
for ((i = 0; i < secs; i++)); do
  v=$(rdmsr 0 0x64F)
  r=""
  for b in "${!names[@]}"; do (( v >> b & 1 )) && r+="${names[$b]} "; done
  mhz=0
  for f in /sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq; do
    c=$(( $(<"$f") / 1000 )); (( c > mhz )) && mhz=$c
  done
  t=$(( $(sort -n /sys/class/thermal/thermal_zone*/temp 2>/dev/null | tail -1) / 1000 ))
  printf '%-8s %-3s %-8s %-6s %-5s %s\n' "$(date +%T)" "$(cat /sys/class/power_supply/ADP1/online 2>/dev/null || echo ?)" \
    "$(bat_w 2>/dev/null || echo ?)" "$mhz" "${t}C" "${r:--}"
  sleep 1
done
