# shellcheck shell=bash
# The bash counterpart of zsh/zshrc.symlink, for anyone whose login shell is bash (Linux, or a Mac that
# never moved to zsh). Written for bash 3.2, which is what macOS ships.
# Sourced from ~/.bashrc by the block bash/install.sh adds there. Deliberately small: Homebrew,
# mise, PATH, and the tool integrations (fzf, zoxide, direnv, starship, completions).
# Put personal settings and secrets in ~/.bashrc.local (untracked; loaded last).

export DOTHOME="${DOTHOME:-$HOME/.dotfiles}"
export DOCKER_PLATFORM="linux/$(uname -m)"
[ -e "$SOURCE_DIR" ] || SOURCE_DIR="$HOME/src"
export SOURCE_DIR
export CLICOLOR=1 LESS=FRX

# Our own scripts (bin/) and user-level installs (Claude Code, pipx, uv...).
for _d in "$HOME/.local/bin" "$DOTHOME/bin"; do
  case ":$PATH:" in *":$_d:"*) ;; *) [ ! -d "$_d" ] || PATH="$_d:$PATH" ;; esac
done
unset _d

# Homebrew (Linuxbrew), then mise, in that order, so mise's tools win over formula copies.
for _b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"; do
  if [ -x "$_b" ]; then eval "$("$_b" shellenv)"; break; fi
done
unset _b
command -v mise >/dev/null 2>&1 && eval "$(mise activate bash)"

# History: bigger, de-duplicated, shared across sessions.
HISTSIZE=5000 HISTFILESIZE=10000 HISTCONTROL=ignoreboth:erasedups
shopt -s histappend checkwinsize
case ":${PROMPT_COMMAND:-}:" in *":history -a:"*) ;; *) PROMPT_COMMAND="history -a${PROMPT_COMMAND:+;$PROMPT_COMMAND}" ;; esac

# Prompt, until starship (below) replaces it: user@host:dir(branch) like the zsh one.
# git_prompt_info comes from git/aliases.zsh, sourced next.
PS1='\[\e[1;32m\]\u@\h\[\e[0m\]:\[\e[1;36m\]\w\[\e[0m\]$(git_prompt_info "(%s)")\$ '

# Tool integrations; each runs only if its tool is on PATH.
command -v fzf >/dev/null 2>&1 && eval "$(fzf --bash 2>/dev/null)"
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init --cmd "${ZOXIDE_CMD_OVERRIDE:-z}" bash)"
command -v direnv >/dev/null 2>&1 && eval "$(direnv hook bash)"
for _c in terraform vault nomad consul; do
  _p="$(command -v "$_c" 2>/dev/null)" && complete -C "$_p" "$_c"
done
unset _c _p
# Homebrew's bash-completion (the Brewfile installs it for bash users). Needs bash 4.1+, so not
# the 3.2 that macOS ships.
if [ -n "${HOMEBREW_PREFIX:-}" ] && [ "${BASH_VERSINFO[0]}" -ge 4 ] && [ -r "$HOMEBREW_PREFIX/etc/profile.d/bash_completion.sh" ]; then
  . "$HOMEBREW_PREFIX/etc/profile.d/bash_completion.sh"
fi

# The same aliases and functions the zsh setup uses (after the integrations above, so our cd
# wrapper in tmux/aliases.zsh wins over the one zoxide defines, as in zsh). The .zsh files named aliases.zsh (git,
# ruby, system, tmux, xcode), env.zsh and keys.zsh are written to work in both shells. The
# zsh/ topic is skipped (zsh-only syntax); bash/aliases.bash has its bash equivalents.
for _f in "$DOTHOME/system/env.zsh" "$DOTHOME/system/keys.zsh" "$DOTHOME"/*/aliases.zsh "$DOTHOME/bash/aliases.bash"; do
  case "$_f" in "$DOTHOME"/zsh/*) continue ;; esac
  [ -r "$_f" ] && . "$_f"
done
unset _f

# starship prompt, if starship/install.sh generated it (last, so it owns the prompt).
[ -r "$HOME/.config/dotfiles/starship.bash" ] && . "$HOME/.config/dotfiles/starship.bash"

# Local, untracked customizations.
[ -r "$HOME/.bashrc.local" ] && . "$HOME/.bashrc.local"
