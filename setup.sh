#!/usr/bin/env bash
# CachyOS setup: T2 MacBook fixes and personal setup, as independent steps.
#
# Run as your normal user (steps ask for sudo when they need it):
#   ./setup.sh                 run every step
#   ./setup.sh fans sbx        run only these steps
#   ./setup.sh --skip wifi     run every step except these
#   ./setup.sh --force fans    re-apply even if the step reports it is done
#   ./setup.sh --list          list steps and whether each is done
#
# Steps live in steps/NN-name.sh and run in NN order. See README.md for how to
# add one.

set -uo pipefail

ROOT=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
export ROOT FILES="$ROOT/files"
# shellcheck source=lib/common.sh
source "$ROOT/lib/common.sh"

[[ $EUID -ne 0 ]] || die "Run as your normal user, not root."

usage() { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; }

step_name() { local b; b=$(basename "$1" .sh); echo "${b#[0-9][0-9]-}"; }

# Run one hook of a step in its own bash process, so steps can't leak state
# and `set -e` really applies (bash ignores it in anything run as an `if`
# condition, subshells included). Returns the hook's status; an undefined hook
# succeeds, except check, which counts as "not done".
step_call() {
  bash -c '
    set -eo pipefail
    source "$1"
    if declare -F "$2" >/dev/null; then "$2"
    else [[ $2 != check ]]; fi
  ' step "$1" "$2"
}

step_desc() { ( source "$1"; echo "${DESC:-}" ); }

mode=run force=false
only=() skip=()
while (($#)); do
  case $1 in
    -h|--help) usage; exit 0 ;;
    -l|--list) mode=list ;;
    -f|--force) force=true ;;
    --skip) shift; skip+=("${1:?--skip needs a step name}") ;;
    -*) die "Unknown option: $1 (see --help)" ;;
    *) only+=("$1") ;;
  esac
  shift
done
# Steps can see --force (e.g. to rebuild what they'd otherwise keep).
$force && export FORCE=1

mapfile -t all < <(ls "$ROOT"/steps/[0-9][0-9]-*.sh 2>/dev/null | sort)
((${#all[@]})) || die "No steps found in $ROOT/steps"

known=" "; for f in "${all[@]}"; do known+="$(step_name "$f") "; done
for s in "${only[@]}" "${skip[@]}"; do
  [[ $known == *" $s "* ]] || die "Unknown step: $s (known:$known)"
done

selected=()
for f in "${all[@]}"; do
  n=$(step_name "$f")
  ((${#only[@]})) && [[ " ${only[*]} " != *" $n "* ]] && continue
  [[ " ${skip[*]} " == *" $n "* ]] && continue
  selected+=("$f")
done

if [[ $mode == list ]]; then
  for f in "${selected[@]}"; do
    n=$(step_name "$f")
    if ! step_call "$f" applies >/dev/null 2>&1; then state=$'\033[2mn/a \033[0m'
    elif step_call "$f" check >/dev/null 2>&1; then state=$'\033[32mdone\033[0m'
    else state=$'\033[33mtodo\033[0m'; fi
    printf '  %b  %-18s %s\n' "$state" "$n" "$(step_desc "$f")"
  done
  exit 0
fi

declare -A result
for f in "${selected[@]}"; do
  n=$(step_name "$f")
  say "$n: $(step_desc "$f")"
  if ! step_call "$f" applies; then
    skip_msg "not applicable on this machine"; result[$n]="n/a"; continue
  fi
  if ! $force && step_call "$f" check; then
    ok "already done"; result[$n]="done"; continue
  fi
  if step_call "$f" apply; then
    if step_call "$f" check; then ok "applied"; result[$n]="applied"
    else warn "applied, but its check still fails (may need a reboot or login)"; result[$n]="check?"; fi
  else
    err "failed"; result[$n]="FAILED"
  fi
done

say "Summary"
failed=0
for f in "${selected[@]}"; do
  n=$(step_name "$f")
  printf '  %-18s %s\n' "$n" "${result[$n]}"
  [[ ${result[$n]} == FAILED ]] && failed=1
done
exit $failed
