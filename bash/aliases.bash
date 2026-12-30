# shellcheck shell=bash
# bash equivalents of what zsh/aliases.zsh does with zsh-only syntax. Sourced by bash/bashrc.sh.
# (No `nocorrect` or `noglob`: bash has no spelling correction or per-command glob switch.)

alias reload!='source ~/.bashrc'

alias ll="ls -l"
alias la="ls -a"
alias l.='ls -ld .[^.]*'
alias lsd='ls -d */'   # zsh: ls -ld *(-/DN)
alias md='mkdir -p'
alias rd='rmdir'
alias cd..='cd ..'
alias ..='cd ..'
alias spec='spec -c'
alias be='bundle exec'
