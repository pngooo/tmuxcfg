# Personal tmux configuration

This folder stores the local configuration and a bootstrap installer for Oh My Tmux.

## Install

From the root of your dotfiles repository:

```sh
bash tmux/install.sh
```

Designed for Omarchy/Arch Linux; includes a Debian/Ubuntu apt package branch. For other systems, install the dependencies manually and use `bash tmux/install.sh --skip-packages`.
Run as your regular user, not with `sudo`. Internet access is required for initial downloads. The installer backs up active home/XDG configurations to `~/.local/state/tmux-config-backups/`, keeps existing upstream/plugin checkouts, and installs the local config as a copy. It never kills tmux or changes `/etc/tmux.conf`.

Launch `tmux new -As main`, or if your server is already running, `tmux source-file ~/.tmux.conf`. Oh My Tmux initializes its plugins automatically; use Ctrl+B then Shift+I if necessary.

## Save local changes to the repository

From the repo root:

```sh
cp ~/.tmux.conf.local tmux/tmux.conf.local
git diff -- tmux/tmux.conf.local
```

Commit only the configuration and installer, not `~/.tmux/` or session snapshots, which can contain commands, paths and terminal output. The included config is the previously supplied themed version; copy your actual machine's config to capture later changes.

## Dependencies

Oh My Tmux (https://github.com/gpakosz/.tmux) and its built-in TPM integration; tmux-cpu, tmux-resurrect, tmux-continuum. Upstream/plugin versions are not pinned. Existing checkouts are not explicitly updated by this installer; the supplied config enables Oh My Tmux's automatic plugin updates. Session restoration is local to the machine and does not restore process memory.
