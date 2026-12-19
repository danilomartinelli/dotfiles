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

# Install or update Orca's bundled skills in ~/.agents/skills (and link them
# into detected agent skill dirs). Reading the bundled registry is local and
# offline; clear profile overrides so Orca writes the canonical global paths.
if orca_skills_output=$(
  env -u XDG_CONFIG_HOME -u PI_CODING_AGENT_DIR -u CODEX_HOME -u CLAUDE_CONFIG_DIR \
    orca skills install --all
); then
  [ -z "$orca_skills_output" ] || printf '%s\n' "$orca_skills_output"
  case "$orca_skills_output" in
    *"skipped:"*)
      installer_warn "Orca skipped one or more bundled skills due to conflicts"
      installer_hint "Run orca skills install --all --dry-run to inspect conflicts"
      ;;
    *)
      installer_item "Orca bundled skills installed"
      ;;
  esac
else
  [ -z "$orca_skills_output" ] || printf '%s\n' "$orca_skills_output"
  installer_error "Failed to install Orca bundled skills"
  installer_hint "Run orca skills install --all --dry-run to inspect conflicts"
  exit 1
fi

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
