# shellcheck shell=bash
#
# Shared helpers for script/ask and the topic installers (mise/, fonts/,
# neovim/, zsh/). Source this file; do not execute it.
#
# macOS ships bash 3.2, so everything here avoids associative arrays, namerefs
# and other bash 4+ features (lists are parallel arrays; see the pickers).

DOTFILES_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarn:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

DRY_RUN="${DRY_RUN:-0}"
DRY_NOTES=()
dry() { [[ "$DRY_RUN" == 1 ]]; }

is_macos() { [[ "$(uname -s)" == "Darwin" ]]; }
is_linux() { [[ "$(uname -s)" == "Linux" ]]; }

# Which shell to set up: your login shell ($SHELL), when it is zsh or bash. That follows what you
# actually use (an old Mac, or one never moved to zsh, may still run bash; a Linux box may run
# zsh) instead of guessing from the OS. Anything else falls back to the platform default
# (zsh on macOS, bash on Linux). DOTFILES_SHELL=zsh|bash overrides. Not saved with the other
# answers: it is read fresh each run, so switching shells and re-running follows you.
user_shell() {
  local s="${DOTFILES_SHELL:-${SHELL:-}}"
  s="${s##*/}"
  case "$s" in
    zsh|bash) echo "$s" ;;
    *) if is_macos; then echo zsh; else echo bash; fi ;;
  esac
}
uses_zsh() { [[ "$(user_shell)" == zsh ]]; }
uses_bash() { [[ "$(user_shell)" == bash ]]; }

# Put one managed block in a shell startup file: rc_block <file> <name> <body>.
# The block is fenced by "# >>> dotfiles (<name>) >>>" / "# <<< dotfiles (<name>) <<<", so a re-run
# replaces it in place (never duplicates, never touches anything outside it). Creates the file if
# it is missing, keeps a last line that lacks its newline, writes nothing on a dry run, and
# never edits through a symlink (ADR 0012: that would write into someone's dotfiles repo);
# for a symlink it prints the block for you to add yourself. Always returns 0.
rc_block() {
  local file="$1" name="$2" body="$3" shown begin end block tmp
  shown="${file/#$HOME/~}"
  begin="# >>> dotfiles ($name) >>>"
  end="# <<< dotfiles ($name) <<<"
  block="$begin
$body
$end"
  if dry; then say "[dry run] would update the $name block in $shown"; return 0; fi
  if [[ -L "$file" ]]; then
    warn "$shown is a symlink to $(readlink "$file"); not editing it. Add this yourself:"
    printf '%s\n' "$block" >&2
    return 0
  fi
  touch "$file"
  tmp="$(mktemp)"
  # Drop any previous block, then append the current one.
  awk -v b="$begin" -v e="$end" '$0==b{skip=1} !skip{print} $0==e{skip=0}' "$file" > "$tmp"
  [[ ! -s "$tmp" || -z "$(tail -c1 "$tmp")" ]] || echo >> "$tmp"
  printf '%s\n' "$block" >> "$tmp"
  cat "$tmp" > "$file"; rm -f "$tmp"
  say "Updated the $name block in $shown"
}

# macOS and Linux are supported. On Linux, Homebrew (Linuxbrew) still supplies every
# package, and we never touch the system package manager (apt, dnf, ...).
require_supported_os() {
  is_macos || is_linux || die "This script supports macOS and Linux only."
  [[ $EUID -ne 0 ]] || die "Do not run as root."
}

# Where Homebrew can live: Apple Silicon, Intel Mac, then Linux (system-wide, then per-user).
BREW_CANDIDATES=(/opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew")

# Homebrew's own Linux requirements (https://docs.brew.sh/Homebrew-on-Linux). We do not
# install these: that would mean using the system package manager. Prints what is missing.
linux_missing_prereqs() {
  local t missing=()
  for t in git curl file ps make; do
    command -v "$t" >/dev/null 2>&1 || missing+=("$t")
  done
  { command -v cc >/dev/null 2>&1 || command -v gcc >/dev/null 2>&1; } || missing+=("a C compiler (gcc)")
  (( ${#missing[@]} == 0 )) || printf '%s ' "${missing[@]}"
}

# --- Saved answers -----------------------------------------------------------
# Answers live outside the repo so personal choices are never committed.
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles"
CHOICES_FILE="$CONFIG_DIR/install-choices"
ANSWER_VARS="MISE_LANGUAGES MISE_TOOLS OHMYZSH ZSH_PLUGINS ZOXIDE_CD ZSH_TYPING NEOVIM STARSHIP FONTS APPS"
SAVED_VARS=""

# load_saved_answers [install]
# Fills any answer variable that is not already set (env overrides win) from the
# saved file. `ask` honors RECONFIGURE=1 (ignore saved answers); the installers
# pass "install" and always trust what `ask` saved.
load_saved_answers() {
  local v line
  [[ -r "$CHOICES_FILE" ]] || return 0
  [[ "${1:-}" == install || -z "${RECONFIGURE:-}" ]] || return 0
  for v in $ANSWER_VARS; do
    [[ -z "${!v:-}" ]] || continue
    line="$(grep "^$v=" "$CHOICES_FILE" || true)"
    if [[ -n "$line" ]]; then
      printf -v "$v" '%s' "${line#*=}"
      SAVED_VARS="$SAVED_VARS $v"
    fi
  done
}

# FONTS and APPS are "none", not empty, when nothing was chosen (empty means "unanswered").
save_answers() {
  mkdir -p "$CONFIG_DIR"
  {
    echo "MISE_LANGUAGES=$MISE_LANGUAGES"
    echo "MISE_TOOLS=$MISE_TOOLS"
    echo "OHMYZSH=${OHMYZSH:-1}"
    echo "ZSH_PLUGINS=${ZSH_PLUGINS:-none}"
    echo "ZOXIDE_CD=${ZOXIDE_CD:-0}"
    echo "ZSH_TYPING=${ZSH_TYPING:-0}"
    echo "NEOVIM=$NEOVIM"
    echo "STARSHIP=${STARSHIP:-0}"
    echo "FONTS=${FONTS:-none}"
    echo "APPS=${APPS:-none}"
  } > "$CHOICES_FILE"
}

normalize_answers() {
  OHMYZSH="${OHMYZSH:-1}"
  ZSH_PLUGINS="${ZSH_PLUGINS:-none}"
  [[ "$ZSH_PLUGINS" != none ]] || ZSH_PLUGINS=""
  ZOXIDE_CD="${ZOXIDE_CD:-0}"
  ZSH_TYPING="${ZSH_TYPING:-0}"
  NEOVIM="${NEOVIM:-0}"
  STARSHIP="${STARSHIP:-0}"
  FONTS="${FONTS:-none}"
  [[ "$FONTS" != none ]] || FONTS=""
  APPS="${APPS:-none}"
  [[ "$APPS" != none ]] || APPS=""
}

# Things implied by the answers rather than asked. Each addition is recorded in
# DERIVED so `script/ask --dry-run` can show it.
DERIVED=()
derive_answers() {
  # Elixir needs Erlang. Add it if missing, and skip the slow/fragile optional
  # Erlang pieces (Java bindings, wx GUI, ODBC) that nobody needs here.
  if [[ " $MISE_LANGUAGES " == *" elixir"* && " $MISE_LANGUAGES " != *" erlang"* ]]; then
    MISE_LANGUAGES="erlang@latest $MISE_LANGUAGES"
    DERIVED+=("language erlang@latest (required by elixir)")
  fi
  # mise installs yamllint from PyPI, which needs uv (or pipx). Without uv the
  # install fails, so add it in the same call.
  if [[ " $MISE_TOOLS " == *" yamllint"* && " $MISE_TOOLS " != *" uv"* ]]; then
    MISE_TOOLS="uv $MISE_TOOLS"
    DERIVED+=("tool uv (required by yamllint)")
  fi
  # The starship prompt comes from mise, like the other tools (starship/install.sh does the rest).
  if [[ "${STARSHIP:-0}" == 1 && " $MISE_TOOLS " != *" starship"* ]]; then
    MISE_TOOLS="starship $MISE_TOOLS"
    DERIVED+=("tool starship (the starship prompt you chose)")
  fi
  if [[ " $MISE_LANGUAGES " == *" erlang"* ]]; then
    export KERL_CONFIGURE_OPTIONS="${KERL_CONFIGURE_OPTIONS:---without-javac --without-wx --without-odbc}"
  fi
}

# --- Prerequisites -----------------------------------------------------------
# Put Homebrew on PATH if it is installed. Returns 1 if it is not.
load_brew() {
  local b
  for b in "${BREW_CANDIDATES[@]}"; do
    [[ -x "$b" ]] && eval "$("$b" shellenv)" && return 0
  done
  return 1
}

# Prints a note if mise is installed somewhere other than Homebrew (for example the
# curl installer's ~/.local/bin): 'brew upgrade' will not update it, and a login
# shell may not have its directory on PATH.
mise_source_note() {
  local m prefix
  m="$(command -v mise 2>/dev/null || true)"
  [[ -n "$m" ]] || return 0
  prefix="$(brew --prefix 2>/dev/null || true)"
  [[ -n "$prefix" && "$m" != "$prefix"/* ]] || return 0
  printf "mise is at %s, not installed by Homebrew, so 'brew upgrade' will not update it. To switch: rm '%s' && brew install mise" "$m" "$m"
}

# Xcode CLT (macOS), Homebrew and mise. Under --dry-run this only looks.
ensure_prereqs() {
  local t
  if dry; then
    if is_linux && ! load_brew; then
      t="$(linux_missing_prereqs)"
      [[ -z "$t" ]] || DRY_NOTES+=("Homebrew needs these on Linux, and they are not installed: $t")
    fi
    load_brew || true
    for t in brew mise; do
      command -v "$t" >/dev/null 2>&1 || DRY_NOTES+=("$t is not installed, so checks that need it were skipped")
    done
    t="$(mise_source_note)"; [[ -z "$t" ]] || DRY_NOTES+=("$t")
    return 0
  fi

  if is_macos && ! xcode-select -p >/dev/null 2>&1; then
    say "Installing Xcode Command Line Tools (a dialog will appear)..."
    xcode-select --install || true
    until xcode-select -p >/dev/null 2>&1; do sleep 5; done
  fi

  if is_linux && ! load_brew; then
    t="$(linux_missing_prereqs)"
    [[ -z "$t" ]] || die "Homebrew needs these on Linux: $t. Install them with your distribution's package manager (for example the build-essential, curl, git, file and procps packages), then run this again."
  fi

  if ! load_brew; then
    # Homebrew's installer needs administrator access, and in NONINTERACTIVE mode it
    # will not ask for it. Ask now (sudo prompts on the terminal even though the
    # installer's output is hidden), so the install below finds sudo already unlocked.
    if can_prompt; then
      say "Homebrew needs administrator access; you may be asked for your password."
      sudo -v || die "Homebrew's installer needs administrator access."
    fi
    # Its output is kept in a log: the closing "donate" and "Next steps" text does
    # not apply here, because this installer already puts Homebrew on PATH (zsh/install.sh).
    quiet_run "Installing Homebrew..." env NONINTERACTIVE=1 /bin/bash -c \
      'set -o pipefail; curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh | /bin/bash' \
      || die "Could not install Homebrew."
    load_brew || die "Homebrew installed but not found on PATH."
  fi

  if ! command -v mise >/dev/null 2>&1; then
    say "Installing mise..."
    brew install mise
  fi
  t="$(mise_source_note)"; [[ -z "$t" ]] || warn "$t"
}

# quiet_run "message" cmd args...
# Says what it is about to do, then runs the command with its output kept in a log.
# Nothing more is printed on success; on failure it prints the tail of the log and
# where the full log is. Stdin is closed, so a command that waits for a keypress
# fails instead of hanging out of sight.
quiet_run() {
  local msg="$1" log
  shift
  say "$msg"
  log="$(mktemp "${TMPDIR:-/tmp}/dotfiles.XXXXXX")"
  if "$@" >"$log" 2>&1 </dev/null; then
    rm -f "$log"
    return 0
  fi
  warn "Failed: ${msg%...}. Last lines of its output:"
  tail -n 25 "$log" >&2
  echo "(full output: $log)" >&2
  return 1
}

# brew_install_missing [--cask] name...
# Installs only what is not installed yet, with Homebrew's output kept out of the
# way. (Asking Homebrew to install something it already has just prints a warning.)
# HOMEBREW_ASK is unset for the call so a hidden confirmation prompt cannot hang it.
# BREW_INSTALL_FLAGS (optional, space-separated) is added to the `brew install` call.
brew_install_missing() {
  local kind=formula flag="" p installed missing=()
  if [[ "${1:-}" == --cask ]]; then kind=cask; flag="--cask"; shift; fi
  installed="$(brew list "--$kind" -1 2>/dev/null || true)"
  for p in "$@"; do
    grep -qxF -- "${p##*/}" <<<"$installed" || missing+=("$p")
  done
  if (( ${#missing[@]} == 0 )); then
    say "Already installed: $*"
    return 0
  fi
  # shellcheck disable=SC2086  # $flag is empty or --cask; BREW_INSTALL_FLAGS is a word list
  quiet_run "Installing ${missing[*]}..." env -u HOMEBREW_ASK brew install $flag ${BREW_INSTALL_FLAGS:-} "${missing[@]}"
}

# Common start for every topic installer: load the saved answers (running
# script/ask first if there are none), and make Homebrew and mise available.
install_prelude() {
  require_supported_os
  dry && die "--dry-run is only supported by script/ask."
  load_brew || true
  { command -v brew >/dev/null 2>&1 && command -v mise >/dev/null 2>&1; } || ensure_prereqs
  load_saved_answers install
  if [[ ! -r "$CHOICES_FILE" ]]; then
    say "No saved answers yet; running script/ask first..."
    "$DOTFILES_ROOT/script/ask"
    load_saved_answers install
  fi
  normalize_answers
  derive_answers
}

# --- Pickers -----------------------------------------------------------------
can_prompt() { { : </dev/tty; } 2>/dev/null; }

# True if Homebrew has the Nerd Font cask for a short name (fira-code -> font-fira-code-nerd-font).
valid_font() { { dry && ! command -v brew >/dev/null 2>&1; } && return 0; brew info --cask "font-$1-nerd-font" >/dev/null 2>&1; }

# True if Homebrew has a cask with this name (for the Applications picker).
valid_cask() { { dry && ! command -v brew >/dev/null 2>&1; } && return 0; brew info --cask "$1" >/dev/null 2>&1; }

# True if mise can resolve the spec (tool name and, if given, version).
# "latest"/"lts"/"stable" are aliases `mise latest` may not accept for every
# tool, so for those only the tool name is checked.
valid_spec() {
  local spec="$1" name="${1%%@*}" ver=""
  { dry && ! command -v mise >/dev/null 2>&1; } && return 0   # dry run without mise: can't check
  [[ "$spec" == *@* ]] && ver="${spec#*@}"
  case "$ver" in latest|lts|stable) spec="$name" ;; esac
  [[ -n "$(mise latest "$spec" 2>/dev/null)" ]]
}

# Generic checklist picker over the ITEM_* arrays.
#   $1 = title, $2 = 1 if items carry editable versions (ITEM_VERS)
# Reads from /dev/tty because stdin is the script under `curl | bash`.
# Sets PICKED to a space-separated list (name or name@version).
pick_items() {
  local title="$1" versions="$2" validate="$3" i n tok ans mark ver name found spec bad
  # Optional paging (set by the caller): only the first PICK_INITIAL items are
  # shown until the user types 'm'; items they add by hand are always shown.
  local base=${#ITEM_NAMES[@]} initial=${PICK_INITIAL:-0} shown
  (( initial > 0 && initial < base )) || initial=$base
  shown=$initial
  while true; do
    echo
    echo "$title"
    [[ -z "${PICK_NOTE:-}" ]] || echo "$PICK_NOTE"
    for i in "${!ITEM_NAMES[@]}"; do
      (( i < shown || i >= base )) || continue
      mark=" "; [[ "${ITEM_ON[$i]}" == 1 ]] && mark="x"
      if [[ "$versions" == 1 ]]; then
        printf '  %2d) [%s] %-8s %-8s %s\n' "$((i + 1))" "$mark" "${ITEM_NAMES[$i]}" "${ITEM_VERS[$i]}" "${ITEM_DESCS[$i]}"
      else
        printf '  %2d) [%s] %-22s %s\n' "$((i + 1))" "$mark" "${ITEM_NAMES[$i]}" "${ITEM_DESCS[$i]}"
      fi
    done
    echo
    if [[ "$versions" == 1 ]]; then
      echo "  Type numbers to select or deselect (e.g. 3 4)."
      echo "  Type name@version for a specific version (e.g. ruby@4.0.7), or to add a tool not in the list (e.g. php@8.4, zig@latest)."
    else
      case "$validate" in
        2) echo "  Toggle: numbers (e.g. 4 5)   Add another Nerd Font by short name (e.g. hack)" ;;
        3) echo "  Toggle: numbers (e.g. 4 5)   Add any Homebrew cask by name (e.g. raycast, iterm2)" ;;
        *) echo "  Toggle: numbers (e.g. 4 5)   Add any mise tool: name (e.g. bat, yq)" ;;
      esac
    fi
    if (( shown < base )); then
      echo "  'm' = show more ($((base - shown)) more available)"
    elif (( initial < base )); then
      echo "  'l' = show less"
    fi
    read -r -p "  'a' = all, 'n' = none, Enter = accept: " ans </dev/tty || break
    if [[ -z "$ans" ]]; then
      # On accept, check anything the user typed or edited against mise so a
      # typo is caught now, not after a long compile.
      bad=0
      if [[ "$validate" == 1 || "$validate" == 2 || "$validate" == 3 ]]; then
        for i in "${!ITEM_NAMES[@]}"; do
          [[ "${ITEM_ON[$i]}" == 1 && "${ITEM_CHK[$i]:-0}" == 1 ]] || continue
          if [[ "$versions" == 1 ]]; then spec="${ITEM_NAMES[$i]}@${ITEM_VERS[$i]}"; else spec="${ITEM_NAMES[$i]}"; fi
          if [[ "$validate" == 2 ]]; then
            valid_font "$spec" || { warn "No Nerd Font cask 'font-$spec-nerd-font' in Homebrew. Fix it, or toggle it off."; bad=1; }
          elif [[ "$validate" == 3 ]]; then
            valid_cask "$spec" || { warn "No Homebrew cask named '$spec'. Fix it, or toggle it off."; bad=1; }
          elif ! valid_spec "$spec"; then
            warn "'$spec' not found in mise (check the name/version). Fix it, or toggle it off."
            bad=1
          fi
        done
      fi
      (( bad )) || break
      continue
    fi
    case "$ans" in
      m|M) shown=$(( shown + 15 )); (( shown <= base )) || shown=$base ;;
      l|L) shown=$initial ;;
      a|A) for i in "${!ITEM_ON[@]}"; do ITEM_ON[$i]=1; done ;;
      n|N) for i in "${!ITEM_ON[@]}"; do ITEM_ON[$i]=0; done ;;
      *)
        for tok in $ans; do
          n="${tok%%=*}"
          if [[ "$n" =~ ^[0-9]+$ ]]; then
            (( n >= 1 && n <= ${#ITEM_NAMES[@]} )) || continue
            i=$((n - 1))
            (( i < shown || i >= base )) || continue   # hidden; type 'm' to reveal
            if [[ "$tok" == *=* && "$versions" == 1 ]]; then
              ver="${tok#*=}"
              if [[ -n "$ver" ]]; then ITEM_VERS[$i]="$ver"; ITEM_ON[$i]=1; ITEM_CHK[$i]=1; fi
            else
              ITEM_ON[$i]=$(( 1 - ITEM_ON[$i] ))
            fi
          elif [[ "$tok" =~ ^[A-Za-z][A-Za-z0-9._:/-]*(@[^[:space:]]+)?$ ]]; then
            # Free-form entry: name or name@version (any mise tool, e.g. php@8.4,
            # aqua:owner/repo). Re-entering a listed name just enables it.
            # In unversioned lists (tools) keep name@version as the name.
            name="$tok"; ver=""
            if [[ "$versions" == 1 ]]; then
              name="${tok%%@*}"
              [[ "$tok" == *@* ]] && ver="${tok#*@}"
            fi
            found=-1
            for i in "${!ITEM_NAMES[@]}"; do
              [[ "${ITEM_NAMES[$i]}" == "$name" ]] && found=$i
            done
            if (( found >= 0 )); then
              ITEM_ON[$found]=1
              if [[ -n "$ver" && "$versions" == 1 ]]; then ITEM_VERS[$found]="$ver"; ITEM_CHK[$found]=1; fi
            else
              i=${#ITEM_NAMES[@]}
              ITEM_NAMES[$i]="$name"; ITEM_DESCS[$i]="(custom)"; ITEM_ON[$i]=1; ITEM_CHK[$i]=1
              [[ "$versions" == 1 ]] && ITEM_VERS[$i]="${ver:-latest}"
            fi
          fi
        done ;;
    esac
  done
  PICKED=""
  for i in "${!ITEM_NAMES[@]}"; do
    [[ "${ITEM_ON[$i]}" == 1 ]] || continue
    if [[ "$versions" == 1 ]]; then
      PICKED="$PICKED ${ITEM_NAMES[$i]}@${ITEM_VERS[$i]}"
    else
      PICKED="$PICKED ${ITEM_NAMES[$i]}"
    fi
  done
  PICKED="${PICKED# }"
}

# Resolve one list: env override > interactive picker > defaults.
#   $1 = env var name, $2 = prefix (LANG|TOOL|PLUGIN), $3 = title,
#   $4 = versions?, $5 = validate against mise?
resolve_choice() {
  local var="$1" prefix="$2" title="$3" versions="$4" validate="$5" i spec bad=0
  if [[ -n "${!var:-}" ]]; then
    # Env override: validate everything and fail fast.
    if [[ "$validate" == 1 && " $SAVED_VARS " != *" $var "* ]]; then
      for spec in ${!var}; do
        valid_spec "$spec" || { warn "$var: '$spec' not found in mise"; bad=1; }
      done
      (( bad == 0 )) || die "Fix $var and re-run."
    elif [[ "$validate" == 3 && " $SAVED_VARS " != *" $var "* ]]; then
      for spec in ${!var}; do
        valid_cask "$spec" || { warn "$var: no Homebrew cask named '$spec'"; bad=1; }
      done
      (( bad == 0 )) || die "Fix $var and re-run."
    fi
    return 0
  fi
  # Copy the prefixed arrays into the generic ITEM_* arrays.
  eval "ITEM_NAMES=(\"\${${prefix}_NAMES[@]}\"); ITEM_DESCS=(\"\${${prefix}_DESCS[@]}\"); ITEM_ON=(\"\${${prefix}_ON[@]}\")"
  if [[ "$versions" == 1 ]]; then eval "ITEM_VERS=(\"\${${prefix}_VERS[@]}\")"; else ITEM_VERS=(); fi
  ITEM_CHK=()
  if can_prompt; then
    pick_items "$title" "$versions" "$validate"
  else
    PICKED=""
    for i in "${!ITEM_NAMES[@]}"; do
      [[ "${ITEM_ON[$i]}" == 1 ]] || continue
      if [[ "$versions" == 1 ]]; then PICKED="$PICKED ${ITEM_NAMES[$i]}@${ITEM_VERS[$i]}"
      else PICKED="$PICKED ${ITEM_NAMES[$i]}"; fi
    done
    PICKED="${PICKED# }"
  fi
  printf -v "$var" '%s' "$PICKED"
}
