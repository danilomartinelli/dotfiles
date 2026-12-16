#!/bin/sh

set -e

# shellcheck disable=SC1091
. "$(CDPATH='' cd -P -- "$(dirname -- "$0")/../_scripts" && pwd)/installer-preamble.sh"

installer_require_darwin
installer_banner "setting up Orca"

installer_optional_command orca "Orca not installed; skipping its configuration" \
  "--cask stablyai/orca/orca"

# Orca keeps its own settings, MCP servers, accounts and bots in its profile
# database and ~/.orca, which stay Orca's (orca/README.md). The one file of
# stable configuration it reads from disk is the pstack plugin's model routing.
installer_link_config --label "pstack model routing" \
  "$TOPIC_DIR/pstack-models.json" "$(installer_config_dir pstack-orca)/models.json"

# omp is the one agent CLI. Orca updates every agent CLI it finds, through
# that CLI's own updater, and links new hook scripts into its configuration;
# a removed CLI left on PATH would be updated and wired again outside any
# declaration here.
for agent in claude codex cursor-agent agy grok opencode dsh herdr-app; do
  if found=$(command -v "$agent" 2>/dev/null); then
    installer_warn "$agent is still installed at $found; omp is the only agent CLI"
  fi
done

installer_success "Orca configured"
