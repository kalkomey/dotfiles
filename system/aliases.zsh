# Some useful aliases
# vi:filetype=sh:

hitch() {
  command hitch "$@"
  if [ -s "$HOME/.hitch_export_authors" ]; then
    source "$HOME/.hitch_export_authors"
  fi
}
alias unhitch='hitch -u'

alias cukill='pkill -9 -if webkit_server; pkill -9 -if cucumber'

alias h='history'
alias l="ls -lah"
if [ "$(uname)" = Darwin ]; then alias ls="ls -FG"; else alias ls="ls -F --color=auto"; fi
alias l0="ls -lh | awk '\$5 == 0'"
alias ll="ls -lh"
alias lla="ls -alh"
alias lld="ls -lh | grep ^d"
alias vi='vim'
alias grep='grep --color=auto'
[ "$(uname)" = Darwin ] && alias pgrep='pgrep -Lif'

tu() { tar cvzfp ${1%/}.tgz $1; }
ut() { tar xvzfp $1; }

################
# Mac-Specific #
################

alias show_hidden='defaults write com.apple.finder AppleShowAllFiles TRUE; killall Finder'
alias hide_hidden='defaults write com.apple.finder AppleShowAllFiles FALSE; killall Finder'
