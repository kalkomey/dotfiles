# shellcheck shell=sh
#
# Which OS and shell this run is for, and which topics apply to them. POSIX sh, because bin/dot
# (#!/bin/sh) sources it as well as common.sh. Needs DOTFILES_ROOT (the repo root) to be set.

# macos, linux, or other. DOTFILES_OS overrides what uname says (tests use it; so can you).
dotfiles_os() {
  case "${DOTFILES_OS:-$(uname -s)}" in
    macos|Darwin) echo macos ;;
    linux|Linux) echo linux ;;
    *) echo other ;;
  esac
}

# Which shell to set up: your login shell ($SHELL), when it is zsh or bash. That follows what you
# actually use (an old Mac, or one never moved to zsh, may still run bash; a Linux box may run
# zsh) instead of guessing from the OS. Anything else falls back to the platform default
# (zsh on macOS, bash on Linux). DOTFILES_SHELL=zsh|bash overrides. Not saved with the other
# answers: it is read fresh each run, so switching shells and re-running follows you.
user_shell() {
  _us="${DOTFILES_SHELL:-${SHELL:-}}"
  _us="${_us##*/}"
  case "$_us" in
    zsh|bash) echo "$_us" ;;
    *) if [ "$(dotfiles_os)" = macos ]; then echo zsh; else echo bash; fi ;;
  esac
  unset _us
}

# topic_applies <topic>: succeeds when the topic's row in script/topics matches this OS and
# shell, or when it has no row.
topic_applies() {
  _ta_os="$(dotfiles_os)"
  _ta_shell="$(user_shell)"
  while read -r _ta_name _ta_conds; do
    case "$_ta_name" in ''|'#'*) continue ;; esac
    [ "$_ta_name" = "$1" ] || continue
    for _ta_c in $_ta_conds; do
      case "$_ta_c" in
        os=*) [ "${_ta_c#os=}" = "$_ta_os" ] || return 1 ;;
        shell=*) [ "${_ta_c#shell=}" = "$_ta_shell" ] || return 1 ;;
      esac
    done
    return 0
  done < "$DOTFILES_ROOT/script/topics"
  return 0
}
