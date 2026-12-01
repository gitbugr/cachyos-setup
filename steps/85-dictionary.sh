# The dictionary popup (github.com/gitbugr/omarchy-dictionary: 23 Wiktionary
# editions, English offline via Webster's 1913), outside Omarchy:
#   - host: files/dictionary -> ~/.config/quickshell/dictionary, run as
#     `qs -c dictionary` (started with Hyprland); Commons/ and Ui/ stand in
#     for the Omarchy shell parts it uses
#   - the plugin from DICTIONARY_DIR (cloned from DICTIONARY_REPO if missing;
#     an existing checkout is used as it is), copied into host/plugin with
#     Color.* renamed Theme.* (Qt's own Color type hides the plugin's)
#   - Super + D: ~/.local/bin/dictionary-lookup, the plugin's lookup script
#     pointed at this host; the bar's book button opens it
# Enable with DICTIONARY=yes. Undo: rm -r ~/.config/quickshell/dictionary
#   ~/.local/bin/dictionary-lookup ~/.config/hypr/personal/dictionary.lua
DESC="Dictionary popup: Wiktionary + offline Webster, Super + D (DICTIONARY=yes)"

source "$ROOT/lib/common.sh"

host="$HOME/.config/quickshell/dictionary"
lookup="$HOME/.local/bin/dictionary-lookup"
src=$(config_path "$DICTIONARY_DIR")

applies() { is_on "$DICTIONARY"; }

# The plugin's lookup script, with its omarchy-shell calls pointed here.
gen_lookup() {
  sed -e 's|exec omarchy-shell -q tristonarmstrong.dictionary search "$word"|exec qs -c dictionary ipc call dictionary search "$word"|' \
      -e 's|exec omarchy-shell -q tristonarmstrong.dictionary toggle|exec qs -c dictionary ipc call dictionary toggle|' \
      -e 's|^# omarchy-dictionary-lookup:|# dictionary-lookup (cachyos-setup):|' \
      "$src/scripts/omarchy-dictionary-lookup"
}
# The plugin as the host loads it, in <dir>.
render_plugin() {
  rsync -a --delete --exclude .git --exclude scripts --exclude '*.png' "$src/" "$1/"
  sed -i -E 's/\bColor\./Theme./g' "$1"/*.qml
}

check() {
  have_pkgs quickshell wl-clipboard curl gzip rsync || return 1
  [[ -f $src/Panel.qml ]] || return 1
  local f tmp ok=0
  while IFS= read -r f; do cmp -s "$FILES/dictionary/$f" "$host/$f" || return 1; done \
    < <(cd "$FILES/dictionary" && find . -type f | sed 's|^\./||')
  tmp=$(mktemp -d); render_plugin "$tmp"
  diff -rq "$tmp" "$host/plugin" >/dev/null || ok=1
  rm -rf "$tmp"
  ((ok == 0)) && cmp -s <(gen_lookup) "$lookup" && personal_installed dictionary
}

apply() {
  pkg_add quickshell wl-clipboard curl gzip rsync git
  if [[ ! -f $src/Panel.qml ]]; then
    mkdir -p "$(dirname "$src")"
    git clone --quiet ${DICTIONARY_BRANCH:+--branch "$DICTIONARY_BRANCH"} "$DICTIONARY_REPO" "$src"
    ok "cloned the dictionary plugin into $src"
  fi
  mkdir -p "$host/plugin"
  cp -r "$FILES/dictionary/." "$host/"
  render_plugin "$host/plugin"
  gen_lookup | install -Dm755 /dev/stdin "$lookup"
  personal_install dictionary

  if hypr_running; then
    pkill -f '(^|/)qs -c dictionary' 2>/dev/null || true
    sleep 0.5
    hyprctl dispatch 'hl.dsp.exec_cmd("uwsm app -- qs -c dictionary -d")' >/dev/null
    sleep 2
    qs -c dictionary ipc call dictionary close >/dev/null 2>&1 &&
      ok "dictionary running (Super + D)" ||
      warn "the dictionary isn't answering: run qs -c dictionary in a terminal to see why"
  fi
}
