# Apps and tools:
#   - PACKAGES_FILE (setup.conf): your packages, one per line, from the
#     CachyOS/Arch repos or the AUR via paru (examples/packages.txt is one)
#   - MISE_TOOLS (setup.conf): developer tools installed with mise
#     (e.g. node, uv, gh), added to ~/.config/mise/config.toml
#   - always: power-profiles-daemon (the bar's power profile, autoperf) and
#     Bluetooth, enabled
DESC="Apps and tools (PACKAGES_FILE, MISE_TOOLS), power profiles, Bluetooth"

source "$ROOT/lib/common.sh"

pkgfile=$(config_path "$PACKAGES_FILE")
list() { [[ -n $pkgfile ]] || return 0; sed -e 's/#.*//' -e 's/[[:space:]]*$//' "$pkgfile" | grep -v '^$'; }
mise_cfg="$HOME/.config/mise/config.toml"
marker="cachyos-setup: mise tools"
mise_block() {
  echo "# $marker (MISE_TOOLS in setup.conf)."
  echo "[tools]"
  local t
  for t in "${MISE_TOOLS[@]}"; do echo "$t = \"latest\""; done
}

check() {
  [[ -z $pkgfile || -f $pkgfile ]] || return 1
  { [[ -z $(list) ]] || have_pkgs $(list); } &&
    systemctl is-enabled --quiet power-profiles-daemon.service &&
    systemctl is-enabled --quiet bluetooth.service &&
    { ((${#MISE_TOOLS[@]} == 0)) || grep -q "$marker" "$mise_cfg" 2>/dev/null; }
}

apply() {
  [[ -z $pkgfile || -f $pkgfile ]] || die "PACKAGES_FILE not found: $pkgfile"
  local repo=() aur=() p
  while IFS= read -r p; do
    have_pkgs "$p" && continue
    if pacman -Si "$p" &>/dev/null; then repo+=("$p"); else aur+=("$p"); fi
  done < <(list)
  ((${#repo[@]})) && pkg_add "${repo[@]}"
  ((${#aur[@]})) && aur_add "${aur[@]}"
  [[ -n $pkgfile ]] && ok "packages from ${PACKAGES_FILE}: $(list | wc -l)"

  # CachyOS ships tuned-ppd on some editions; power-profiles-daemon is what
  # the bar's battery panel and autoperf talk to.
  pkg_add power-profiles-daemon bluez bluez-utils
  if have_pkgs tuned-ppd; then sudo pacman -Rdd --noconfirm tuned-ppd tuned 2>/dev/null || true; fi
  sudo systemctl enable --now power-profiles-daemon.service bluetooth.service

  if ((${#MISE_TOOLS[@]})); then
    pkg_add mise
    grep -q "$marker" "$mise_cfg" 2>/dev/null || append_once "$mise_cfg" "$marker" "$(mise_block)"
    fresh_env mise install --yes >/dev/null 2>&1 && ok "mise tools: ${MISE_TOOLS[*]}" ||
      warn "mise install failed (offline?); run: mise install"
  fi
}
