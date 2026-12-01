#!/usr/bin/env bash
# Check that every package setup installs exists in a repo or the AUR:
# PACKAGES_FILE (setup.conf; else examples/packages.txt) plus the pkg_add/aur_add names in steps/*.sh.
#   tests/check-packages.sh [--sync-db DIR]   (DIR: a pacman dbpath with CachyOS
#                                              + Arch sync dbs; default: pacman -Si)
# Exit 1 if any name resolves nowhere.
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
dbpath=""
[[ ${1:-} == --sync-db ]] && dbpath=$2

names() {
  sed -e 's/#.*//' -e 's/[[:space:]]*$//' "$(source "$ROOT/lib/common.sh"; f=$(config_path "$PACKAGES_FILE"); echo "${f:-$ROOT/examples/packages.txt}")" | grep -v '^$'
  grep -hoE '(pkg_add|aur_add|pkgs=\()[^)#]*' "$ROOT"/steps/*.sh |
    sed -E 's/^(pkg_add|aur_add|pkgs=\()//' | tr ' ' '\n' | grep -E '^[a-z0-9][a-z0-9+._-]+$'
}

mapfile -t all < <(names | sort -u)
in_repo() {
  if [[ -n $dbpath ]]; then pacman -Si --dbpath "$dbpath" "$1" &>/dev/null
  else pacman -Si "$1" &>/dev/null; fi
}

aur=() missing=()
for p in "${all[@]}"; do in_repo "$p" || aur+=("$p"); done
if ((${#aur[@]})); then
  q=$(printf '&arg[]=%s' "${aur[@]}")
  found=$(curl -fsSL "https://aur.archlinux.org/rpc/v5/info?${q:1}" | python3 -c 'import json,sys; print("\n".join(r["Name"] for r in json.load(sys.stdin)["results"]))')
  for p in "${aur[@]}"; do grep -qx "$p" <<<"$found" || missing+=("$p"); done
fi
echo "packages: ${#all[@]} total, $(( ${#all[@]} - ${#aur[@]} )) in repos, $(( ${#aur[@]} - ${#missing[@]} )) from the AUR"
((${#aur[@]})) && echo "AUR: $(printf '%s ' "${aur[@]}")"
if ((${#missing[@]})); then echo "MISSING: ${missing[*]}"; exit 1; fi
echo "all resolve"
