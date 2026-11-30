# Glossary

**Topic**: a top-level directory (`zsh/`, `fonts/`, `docker/`, ...) that owns one concern. It may have an `ask.sh` (its questions for `script/ask`) and an `install.sh` (its work for `bin/dot`).

**Applicability**: where a topic runs, declared as `os=` and `shell=` conditions in `script/topics`. A topic with no row applies everywhere. Asked through `topic_applies <topic>`. Different from a topic adapting to its platform (for example `sublime/install.sh` choosing a config path), which stays inside the topic.

**Login shell**: the shell the installer sets up, taken from `$SHELL` (zsh or bash; `DOTFILES_SHELL` overrides). Never saved with the answers; read fresh each run.

**Rc block**: the delimited section (`# >>> dotfiles (<name>) >>>`) the installers keep in a shell startup file, written by `rc_block`. Everything outside it belongs to the user.

**Answer**: one install choice (`FONTS`, `NEOVIM`, `OHMYZSH`, ...) declared as a row in `script/answers`: its default, whether it is a list (stored as `none` when empty), the topic that owns it, and its off value. Saved to `~/.config/dotfiles/install-choices`; an env var of the same name overrides it.

**Off value**: what an answer is set to when its owning topic does not apply (`FONTS=none` on Linux, `OHMYZSH=0` for a bash user), applied by `set_unapplied_answers`.
