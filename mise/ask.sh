# shellcheck shell=bash
# mise topic: which languages and CLI tools to install globally.
# Sourced by script/ask. Each list is parallel arrays (name, description,
# default version, default on); see resolve_choice in script/lib/common.sh.
#
# Projects override these with .tool-versions / mise.toml / .ruby-version /
# .node-version; these are just the global defaults.

LANG_NAMES=(ruby node python go rust java elixir)
LANG_DESCS=(
  "Baseline for all our applications"
  "JavaScript runtime"
  "Python"
  "Go"
  "Rust"
  "Java (JDK)"
  "Elixir (also installs Erlang; first build is slow)"
)
LANG_VERS=(4.0.6 lts latest latest latest lts latest)
LANG_ON=(1 1 0 0 0 0 0)

TOOL_NAMES=(1password-cli aws-cli aws-vault aqua:aws/session-manager-plugin consul direnv fzf gh git-lfs gron jq nomad ripgrep terraform trivy vals vault yamllint yarn zoxide)
TOOL_DESCS=(
  "1Password CLI (op)"
  "AWS CLI"
  "Credential manager for AWS profiles"
  "AWS Session Manager plugin (aws ssm start-session, bin/ssm-connect)"
  "HashiCorp Consul"
  "Per-directory environment variables"
  "Fuzzy finder"
  "GitHub CLI (replaces hub)"
  "Git large file storage"
  "Make JSON greppable"
  "JSON processor"
  "HashiCorp Nomad"
  "Fast grep (replaces ag/ack)"
  "Terraform (replaces tfenv)"
  "Vulnerability, secret and misconfiguration scanner"
  "vals: load config values and secrets from Vault, AWS, 1Password and more into templates"
  "HashiCorp Vault"
  "YAML linter (also installs uv, which mise needs to install it)"
  "Yarn package manager"
  "Smarter cd that learns your directories (z, zi); loaded by ~/.zshrc or ~/.bashrc"
)
TOOL_VERS=()
TOOL_ON=(1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1)

ask_mise() {
  resolve_choice MISE_LANGUAGES LANG "Languages (installed globally via mise):" 1 1
  resolve_choice MISE_TOOLS     TOOL "CLI tools (installed globally via mise):" 0 1
  # The aqua package for the AWS Session Manager plugin is macOS-only; skip it elsewhere
  # rather than fail the whole mise install.
  if is_linux && [[ " ${MISE_TOOLS:-} " == *" aqua:aws/session-manager-plugin "* ]]; then
    MISE_TOOLS="${MISE_TOOLS/aqua:aws\/session-manager-plugin/}"
    MISE_TOOLS="$(echo $MISE_TOOLS)"   # squeeze the gap
    warn "Skipping the AWS Session Manager plugin: mise only has it for macOS."
  fi
}

# zoxide can take over `cd` (z and zi are always there). The shell's installer writes the choice
# (zoxide_cd_file). Only asked if the zoxide tool is being installed, and not for a zsh user who
# turned zsh setup off with SKIP_ZSH, since nothing would write it.
ask_zoxide_cd() {
  [[ -z "${ZOXIDE_CD:-}" ]] || return 0
  ZOXIDE_CD=0
  [[ -z "${SKIP_ZSH:-}" ]] || ! uses_zsh || return 0
  [[ " ${MISE_TOOLS:-} " == *" zoxide "* ]] && can_prompt || return 0
  local ans
  echo
  tty_read ans "Replace 'cd' with zoxide (smarter cd; 'z' works either way; adds ZOXIDE_CMD_OVERRIDE=cd to $(zoxide_cd_file))? [y/N] " || ans=""
  [[ ! "$ans" =~ ^[Yy] ]] || ZOXIDE_CD=1
}

ZOXIDE_CD_note() {
  [[ "$ZOXIDE_CD" == 1 ]] || return 0
  echo "  (adds ZOXIDE_CMD_OVERRIDE=cd to $(zoxide_cd_file))"
}
