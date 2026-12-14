#!/usr/bin/env bash
# Install personal Oh My Tmux settings. Run as your normal user, not sudo.
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
config="$here/tmux.conf.local"
xdg="${XDG_CONFIG_HOME:-$HOME/.config}"
upstream="$HOME/.tmux"
backup=""

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }
exists() { [[ -e "$1" || -L "$1" ]]; }

skip_packages=false
case "${1:-}" in
  --skip-packages) skip_packages=true ;;
  -h|--help) printf 'Usage: bash install.sh [--skip-packages]\n'; exit 0 ;;
  '') ;;
  *) fail "Unknown argument: $1" ;;
esac
[[ $# -le 1 ]] || fail 'Too many arguments'
[[ $EUID -ne 0 ]] || fail 'Run as your normal user; the script invokes sudo for packages only.'
[[ -f "$config" ]] || fail "Missing $config"
[[ "$xdg" = /* ]] || fail 'XDG_CONFIG_HOME must be an absolute path.'

if ! $skip_packages; then
  if command -v pacman >/dev/null 2>&1; then
    sudo pacman -S --needed tmux git bash perl gawk grep sed curl sysstat lm_sensors wl-clipboard xclip procps-ng coreutils
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y tmux git bash perl gawk grep sed curl sysstat lm-sensors wl-clipboard xclip procps coreutils
  else
    fail 'Unsupported package manager. Install tmux, git, perl, awk, grep, sed, curl, sysstat, lm_sensors, a clipboard utility and procps; rerun with --skip-packages.'
  fi
fi
for cmd in tmux git bash perl awk grep sed curl; do
  command -v "$cmd" >/dev/null 2>&1 || fail "Required command not found: $cmd"
done
for cmd in iostat sensors; do
  command -v "$cmd" >/dev/null 2>&1 || printf 'Warning: %s not installed; monitoring may be limited.\n' "$cmd" >&2
done

# Clone upstream and known plugins without deleting or updating existing copies.
clone_if_missing() {
  local url=$1 dest=$2 marker=$3
  if exists "$dest"; then
    [[ -f "$dest/$marker" ]] || fail "Existing path is not a usable checkout: $dest"
    printf 'Keeping %s\n' "$dest"
  else
    git clone --depth 1 --single-branch "$url" "$dest"
  fi
}
clone_if_missing https://github.com/gpakosz/.tmux.git "$upstream" .tmux.conf
# This is the standard Oh My Tmux plugin path for a home-directory install.
plugins="${TMUX_PLUGIN_MANAGER_PATH:-$upstream/plugins}"
mkdir -p -- "$plugins"
clone_if_missing https://github.com/tmux-plugins/tpm.git "$plugins/tpm" tpm
clone_if_missing https://github.com/tmux-plugins/tmux-cpu.git "$plugins/tmux-cpu" cpu.tmux
clone_if_missing https://github.com/tmux-plugins/tmux-resurrect.git "$plugins/tmux-resurrect" resurrect.tmux
clone_if_missing https://github.com/tmux-plugins/tmux-continuum.git "$plugins/tmux-continuum" continuum.tmux

# Move existing configs out of the active discovery paths, never delete them.
backup_file() {
  local path=$1 name=$2
  exists "$path" || return 0
  [[ ! -d "$path" || -L "$path" ]] || fail "Expected a file, found a directory: $path"
  if [[ -z "$backup" ]]; then
    mkdir -p -- "$HOME/.local/state/tmux-config-backups"
    backup=$(mktemp -d "$HOME/.local/state/tmux-config-backups/$(date +%Y%m%d-%H%M%S)-XXXXXX")
  fi
  mv -- "$path" "$backup/$name"
  printf 'Backed up %s -> %s/%s\n' "$path" "$backup" "$name"
}
# Avoid the conflicting XDG configuration encountered on Omarchy.
backup_file "$xdg/tmux/tmux.conf" xdg-tmux.conf
backup_file "$xdg/tmux/tmux.conf.local" xdg-tmux.conf.local
if [[ "$xdg" != "$HOME/.config" ]]; then
  backup_file "$HOME/.config/tmux/tmux.conf" default-xdg-tmux.conf
  backup_file "$HOME/.config/tmux/tmux.conf.local" default-xdg-tmux.conf.local
fi
if [[ ! -L "$HOME/.tmux.conf" || "$(readlink "$HOME/.tmux.conf")" != "$upstream/.tmux.conf" ]]; then
  backup_file "$HOME/.tmux.conf" home-tmux.conf
  ln -s -- "$upstream/.tmux.conf" "$HOME/.tmux.conf"
fi
if [[ -L "$HOME/.tmux.conf.local" || ! -f "$HOME/.tmux.conf.local" ]] || ! cmp -s -- "$config" "$HOME/.tmux.conf.local"; then
  backup_file "$HOME/.tmux.conf.local" home-tmux.conf.local
  install -m 0644 -- "$config" "$HOME/.tmux.conf.local"
fi

printf '\nInstallation complete.\n'
if [[ -n "$backup" ]]; then printf 'Original configs: %s\n' "$backup"; fi
if tmux has-session 2>/dev/null; then
  printf 'Existing tmux server left running. Reload it with: tmux source-file ~/.tmux.conf\n'
else
  printf 'Start tmux normally: tmux new -As main\n'
fi
printf 'Oh My Tmux activates the configured plugins at startup/reload.\n'
if [[ -f /etc/tmux.conf ]]; then printf 'Note: /etc/tmux.conf exists; it was not modified.\n'; fi
