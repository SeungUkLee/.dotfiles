#!/usr/bin/env bash
#
# First-time setup for a new Mac. Run once from the cloned repo:
#
#   ./bootstrap.sh
#
# Steps:
#   1. Install Determinate Nix (skipped if nix is already installed)
#   2. Symlink this repo to ~/.dotfiles
#   3. Check that the flake config matches this machine (user, home, platform)
#   4. Run the first `darwin-rebuild switch`
#
# After this, use ./rebuild.sh for every later change.

set -euo pipefail

FLAKE_HOST="mac"
DOTFILES_LINK="$HOME/.dotfiles"
NIX_DAEMON_PROFILE="/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh"
NIX_DEFAULT_BIN="/nix/var/nix/profiles/default/bin/nix"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
info() { printf '    %s\n' "$*"; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

#-------------------------------------------------------------------------------
# Preflight
#-------------------------------------------------------------------------------

[[ "$(uname -s)" == "Darwin" ]] || die "this script is for macOS only."
[[ "$EUID" -ne 0 ]] || die "do not run with sudo; the script asks for sudo when needed."
xcode-select -p >/dev/null 2>&1 \
  || die "Xcode Command Line Tools not found. Run 'xcode-select --install' first."

#-------------------------------------------------------------------------------
# Step 1. Install Determinate Nix
#-------------------------------------------------------------------------------

step "Step 1. Install Determinate Nix"

if command -v nix >/dev/null 2>&1 || [[ -x "$NIX_DEFAULT_BIN" ]]; then
  info "nix is already installed; skipping."
else
  curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix \
    | sh -s -- install --determinate
fi

# The installer only updates shells started after it; load nix into this one.
if ! command -v nix >/dev/null 2>&1 && [[ -r "$NIX_DAEMON_PROFILE" ]]; then
  # shellcheck disable=SC1090
  . "$NIX_DAEMON_PROFILE"
fi

NIX_BIN="$(command -v nix || echo "$NIX_DEFAULT_BIN")"
[[ -x "$NIX_BIN" ]] || die "nix not found after install. Open a new terminal and run this script again."
info "using $("$NIX_BIN" --version)"

#-------------------------------------------------------------------------------
# Step 2. Symlink this repo to ~/.dotfiles
#-------------------------------------------------------------------------------

step "Step 2. Link $DOTFILES_LINK -> $REPO_DIR"

# Guard against a self-referencing link (REPO_DIR must be the real path)
[[ "$REPO_DIR" != "$DOTFILES_LINK" ]] || die "repo path resolves to $DOTFILES_LINK itself; run the script from the real repo path."

if [[ -L "$DOTFILES_LINK" ]]; then
  current="$(readlink "$DOTFILES_LINK")"
  if [[ "$current" != "$REPO_DIR" ]]; then
    info "replacing existing link (was: $current)"
  fi
  ln -sfn "$REPO_DIR" "$DOTFILES_LINK"
elif [[ -e "$DOTFILES_LINK" ]]; then
  # A real directory here would make `ln -sfn` create a link *inside* it.
  [[ "$(cd "$DOTFILES_LINK" 2>/dev/null && pwd -P)" == "$REPO_DIR" ]] \
    || die "$DOTFILES_LINK exists and is not a symlink. Move it away and run again."
  info "this repo already lives at $DOTFILES_LINK; nothing to link."
else
  ln -s "$REPO_DIR" "$DOTFILES_LINK"
fi

#-------------------------------------------------------------------------------
# Step 3. Check the flake config against this machine
#-------------------------------------------------------------------------------

step "Step 3. Check flake config (#$FLAKE_HOST) against this machine"
info "evaluating the flake; the first run can take a while..."

# One evaluation, four lines: user, home, platform, dotfilesDir
# ${...} inside --apply is Nix interpolation, so single quotes are intended.
# shellcheck disable=SC2016
flake_values="$(
  "$NIX_BIN" eval --raw "$REPO_DIR#darwinConfigurations.$FLAKE_HOST.config" --apply '
    c: let user = c.system.primaryUser; in
    "${user}\n${c.users.users.${user}.home}\n${c.nixpkgs.hostPlatform.system}\n${c.home-manager.extraSpecialArgs.dotfilesDir}\n"
  '
)" || die "failed to evaluate the flake. Check flake.nix."

# (macOS ships bash 3.2: no mapfile, and a final `read` at EOF would trip `set -e`)
flake_user="$(sed -n 1p <<<"$flake_values")"
flake_home="$(sed -n 2p <<<"$flake_values")"
flake_platform="$(sed -n 3p <<<"$flake_values")"
flake_dotfiles="$(sed -n 4p <<<"$flake_values")"

case "$(uname -m)" in
  arm64)  machine_platform="aarch64-darwin" ;;
  x86_64) machine_platform="x86_64-darwin" ;;
  *)      die "unsupported architecture: $(uname -m)" ;;
esac

mismatch=0
check() { # name, flake value, machine value
  if [[ "$2" == "$3" ]]; then
    info "ok    $1: $2"
  else
    info "FAIL  $1: flake=$2, machine=$3"
    mismatch=1
  fi
}
check "user"        "$flake_user"     "$(id -un)"
check "home"        "$flake_home"     "$HOME"
check "platform"    "$flake_platform" "$machine_platform"
check "dotfilesDir" "$flake_dotfiles" "$DOTFILES_LINK"

(( mismatch == 0 )) || die "flake.nix does not match this machine. Update the 'mac' attrset in flake.nix."

#-------------------------------------------------------------------------------
# Step 4. First darwin-rebuild switch
#-------------------------------------------------------------------------------

step "Step 4. First darwin-rebuild switch"

# nix-darwin refuses to overwrite /etc files it does not recognize
# ("Unexpected files in /etc"). The Nix installer edits some of these,
# so move them aside the same way nix-darwin suggests.
for f in bashrc zprofile zshenv zshrc; do
  path="/etc/$f"
  if [[ -e "$path" && ! -L "$path" ]]; then
    info "moving $path -> $path.before-nix-darwin"
    sudo mv "$path" "$path.before-nix-darwin"
  fi
done

# Use darwin-rebuild from the nix-darwin version pinned in flake.lock,
# so the tool matches the config it applies.
sudo "$NIX_BIN" run --inputs-from "$DOTFILES_LINK" nix-darwin#darwin-rebuild -- \
  switch --flake "$DOTFILES_LINK#$FLAKE_HOST"

#-------------------------------------------------------------------------------
# Done
#-------------------------------------------------------------------------------

step "Done"
info "Open a new terminal (or log out and back in) to pick up the new shell,"
info "macOS defaults, and keybindings."
info "From now on, run ./rebuild.sh after changing the config."
