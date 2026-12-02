#!/bin/sh

set -e

# shellcheck disable=SC1091
. "$(CDPATH='' cd -P -- "$(dirname -- "$0")/../_scripts" && pwd)/installer-preamble.sh"

installer_require_darwin
installer_banner "setting up OpenCode configuration"

installer_link_tool_config opencode "OpenCode config" opencode.jsonc

# OpenCode v2 saves a setting or a remembered view by writing a new cli.json
# over this path, which replaces the link with a copy of its own. Keep that copy
# rather than back it up: the backup slot would be full on the second save, and
# the copy holds state the user chose.
installer_link_config --policy preserve-existing --label "OpenCode CLI config" \
  "$TOPIC_DIR/cli.json" "$(installer_config_dir opencode)/cli.json"

# OpenCode v1 read its terminal settings from here; v2 reads cli.json.
installer_link_config --remove-owned --label "OpenCode v1 TUI config" \
  "$TOPIC_DIR/tui.jsonc" "$(installer_config_dir opencode)/tui.jsonc"

installer_success "OpenCode configured"
