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

# omp is the primary coding harness. claude, codex and agy are declared as
# Homebrew casks only so Orca can track provider usage limits (ADR-0010);
# every other removed agent CLI left on PATH is warned about because Orca
# would otherwise keep updating and wiring it outside any declaration here.
for agent in cursor-agent grok opencode dsh herdr-app; do
  if found=$(command -v "$agent" 2>/dev/null); then
    installer_warn "$agent is still installed at $found; removed agent CLIs are not managed here"
  fi
done

installer_success "Orca configured"
