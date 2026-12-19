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

installer_success "Skillshare configured"
