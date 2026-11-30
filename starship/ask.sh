# shellcheck shell=bash
# starship topic: opt-in starship prompt. Sourced by script/ask.
# starship itself is installed by mise (see derive_answers in script/lib/common.sh).

ask_starship() {
  if [[ -z "${STARSHIP:-}" ]]; then
    STARSHIP=0
    if can_prompt; then
      echo
      echo "starship is a fast, customizable shell prompt (https://starship.rs). It replaces the oh-my-zsh theme;"
      echo "A starter ~/.config/starship.toml is added if you have none."
      read -r -p "Use the starship prompt? [y/N] " ans </dev/tty || ans=""
      [[ "$ans" =~ ^[Yy] ]] && STARSHIP=1
    fi
  fi
  return 0
}

# What script/ask --dry-run shows after STARSHIP.
STARSHIP_note() {
  [[ "$STARSHIP" == 1 ]] || return 0
  echo "  (installs starship with mise; starter ~/.config/starship.toml only if you have none)"
}
