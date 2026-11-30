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

RC="$HOME/.bashrc"
BEGIN='# >>> dotfiles (bash) >>>'
END='# <<< dotfiles (bash) <<<'
block="$BEGIN
# Managed by ~/.dotfiles/bash/install.sh; put your own settings in ~/.bashrc.local."
[[ "${ZOXIDE_CD:-0}" != 1 ]] || block="$block
export ZOXIDE_CMD_OVERRIDE=cd"
block="$block
[ -r \"\$HOME/.dotfiles/bash/bashrc.sh\" ] && . \"\$HOME/.dotfiles/bash/bashrc.sh\"
$END"

if dry; then say "[dry run] would add the dotfiles block to ~/.bashrc"; exit 0; fi
if [[ -L "$RC" ]]; then
  warn "~/.bashrc is a symlink to $(readlink "$RC"); not editing it. Add this yourself:"
  printf '%s\n' "$block"
  exit 0
fi
touch "$RC"
tmp="$(mktemp)"
# Drop any previous block, then append the current one.
awk -v b="$BEGIN" -v e="$END" '$0==b{skip=1} !skip{print} $0==e{skip=0}' "$RC" > "$tmp"
[[ ! -s "$tmp" || -z "$(tail -c1 "$tmp")" ]] || echo >> "$tmp"
printf '%s\n' "$block" >> "$tmp"
cat "$tmp" > "$RC"; rm -f "$tmp"
say "Updated the dotfiles block in ~/.bashrc"
[[ -f "$HOME/.bashrc.local" ]] || { printf '# Personal bash settings and secrets (untracked).\n' > "$HOME/.bashrc.local"; say "Created ~/.bashrc.local"; }

# Login shells: bash reads only the first of these that exists.
LOGIN_BEGIN='# >>> dotfiles (bash login) >>>'
LOGIN_END='# <<< dotfiles (bash login) <<<'
login_file=""
for f in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
  [[ -e "$f" ]] && { login_file="$f"; break; }
done
if [[ -z "$login_file" ]]; then
  login_file="$HOME/.bash_profile"   # none yet (the usual case on a Mac): create one
elif [[ -L "$login_file" ]]; then
  warn "$login_file is a symlink; not editing it. Make sure it sources ~/.bashrc."
  exit 0
elif grep -q '\.bashrc' "$login_file" && ! grep -qF "$LOGIN_BEGIN" "$login_file"; then
  exit 0   # it already loads ~/.bashrc (Debian, Ubuntu and Fedora do by default)
fi
touch "$login_file"
tmp="$(mktemp)"
awk -v b="$LOGIN_BEGIN" -v e="$LOGIN_END" '$0==b{skip=1} !skip{print} $0==e{skip=0}' "$login_file" > "$tmp"
[[ ! -s "$tmp" || -z "$(tail -c1 "$tmp")" ]] || echo >> "$tmp"
printf '%s\n' "$LOGIN_BEGIN" '[ -r "$HOME/.bashrc" ] && . "$HOME/.bashrc"' "$LOGIN_END" >> "$tmp"
cat "$tmp" > "$login_file"; rm -f "$tmp"
say "Made ${login_file/#$HOME/~} load ~/.bashrc for login shells"
