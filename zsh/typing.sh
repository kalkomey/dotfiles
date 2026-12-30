# zsh only. zsh-autosuggestions (fish-style suggestions as you type) and
# zsh-syntax-highlighting (colors valid and invalid commands), from Homebrew; zsh/install.sh
# installs them if you chose them. ~/.zshrc sources this last: syntax-highlighting has to
# come after everything that binds keys or widgets. Skipped if they are not installed.
for _p in zsh-autosuggestions zsh-syntax-highlighting; do
  [[ -r "${HOMEBREW_PREFIX:-}/share/$_p/$_p.zsh" ]] && source "$HOMEBREW_PREFIX/share/$_p/$_p.zsh"
done
unset _p
