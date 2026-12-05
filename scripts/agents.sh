#!/usr/bin/env bash
# Coding agents picked in the wizard (DOTFILES_AGENTS: claude codex pi):
# claude (native installer), codex (Brewfile / nix), pi (npm).
. "$(dirname "$0")/lib.sh"
load_state

PI=@mariozechner/pi-coding-agent
NPM=(npm --prefix "$HOME/.local/share/npm")

install() {
  [ -n "$DOTFILES_AGENTS" ] || { say "no agents picked ('just configure')"; return; }
  local out=''
  if has "$DOTFILES_AGENTS" claude; then
    command -v claude >/dev/null || curl -fsSL https://claude.ai/install.sh | bash
    out="$out · claude $(claude --version 2>/dev/null | head -1 || true)"
  fi
  if has "$DOTFILES_AGENTS" codex; then
    command -v codex >/dev/null || say "codex missing — it comes from the Brewfile / nix profile ('just setup packages')"
    out="$out · codex $(codex --version 2>/dev/null || echo missing)"
  fi
  if has "$DOTFILES_AGENTS" pi; then
    command -v pi >/dev/null || "${NPM[@]}" install -g "$PI"
    out="$out · pi $(pi --version 2>/dev/null || echo missing)"
  fi
  say "${out# · }"
}

update() {
  has "$DOTFILES_AGENTS" claude && { claude update || true; }
  has "$DOTFILES_AGENTS" pi && "${NPM[@]}" update -g "$PI"
  install
}

remove() {
  has "$DOTFILES_AGENTS" pi && { "${NPM[@]}" uninstall -g "$PI" || true; }
  say "removed pi if it was picked (claude: rm ~/.local/bin/claude · codex goes with 'just remove packages')"
}

main "$@"
