#add each topic folder to fpath so that they can add functions and completion scripts
for topic_folder ($DOTHOME/*) if [ -d $topic_folder ]; then  fpath=($topic_folder $fpath); fi;

# Homebrew's completions and functions (HOMEBREW_PREFIX is set by load_brew in ~/.zshrc)
[ -n "$HOMEBREW_PREFIX" ] && fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" $fpath)
