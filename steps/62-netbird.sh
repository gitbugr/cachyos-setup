# NetBird mesh VPN: the client daemon (netbird.service) and the tray app
# (netbird-ui, autostarted; the bar's tray shows it).
# restore.sh puts back /etc/netbird from the USB vault before this runs, so
# the machine rejoins as the same peer with no new login. Without a backup:
#   netbird up            (opens the browser to log in)
# netbird-ui-bin's launcher entry starts the tray app on a socket the daemon
# doesn't use (/var/run/netbird/main.sock; NetBird 0.84 serves
# /var/run/netbird.sock), so the tray says the service isn't running. A copy
# in ~/.local/share/applications without that option overrides it.
# Undo: sudo netbird service stop; sudo netbird service uninstall
DESC="NetBird VPN client + tray (NETBIRD=yes)"

source "$ROOT/lib/common.sh"

applies() { is_on "$NETBIRD"; }   # NETBIRD=yes in setup.conf

autostart="$HOME/.config/autostart/netbird.desktop"
launcher="$HOME/.local/share/applications/netbird.desktop"
# The package's entry with any --daemon-addr dropped (the default is right).
fixed_entry() { sed -E 's| --daemon-addr [^ ]+||' /usr/share/applications/netbird.desktop; }

check() {
  have_pkgs netbird-bin netbird-ui-bin &&
    systemctl is-enabled --quiet netbird.service &&
    systemctl is-active --quiet netbird.service &&
    [[ -f $autostart ]] &&
    { [[ ! -f /usr/share/applications/netbird.desktop ]] || cmp -s <(fixed_entry) "$launcher"; }
}

apply() {
  aur_add netbird-bin netbird-ui-bin
  if [[ ! -f /etc/systemd/system/netbird.service ]] && ! systemctl cat netbird.service &>/dev/null; then
    sudo netbird service install
  fi
  if ! systemctl is-enabled --quiet netbird.service || ! systemctl is-active --quiet netbird.service; then
    sudo systemctl daemon-reload
    sudo systemctl enable --now netbird.service
  fi
  mkdir -p "$(dirname "$autostart")"
  cat >"$autostart" <<'EOF'
[Desktop Entry]
Type=Application
Name=NetBird
Exec=netbird-ui
X-GNOME-Autostart-enabled=true
Terminal=false
EOF
  if [[ -f /usr/share/applications/netbird.desktop ]]; then
    fixed_entry | install -Dm644 /dev/stdin "$launcher"
    update-desktop-database "${launcher%/*}" 2>/dev/null || true
  fi
  # A tray app started with the wrong socket: restart it with the default.
  if pgrep -f 'netbird-ui --daemon-addr unix:///var/run/netbird/main.sock' >/dev/null; then
    pkill -f 'netbird-ui --daemon-addr' || true
    hyprctl dispatch 'hl.dsp.exec_cmd("uwsm app -- netbird-ui")' >/dev/null 2>&1 || true
  fi
  sleep 3
  if netbird status 2>/dev/null | grep -q 'Management: Connected'; then
    ok "NetBird connected: $(netbird status | sed -n 's/^NetBird IP: //p')"
  elif sudo test -f /etc/netbird/config.json; then
    warn "NetBird config present but not connected yet; check: netbird status"
  else
    warn "no NetBird config restored; run: netbird up"
  fi
}
