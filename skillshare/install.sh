#!/bin/sh

set -e

# shellcheck disable=SC1091
. "$(CDPATH='' cd -P -- "$(dirname -- "$0")/../_scripts" && pwd)/installer-preamble.sh"

installer_require_darwin
installer_banner "setting up Skillshare"

installer_optional_command skillshare "Skillshare not installed; skipping its configuration" \
  "skillshare"

# Skillshare writes config.yaml through the link when targets, hooks or sync
# settings change, so a change made from the CLI or desktop app shows up as a
# diff. Downloaded skills, agents, backups and local state stay in
# ~/.config/skillshare and ~/.local/{share,state}/skillshare, outside this repo.
installer_link_tool_config skillshare "Skillshare config" config.yaml

# Distribute MCP servers from skillshare/config.yaml to each agent's regular
# config file (including ~/.omp/agent/mcp.json). Syncing MCP is local and
# offline: it writes config files only and never starts servers. Clear profile
# overrides so Skillshare reads ~/.config/skillshare/config.yaml and writes the
# canonical default agent files.
if env -u XDG_CONFIG_HOME -u PI_CODING_AGENT_DIR -u CODEX_HOME -u CLAUDE_CONFIG_DIR \
  skillshare sync mcp -g --no-tui; then
  installer_item "Skillshare MCP servers synced"
else
  installer_error "Failed to sync MCP servers through Skillshare"
  installer_hint "Run skillshare sync mcp -g --dry-run to inspect conflicts"
  exit 1
fi

installer_success "Skillshare configured"
