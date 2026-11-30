#!/usr/bin/env bash
#
# The bash equivalent of zsh/install.sh, for when your login shell is bash (Linux, or a Mac that
# never moved to zsh). Adds one delimited block to ~/.bashrc that sources bash/bashrc.sh (Homebrew,
# mise, PATH, aliases, fzf/zoxide/direnv/starship). Safe to re-run: the block is replaced, never
# duplicated, and nothing outside it is touched. A ~/.bashrc that is a symlink (stow) is left alone.
# Terminal.app and ssh start *login* shells, which read ~/.bash_profile (or .bash_login, .profile)
# and not ~/.bashrc, so this also makes sure one of those loads ~/.bashrc.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/script/lib/common.sh"
uses_bash || { say "Your shell is not bash; skipping bash setup (see zsh/install.sh)."; exit 0; }
install_prelude

block="# Managed by ~/.dotfiles/bash/install.sh; put your own settings in ~/.bashrc.local."
[[ "${ZOXIDE_CD:-0}" != 1 ]] || block="$block
export ZOXIDE_CMD_OVERRIDE=cd"
block="$block
[ -r \"\$HOME/.dotfiles/bash/bashrc.sh\" ] && . \"\$HOME/.dotfiles/bash/bashrc.sh\""

rc_block "$HOME/.bashrc" bash "$block"
if ! dry && [[ ! -f "$HOME/.bashrc.local" ]]; then
  printf '# Personal bash settings and secrets (untracked).\n' > "$HOME/.bashrc.local"
  say "Created ~/.bashrc.local"
fi

# Login shells: bash reads only the first of these that exists.
login_file=""
for f in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
  [[ -e "$f" ]] && { login_file="$f"; break; }
done
[[ -n "$login_file" ]] || login_file="$HOME/.bash_profile"   # none yet (the usual case on a Mac): create one
# Debian, Ubuntu and Fedora ship one that already loads ~/.bashrc; leave that alone.
if grep -qs '\.bashrc' "$login_file" && ! grep -qsF '# >>> dotfiles (bash login) >>>' "$login_file"; then
  exit 0
fi
rc_block "$login_file" "bash login" '[ -r "$HOME/.bashrc" ] && . "$HOME/.bashrc"'
