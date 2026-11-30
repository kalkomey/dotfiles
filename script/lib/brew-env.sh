# shellcheck shell=sh
#
# The one place that knows where Homebrew can live. Plain POSIX sh, so bin/dot (#!/bin/sh),
# script/lib/common.sh, bash/bashrc.sh and zsh/zshrc.symlink can all source it. Source this
# file; do not execute it.
#
#   load_brew   Put Homebrew on PATH (runs `brew shellenv`, which also sets HOMEBREW_PREFIX).
#               Returns 1 if Homebrew is not installed. Safe to call twice.
#
# Candidates, in order: Apple Silicon, Intel Mac, then Linux (system-wide, then per-user).
# Adding a prefix means editing this list and nothing else. DOTFILES_BREW_BINS (a space-separated
# list of brew paths) replaces it, so tests can point at a stub instead of a real Homebrew.

load_brew() {
  set -- /opt/homebrew/bin/brew /usr/local/bin/brew \
         /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"
  # shellcheck disable=SC2086
  [ -z "${DOTFILES_BREW_BINS:-}" ] || set -- $DOTFILES_BREW_BINS
  for _brew_bin in "$@"; do
    if [ -x "$_brew_bin" ]; then
      eval "$("$_brew_bin" shellenv)"
      unset _brew_bin
      return 0
    fi
  done
  unset _brew_bin
  return 1
}
