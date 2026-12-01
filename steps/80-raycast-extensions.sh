# Raycast extensions, built into Vicinae (which runs Raycast extensions):
#   RAYCAST_EXTENSIONS  git URLs; an existing checkout in RAYCAST_SRC_DIR is
#                       used as it is, otherwise it's cloned there
#   RAYCAST_KEYS        "KEYS|description|vicinae://..." key bindings
#   LOOKUP_DEEPLINK     "vicinae://...|argument": Super + D and the bar's book
#                       button pass the highlighted text to that command
# Built with Vicinae's own builder (`vici build`, @vicinae/api pinned to the
# installed Vicinae), into ~/.local/share/vicinae/extensions. Extension
# preferences (API keys...) are set in Vicinae's settings, Extensions tab.
# --force rebuilds them.
DESC="Raycast extensions in Vicinae (RAYCAST_EXTENSIONS), their keys, a selection lookup"

source "$ROOT/lib/common.sh"

EXT="$HOME/.local/share/vicinae/extensions"
SRC=$(config_path "$RAYCAST_SRC_DIR")
lookup="$HOME/.local/bin/lookup-selection"
keys="$PERSONAL/raycast.lua"

applies() { ((${#RAYCAST_EXTENSIONS[@]})) || [[ -n $LOOKUP_DEEPLINK ]]; }

vicinae_version() { pacman -Q vicinae-bin 2>/dev/null | awk '{print $2}' | cut -d- -f1; }
src_of() { local n=${1%/}; n=${n##*/}; echo "$SRC/${n%.git}"; }
ext_name() { jq -r .name "$(src_of "$1")/package.json" 2>/dev/null; }

gen_keys() {
  echo "-- Written by cachyos-setup (steps/80-raycast-extensions.sh) from setup.conf."
  local k keys desc link
  for k in "${RAYCAST_KEYS[@]}"; do
    IFS='|' read -r keys desc link <<<"$k"
    echo "bind(\"$keys\", \"$desc\", hl.dsp.exec_cmd(\"vicinae $link\"))"
  done
  [[ -n $LOOKUP_DEEPLINK ]] &&
    echo "bind(\"$LOOKUP_KEY\", \"Look up the highlighted text\", hl.dsp.exec_cmd(os.getenv(\"HOME\") .. \"/.local/bin/lookup-selection\"))"
  return 0
}
gen_lookup() {
  local link=${LOOKUP_DEEPLINK%%|*} arg=${LOOKUP_DEEPLINK#*|}
  cat <<EOF
#!/bin/bash
# lookup-selection (cachyos-setup, from LOOKUP_DEEPLINK in setup.conf):
# the highlighted text (else the clipboard) as the "$arg" argument of
# $link, the way Raycast deeplinks pass arguments.
word=\$(wl-paste --primary --no-newline 2>/dev/null)
[[ -n \${word//[[:space:]]/} ]] || word=\$(wl-paste --no-newline 2>/dev/null)
word=\$(head -c 200 <<<"\$word" | tr '\\n' ' ' | sed 's/^ *//; s/ *\$//')
link="$link"
[[ -n \$word ]] && link+="?arguments=\$(jq -rn --arg w "\$word" '{"$arg": \$w} | tojson | @uri')"
exec vicinae "\$link"
EOF
}

check() {
  have_pkgs vicinae-bin npm jq wl-clipboard || return 1
  local u n
  for u in "${RAYCAST_EXTENSIONS[@]}"; do
    n=$(ext_name "$u"); [[ -n $n && -f $EXT/$n/package.json ]] || return 1
  done
  cmp -s <(gen_keys) "$keys" || return 1
  if [[ -n $LOOKUP_DEEPLINK ]]; then cmp -s <(gen_lookup) "$lookup"; else [[ ! -e $lookup ]]; fi
}

build() { # <git url>
  local src; src=$(src_of "$1")
  if [[ ! -d $src/.git ]]; then
    mkdir -p "$SRC"
    git clone --quiet "$1" "$src"
  fi
  (cd "$src" &&
    npm install --no-audit --no-fund --loglevel=error &&
    npx --yes -p "@vicinae/api@$(vicinae_version)" vici build) >/dev/null ||
    die "building $src failed: cd $src && npx -p @vicinae/api vici build"
  ok "$(ext_name "$1") built into Vicinae"
}

apply() {
  have_pkgs vicinae-bin || die "Vicinae isn't installed yet: run ./setup.sh desktop first"
  pkg_add npm jq wl-clipboard git
  local u n
  for u in "${RAYCAST_EXTENSIONS[@]}"; do
    n=$(ext_name "$u")
    if [[ ${FORCE:-} == 1 || -z $n || ! -f $EXT/$n/package.json ]]; then build "$u"; fi
  done
  if [[ -n $LOOKUP_DEEPLINK ]]; then
    gen_lookup | install -Dm755 /dev/stdin "$lookup"
  else
    rm -f "$lookup"
  fi
  mkdir -p "$PERSONAL"
  gen_keys > "$keys"
  hypr_reload
}
