# `claude` typed in a terminal starts Claude Code inside the sbx sandbox
# "claude-dev", which works on CLAUDE_WORKSPACE (setup.conf).
# A bash alias (in ~/.bashrc.local) sends interactive `claude` to
# files/claude-sandbox; pipes, -p, subcommands and scripts reach host Claude.
# `claude-host` forces a host session.
# Undo: delete the marked lines from ~/.bashrc.local.
DESC="claude typed in a terminal runs Claude Code in a Docker sandbox (CLAUDE_SANDBOX=yes)"

source "$ROOT/lib/common.sh"

applies() { is_on "$CLAUDE_SANDBOX" && is_on "$DOCKER_SANDBOXES"; }   # CLAUDE_SANDBOX=yes

SANDBOX=claude-dev
WORKSPACE=$(config_path "$CLAUDE_WORKSPACE")
rc="$HOME/.bashrc.local"
marker='cachyos-setup: sandbox-claude'

check() {
  cmp -s "$FILES/claude-sandbox" "$HOME/.local/bin/claude-sandbox" &&
    cmp -s "$FILES/claude-host" "$HOME/.local/bin/claude-host" &&
    grep -qF "$marker" "$rc" 2>/dev/null &&
    { ! command -v sbx >/dev/null || sbx inspect "$SANDBOX" &>/dev/null || ! sbx ls &>/dev/null; }
}

apply() {
  install -Dm755 "$FILES/claude-sandbox" "$HOME/.local/bin/claude-sandbox"
  install -Dm755 "$FILES/claude-host" "$HOME/.local/bin/claude-host"
  append_once "$rc" "$marker" "# $marker (steps/72-sandbox-claude.sh)
alias claude=claude-sandbox" || true

  if command -v sbx >/dev/null && ! sbx inspect "$SANDBOX" &>/dev/null; then
    if sbx ls &>/dev/null; then
      mkdir -p "$WORKSPACE"
      sbx create --name "$SANDBOX" claude "$WORKSPACE" && ok "Created sandbox $SANDBOX"
    else
      warn "Sandbox $SANDBOX missing; after 'sbx login' run: sbx create --name $SANDBOX claude $WORKSPACE"
    fi
  fi
  ok "claude -> $(CLAUDE_SANDBOX_DRYRUN=1 script -qc "$HOME/.local/bin/claude-sandbox" /dev/null | tr -d '\r')"
}
