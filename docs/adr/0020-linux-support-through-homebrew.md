# 0020. Linux support through Homebrew, without the system package manager

- Status: Accepted
- Date: 2026-11-30

## Context

The installer refused to run anywhere but macOS: `setup.sh` and `require_macos` checked `uname`, `bin/dot` ran only
`apt-get update` and `upgrade` on Linux, and `load_brew` knew only the two macOS Homebrew paths. Some engineers use Linux
machines. Homebrew itself supports Linux, and `mise` (which manages runtimes and CLI tools, [0002](0002-use-mise-for-runtimes-and-cli-tools.md))
works the same on both. We do not want to maintain apt, dnf and pacman variants of the package list.

## Decision

- On Linux, Homebrew (Linuxbrew) supplies every package, including `mise`. We never call the system package manager.
- `setup.sh` and `script/lib/common.sh` accept macOS and Linux (`is_macos`, `is_linux`, `require_supported_os`). Where
  Homebrew can live (Apple Silicon, Intel, `/home/linuxbrew/.linuxbrew`, `~/.linuxbrew`) is listed once, in
  `script/lib/brew-env.sh`, whose `load_brew` is sourced by `bin/dot`, `common.sh`, `bashrc.sh` and `zshrc.symlink`. `fpath.zsh` and
  `typing.sh` read `$HOMEBREW_PREFIX`, and the `~/.zprofile` block embeds the one path `load_brew` found.
- Homebrew's own Linux requirements (git, curl, file, procps, make, a C compiler) are checked, not installed. If something is
  missing the installer stops and names it.
- Things that exist only on macOS are skipped on Linux, with a message: Nerd Fonts and desktop apps (Homebrew casks), and Colima
  (Docker's engine runs natively on Linux). `script/ask` does not ask about fonts or apps there.
- `bin/clipcopy` and `bin/clippaste` replace the direct `pbcopy`/`pbpaste` calls in tmux, `script/bootstrap` and the `pubkey` alias.

## Alternatives considered

- **Per-distro package lists (apt and others)**: faster for some packages, but one list per distribution to keep current.
- **Install Homebrew's requirements ourselves with the system package manager**: friendlier, but it is exactly the per-distro
  code we want to avoid, and it needs sudo and distro detection.
- **Install `mise` with its own installer on Linux**: works, but it splits `mise` upgrades between two tools ([0006](0006-brewfile-holds-system-packages-only.md)).

## Consequences

- One package list for both platforms, and `mise` stays upgraded by `brew upgrade`.
- Linux users must install a handful of build prerequisites once, by hand.
- Linux support was first exercised with a simulated `uname`, then in Ubuntu and Fedora containers. The OS, shell, tty and Homebrew location are now seams (`DOTFILES_OS`, `DOTFILES_SHELL`, `DOTFILES_TTY`, `DOTFILES_BREW_BINS`) that `script/test` drives with stubs; see the README.
- The shell we set up is the user's login shell (`$SHELL`: zsh or bash, `DOTFILES_SHELL` overrides), not a guess from the OS, so a Mac that still runs bash and a Linux box running zsh both work. Anything else falls back to zsh on macOS and bash on Linux. For bash, `bash/install.sh` adds a delimited block to `~/.bashrc` (and to the login file, since Terminal.app and ssh start login shells) that sources `bash/bashrc.sh`; symlinked files are never edited. The `aliases.zsh`, `env.zsh` and `keys.zsh` files were made to work in both shells and are shared; the genuinely zsh-only ones (`zsh/aliases.zsh`) have a bash twin, `bash/aliases.bash`. oh-my-zsh, its plugins and the typing helpers stay zsh-only, and `script/bootstrap` links `~/.zshrc` only for zsh users. Which topics apply to which OS and shell is declared once in `script/topics` and read through `topic_applies` (`script/lib/env.sh`, POSIX, shared by `bin/dot`, `script/ask` and `script/bootstrap`); the installers do not repeat the checks.
