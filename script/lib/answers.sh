# shellcheck shell=bash
#
# The install answers (script/answers lists them): load them from the saved file, save them, fill
# in defaults, and set the ones whose topic does not apply. Source this file; do not execute it.
# Bash 3.2: names are read through ${!name} and written with printf -v.

# Answers live outside the repo so personal choices are never committed.
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles"
CHOICES_FILE="$CONFIG_DIR/install-choices"
ANSWERS_TABLE="$DOTFILES_ROOT/script/answers"
SAVED_VARS=""

# load_saved_answers [install]
# Fills any answer variable that is not already set (env overrides win) from the
# saved file. `ask` honors RECONFIGURE=1 (ignore saved answers); the installers
# pass "install" and always trust what `ask` saved.
load_saved_answers() {
  local name rest line
  [[ -r "$CHOICES_FILE" ]] || return 0
  [[ "${1:-}" == install || -z "${RECONFIGURE:-}" ]] || return 0
  while read -r name rest; do
    case "$name" in ''|'#'*) continue ;; esac
    [[ -z "${!name:-}" ]] || continue
    line="$(grep "^$name=" "$CHOICES_FILE" || true)"
    if [[ -n "$line" ]]; then
      printf -v "$name" '%s' "${line#*=}"
      SAVED_VARS="$SAVED_VARS $name"
    fi
  done < "$ANSWERS_TABLE"
}

# Lists (FONTS, APPS, ZSH_PLUGINS) are "none", not empty, in the file when nothing was chosen:
# empty means "unanswered".
save_answers() {
  local name default kind topic off
  mkdir -p "$CONFIG_DIR"
  while read -r name default kind topic off; do
    case "$name" in ''|'#'*) continue ;; esac
    [[ "$default" != - ]] || default=""
    echo "$name=${!name:-$default}"
  done < "$ANSWERS_TABLE" > "$CHOICES_FILE"
}

# Fill in defaults, and turn a list's "none" into empty.
normalize_answers() {
  local name default kind topic off value
  while read -r name default kind topic off; do
    case "$name" in ''|'#'*) continue ;; esac
    [[ "$default" != - ]] || default=""
    value="${!name:-$default}"
    [[ "$kind" != list || "$value" != none ]] || value=""
    printf -v "$name" '%s' "$value"
  done < "$ANSWERS_TABLE"
}

# Set the answers whose topic does not apply to this OS and shell (script/topics) to their "off"
# value, whatever was asked or saved before.
set_unapplied_answers() {
  local name default kind topic off
  while read -r name default kind topic off; do
    case "$name" in ''|'#'*) continue ;; esac
    [[ "$topic" != - ]] && ! topic_applies "$topic" || continue
    [[ "$off" != - ]] || off=""
    printf -v "$name" '%s' "$off"
  done < "$ANSWERS_TABLE"
}
