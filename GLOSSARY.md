# Glossary

**Topic**: a top-level directory (`zsh/`, `fonts/`, `docker/`, ...) that owns one concern. It may have an `ask.sh` (its questions for `script/ask`) and an `install.sh` (its work for `bin/dot`).

**Applicability**: where a topic runs, declared as `os=` and `shell=` conditions in `script/topics`. A topic with no row applies everywhere. Asked through `topic_applies <topic>`. Different from a topic adapting to its platform (for example `sublime/install.sh` choosing a config path), which stays inside the topic.

**Login shell**: the shell the installer sets up, taken from `$SHELL` (zsh or bash; `DOTFILES_SHELL` overrides). Never saved with the answers; read fresh each run.

**Rc block**: the delimited section (`# >>> dotfiles (<name>) >>>`) the installers keep in a shell startup file, written by `rc_block`. Everything outside it belongs to the user.
