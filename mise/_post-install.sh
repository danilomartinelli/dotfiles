#!/bin/sh
# Reconcile installed packages after the installer's locked installation.

set -e

DOTFILES_ROOT=$(CDPATH='' cd -P -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source=_scripts/installer-output.sh
# shellcheck disable=SC1091
. "$DOTFILES_ROOT/_scripts/installer-output.sh"
mise_policy=$DOTFILES_ROOT/_scripts/mise-policy

# Pruning shares the same locked policy as installation and lookups. It runs
# first because it can remove the Python runtime the formatter environment
# links to; the reconciliation below must see that and rebuild in this run.
"$mise_policy" "$DOTFILES_ROOT" run prune --yes >/dev/null 2>&1 || true

# Mise's installation identity is the main package version, so changed extras
# or a removed interpreter can otherwise remain stale behind an unchanged lock.
mdformat_install_dir=$("$mise_policy" "$DOTFILES_ROOT" run where pipx:mdformat 2>/dev/null) || mdformat_install_dir=''
if [ -n "$mdformat_install_dir" ]; then
  installer_banner "Reconciling Mise formatter plugins"
  if ! "$mise_policy" "$DOTFILES_ROOT" run exec python -- python3 "$DOTFILES_ROOT/mise/_extras.py" \
    "$mdformat_install_dir"; then
    installer_error "Failed to reconcile Mise formatter plugins"
    exit 1
  fi
fi
