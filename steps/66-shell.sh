# bash as your login shell (CachyOS makes new users fish), with the Omarchy
# shell setup recreated in files/bashrc: starship, zoxide cd, eza ls, fzf,
# mise, and the short aliases (n, g, t, d, cx, ff...). Your starship.toml
# comes back with restore.sh. Personal additions: ~/.bashrc.local.
# Undo: chsh -s /bin/fish; mv ~/.bashrc.orig ~/.bashrc
DESC="bash as login shell with starship, zoxide, eza, fzf and Omarchy-style aliases (LOGIN_SHELL=bash)"

source "$ROOT/lib/common.sh"

applies() { [[ $LOGIN_SHELL == bash ]]; }   # LOGIN_SHELL=bash in setup.conf

check() {
  [[ $(getent passwd "$USER" | cut -d: -f7) == /bin/bash || $(getent passwd "$USER" | cut -d: -f7) == /usr/bin/bash ]] &&
    cmp -s "$FILES/bashrc" "$HOME/.bashrc" &&
    have_pkgs bash-completion starship zoxide eza fzf bat
}

apply() {
  pkg_add bash-completion starship zoxide eza fzf bat
  replace_keep_orig 644 "$FILES/bashrc" "$HOME/.bashrc"
  [[ -f $HOME/.bash_profile ]] || printf '[[ -f ~/.bashrc ]] && . ~/.bashrc\n' >"$HOME/.bash_profile"
  local shell; shell=$(getent passwd "$USER" | cut -d: -f7)
  if [[ $shell != */bash ]]; then
    sudo chsh -s /bin/bash "$USER"
    ok "login shell: bash (was $shell); new terminals use it"
  fi
}
