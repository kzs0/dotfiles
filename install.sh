#!/usr/bin/env bash
# Bootstrap a fresh machine:
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/kzs0/dotfiles/main/install.sh)"
# (or clone the repo anywhere and run ./install.sh). It ends in the setup wizard;
# ./install.sh --yes skips the questions and uses the defaults.
set -euo pipefail

REPO="${DOTFILES_REPO:-kzs0/dotfiles}"
DEST="${DOTFILES:-$HOME/dotfiles}"
OS="$(uname -s)"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

if [ "$OS" = Darwin ]; then
  if ! xcode-select -p >/dev/null 2>&1; then
    log "installing Xcode Command Line Tools (accept the dialog, then re-run)"
    xcode-select --install; exit 1
  fi
  if ! command -v brew >/dev/null; then
    log "installing Homebrew"
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
  eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv)"
  brew install git just gh
  JUST=(just)
else
  if [ ! -e /etc/NIXOS ] && command -v apt-get >/dev/null; then
    log "installing base apt packages (curl, git, xz)"
    sudo apt-get update -qq && sudo apt-get install -y -qq curl git xz-utils ca-certificates
  fi
  if ! command -v nix >/dev/null; then
    log "installing Nix"
    sh <(curl -fsSL https://nixos.org/nix/install) --daemon --yes
    . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
  fi
  export NIX_CONFIG="experimental-features = nix-command flakes"
  JUST=(nix run nixpkgs#just --)
  command -v git >/dev/null || alias git='nix run nixpkgs#git --'
fi

if [ ! -d "$DEST/.git" ]; then
  log "cloning $REPO -> $DEST"
  if ! git clone "https://github.com/$REPO.git" "$DEST" 2>/dev/null; then
    log "anonymous clone failed (private repo?) — logging in with gh"
    command -v gh >/dev/null || { echo "install gh, run 'gh auth login', then re-run"; exit 1; }
    gh auth status >/dev/null 2>&1 || gh auth login --git-protocol https --web
    gh repo clone "$REPO" "$DEST"
  fi
fi

cd "$DEST"
# An existing clone may be behind (or from before a history rewrite): bring it up
# to date. Never throws work away: local changes stop the update, and an old
# history is kept on a backup branch before switching.
if git remote get-url origin >/dev/null 2>&1 && git fetch -q origin; then
  branch="$(git symbolic-ref --short HEAD 2>/dev/null || echo main)"
  up="origin/$branch"; git rev-parse -q --verify "$up" >/dev/null || up=origin/main
  if [ "$(git rev-parse HEAD)" = "$(git rev-parse "$up")" ]; then :
  elif [ -n "$(git status --porcelain)" ]; then
    log "$DEST has local changes, so it wasn't updated — commit or stash them and re-run"; exit 1
  elif git merge-base --is-ancestor HEAD "$up"; then
    log "updating $DEST"; git merge -q --ff-only "$up"
  elif git merge-base --is-ancestor "$up" HEAD; then
    log "$DEST is ahead of $up (unpushed commits); using it as is"
  else
    backup="backup/$(date +%Y%m%d-%H%M%S)"
    log "$DEST and $up have diverged; keeping the old state on branch $backup and switching to $up"
    git branch "$backup" HEAD && git reset -q --hard "$up"
  fi
fi

log "running just install"
"${JUST[@]}" install "$@"
