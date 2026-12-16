#!/bin/sh

set -e

# shellcheck disable=SC1091
. "$(CDPATH='' cd -P -- "$(dirname -- "$0")/../_scripts" && pwd)/installer-preamble.sh"

installer_require_darwin
installer_banner "setting up omp"

installer_optional_command omp "omp not installed; skipping its configuration" \
  "can1357/tap/omp"

# omp's user configuration lives in its agent directory, not ~/.config. Both
# files are credential-free: sign-ins, sessions and history stay in that
# directory's databases. omp writes config.yml from /settings and mcp.json
# from /mcp, through the links, so a change made there shows up as a diff.
link_agent_file() {
  installer_link_config --label "$1" "$TOPIC_DIR/$2" "$HOME/.omp/agent/$2"
}

link_agent_file "omp settings" config.yml
link_agent_file "omp MCP servers" mcp.json

installer_success "omp configured"
