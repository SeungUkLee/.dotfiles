#!/usr/bin/env bash
set -euo pipefail

FLAKE_HOST="mac"
DOTFILES_LINK="$HOME/.dotfiles"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

# Keep ~/.dotfiles pointing at this repo (skip if the repo itself lives there)
if [[ "$DIR" != "$DOTFILES_LINK" ]]; then
  ln -sfn "$DIR" "$DOTFILES_LINK"
fi

command -v darwin-rebuild >/dev/null 2>&1 \
  || { echo "error: darwin-rebuild not found. Run ./bootstrap.sh first." >&2; exit 1; }

# Extra args are passed through, e.g. ./rebuild.sh --show-trace
exec sudo darwin-rebuild switch --flake "$DOTFILES_LINK#$FLAKE_HOST" "$@"
