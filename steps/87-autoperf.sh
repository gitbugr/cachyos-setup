# Auto Performance, without the Omarchy shell: files/bin/autoperf runs as a
# user service and switches power-profiles-daemon to "performance" when the
# CPU is busy (>= 60% for 2 s), back to the previous profile after 10 s
# under 10%, on battery too. Same settings as your Omarchy plugin, in
# ~/.config/autoperf/config (live). Setup > Power Profile in the Super + Space menu shows it.
# Status: autoperf --status; journalctl --user -u autoperf -f
# Undo: systemctl --user disable --now autoperf
DESC="Performance power profile while busy, back when idle (AUTOPERF=yes)"

source "$ROOT/lib/common.sh"

bin="$HOME/.local/bin/autoperf"
unit="$HOME/.config/systemd/user/autoperf.service"
cfg="$HOME/.config/autoperf/config"

applies() { is_on "$AUTOPERF" && { command -v powerprofilesctl >/dev/null || pacman -Si power-profiles-daemon &>/dev/null; }; }   # AUTOPERF=yes

check() {
  cmp -s "$FILES/bin/autoperf" "$bin" &&
    cmp -s "$FILES/autoperf.service" "$unit" &&
    [[ -f $cfg ]] &&
    systemctl --user is-enabled --quiet autoperf.service &&
    systemctl --user is-active --quiet autoperf.service
}

apply() {
  pkg_add power-profiles-daemon python
  sudo systemctl enable --now power-profiles-daemon.service
  install -Dm755 "$FILES/bin/autoperf" "$bin"
  install -Dm644 "$FILES/autoperf.service" "$unit"
  if [[ ! -f $cfg ]]; then
    if [[ -f $HOME/.config/omarchy-autoperf/config ]]; then
      install -Dm644 "$HOME/.config/omarchy-autoperf/config" "$cfg"   # restored from Omarchy
    else
      install -Dm644 "$FILES/autoperf.conf" "$cfg"
    fi
  fi
  systemctl --user daemon-reload
  systemctl --user enable --now autoperf.service
  ok "$("$bin" --status | head -1)"
}
