# default apps
# (written to work in both zsh and bash; bash/bashrc.sh sources this file too)
: "${PAGER:=less}"; export PAGER
: "${EDITOR:=vim}"; export EDITOR

export PSQL_EDITOR='vim -c"set syntax=sql"'

# ripgrep config (system/ripgreprc.symlink -> ~/.ripgreprc)
export RIPGREP_CONFIG_PATH="$HOME/.ripgreprc"
