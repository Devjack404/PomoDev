#!/usr/bin/env bash
# Memasang lewat symlink, jadi perubahan di repo langsung dipakai.
set -euo pipefail
repo=$(cd "$(dirname "$0")" && pwd)

taut() {
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    echo "Berhenti: $2 sudah ada dan bukan symlink."; exit 1
  fi
  mkdir -p "$(dirname "$2")"
  ln -sfn "$1" "$2"
  echo "$2 -> $1"
}

taut "$repo" "${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins/pomoDev"
taut "$repo/bin/pomodev" "$HOME/.local/bin/pomodev"
echo "Lanjut: Dux Settings > Plugins, aktifkan PomoDev, lalu tambahkan ke bar."
