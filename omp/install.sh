#!/bin/sh

set -e

# shellcheck disable=SC1091
. "$(CDPATH='' cd -P -- "$(dirname -- "$0")/../_scripts" && pwd)/installer-preamble.sh"

installer_require_darwin
installer_banner "setting up omp"

# Skillshare owns ~/.omp/agent/mcp.json as a regular file and refuses to sync
# through a symlink. Retire any link this checkout used to place there even
# when omp is absent; leave Skillshare's regular file or any foreign link alone.
installer_link_config --remove-owned --label "omp MCP servers" \
  "$TOPIC_DIR/mcp.json" "$HOME/.omp/agent/mcp.json"

installer_optional_command omp "omp not installed; skipping its configuration" \
  "can1357/tap/omp"

# omp's user configuration lives in its agent directory, not ~/.config.
# config.yml is credential-free: sign-ins, sessions and history stay in that
# directory's databases. omp writes config.yml from /settings through the link,
# so a change made there shows up as a diff.
installer_link_config --label "omp settings" \
  "$TOPIC_DIR/config.yml" "$HOME/.omp/agent/config.yml"

installer_success "omp configured"
