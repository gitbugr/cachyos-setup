# Voxtype speech-to-text (whisper, offline), as on Omarchy: the daemon runs as
# a user service; Alt + Right Alt held is push-to-talk, Alt + Space toggles.
# restore.sh brings back ~/.config/voxtype and the downloaded models
# (~/.local/share/voxtype), so nothing is re-downloaded.
# Undo: systemctl --user disable --now voxtype; rm ~/.config/hypr/personal/dictation.lua
DESC="Voxtype dictation: Alt + Right Alt push-to-talk, Alt + Space toggle (DICTATION=yes)"

source "$ROOT/lib/common.sh"

applies() { is_on "$DICTATION"; }   # DICTATION=yes in setup.conf

check() {
  have_pkgs voxtype-bin &&
    systemctl --user is-enabled --quiet voxtype.service &&
    personal_installed dictation &&
    [[ -f $HOME/.config/voxtype/config.toml ]]
}

apply() {
  aur_add voxtype-bin wtype
  # The user needs the input group for voxtype's evdev access to the mic key
  # path and uinput typing fallback.
  id -nG | tr ' ' '\n' | grep -qx input || { sudo usermod -aG input "$USER"; warn "added you to the input group: log out and in"; }
  if [[ ! -f $HOME/.config/voxtype/config.toml ]]; then
    voxtype setup --non-interactive >/dev/null 2>&1 || true
    [[ -f $HOME/.config/voxtype/config.toml ]] || install -Dm644 "$FILES/voxtype-config.toml" "$HOME/.config/voxtype/config.toml"
  fi
  if ! compgen -G "$HOME/.local/share/voxtype/models/*" >/dev/null; then
    warn "no voxtype model yet; downloading base.en"
    voxtype setup model --model base.en >/dev/null 2>&1 || warn "model download failed; run: voxtype setup model"
  fi
  systemctl --user daemon-reload
  systemctl --user enable --now voxtype.service
  personal_install dictation
}
