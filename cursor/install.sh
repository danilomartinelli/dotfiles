#!/bin/sh

set -e

# shellcheck disable=SC1091
. "$(CDPATH='' cd -P -- "$(dirname -- "$0")/../_scripts" && pwd)/installer-preamble.sh"

installer_require_darwin
installer_banner "setting up Cursor CLI"

installer_optional_command cursor-agent \
  "Cursor CLI not installed; skipping its update channel" "--cask cursor-cli"
installer_require_command jq

# Homebrew owns the Cursor CLI version (`cursor-cli` in the Brewfile). On any
# other channel the CLI updates itself on start into ~/.local/share/cursor-agent
# and links `cursor-agent` and `agent` into ~/.local/bin, a copy the cask never
# sees. The static channel turns that updater off and has no environment
# variable, so it is set in the CLI's own config, which also holds sign-in
# state and therefore stays machine-local: only this one key is written.
config=$HOME/.cursor/cli-config.json

if [ ! -e "$config" ]; then
  mkdir -p "$(dirname -- "$config")"
  printf '{\n  "channel": "static"\n}\n' >"$config"
  installer_item "set the Cursor CLI update channel to static"
elif [ "$(jq -r '.channel // empty' "$config" 2>/dev/null)" = static ]; then
  installer_note "Cursor CLI update channel already static"
# -e fails on an empty file, which yields no result at all.
elif updated=$(jq -e 'if type == "object" then .channel = "static"
    else error("not an object") end' "$config" 2>/dev/null); then
  # Rewritten in place, so the file keeps its mode.
  printf '%s\n' "$updated" >"$config"
  installer_item "set the Cursor CLI update channel to static"
else
  installer_warn "$config is not a JSON object; leaving the Cursor CLI channel alone"
fi

# A copy the updater installed before the channel was set keeps shadowing the
# cask wherever ~/.local/bin comes first on PATH.
if [ -d "$HOME/.local/share/cursor-agent" ]; then
  installer_warn "a self-updated Cursor CLI remains in ~/.local/share/cursor-agent"
  installer_hint "Move it and its ~/.local/bin links (agent, cursor-agent, cursor) aside"
fi

installer_success "Cursor CLI configured"
