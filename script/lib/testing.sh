# shellcheck shell=bash
#
# Shared setup for script/test-*. Source it, then:
#
#   check <description> <expected> <actual>   compare two strings
#   check_ok <description> <command...>       pass when the command succeeds
#   sandbox_new                               a fresh temp $HOME, with stub brew and mise
#   sandbox [VAR=value...] -- <command...>    run a command inside it
#   seed_answers [NAME=value...]              write ~/.config/dotfiles/install-choices
#   finish                                    exit non-zero if any check failed
#
# The seams it uses are the real ones: DOTFILES_OS (what uname says), DOTFILES_SHELL (your login
# shell), DOTFILES_TTY (where answers are read from) and DOTFILES_BREW_BINS (where Homebrew is).
# bash 3.2 safe.

TEST_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TEST_FAILED=0
TEST_TMP="$(mktemp -d)"
trap 'rm -rf "$TEST_TMP"' EXIT

check() {
  if [[ "$2" == "$3" ]]; then
    echo "ok   $1"
  else
    printf 'FAIL %s\n       wanted: %s\n       got:    %s\n' "$1" "$2" "$3"
    TEST_FAILED=1
  fi
}

check_ok() {
  local desc="$1"; shift
  if "$@"; then echo "ok   $desc"; else echo "FAIL $desc"; TEST_FAILED=1; fi
}

finish() { exit "$TEST_FAILED"; }

# A fresh $HOME with brew and mise stubs on PATH. The stubs record each call in $T_CALLS and do
# nothing else (except that mise knows every tool), so an installer runs end to end without installing anything.
sandbox_new() {
  T_HOME="$TEST_TMP/home"
  T_BIN="$TEST_TMP/bin"
  T_CALLS="$TEST_TMP/calls.log"
  rm -rf "$T_HOME" "$T_BIN" "$T_CALLS"
  mkdir -p "$T_HOME" "$T_BIN"
  : > "$T_CALLS"
  local tool
  for tool in brew mise; do
    printf '#!/bin/sh\necho "%s $*" >> "%s"\n' "$tool" "$T_CALLS" > "$T_BIN/$tool"
    chmod +x "$T_BIN/$tool"
  done
  # mise's name/version check (`mise latest <tool>`) finds everything, so the pickers accept any tool.
  printf '#!/bin/sh\necho "mise $*" >> "%s"\n[ "$1" = latest ] && echo 1.0.0\nexit 0\n' "$T_CALLS" > "$T_BIN/mise"
}

# Nothing from the caller's environment leaks in: no real Homebrew, no real shell settings.
sandbox() {
  local vars=()
  while [[ $# -gt 0 && "$1" != -- ]]; do vars+=("$1"); shift; done
  shift
  env -i HOME="$T_HOME" XDG_CONFIG_HOME="$T_HOME/.config" PATH="$T_BIN:/usr/bin:/bin" \
    TMPDIR="$TEST_TMP" DOTFILES_BREW_BINS="$T_BIN/brew" ${vars[@]+"${vars[@]}"} "$@"
}

# The answers an install would have saved, with any NAME=value overrides. OHMYZSH, ZSH_TYPING and
# the rest of the zsh extras default to off, so no installer reaches for the network.
seed_answers() {
  local file="$T_HOME/.config/dotfiles/install-choices" line name override
  mkdir -p "$(dirname "$file")"
  for line in MISE_LANGUAGES=ruby MISE_TOOLS=jq OHMYZSH=0 ZSH_PLUGINS=none ZOXIDE_CD=0 \
              ZSH_TYPING=0 NEOVIM=0 STARSHIP=0 FONTS=none APPS=none; do
    name="${line%%=*}"
    for override in "$@"; do
      [[ "${override%%=*}" == "$name" ]] && line="$override"
    done
    echo "$line"
  done > "$file"
}
