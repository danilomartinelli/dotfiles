#!/bin/sh

set -e

# shellcheck disable=SC1091
. "$(CDPATH='' cd -P -- "$(dirname -- "$0")/../_scripts" && pwd)/installer-preamble.sh"

installer_require_darwin
installer_banner "setting up global agent instructions"

# omp is the one coding agent, and it reads user-level instructions only from
# its own agent directory; other tools' home directories are never read.
installer_link_config --label "omp instructions" \
  "$TOPIC_DIR/instructions.md" "$HOME/.omp/agent/AGENTS.md"

# The agents that read the instructions from these paths have been removed.
# A link this checkout owns is retired; anything else at the path is kept.
retire_instructions() {
  installer_link_config --remove-owned --label "$1 instructions" \
    "$TOPIC_DIR/instructions.md" "$2"
}

retire_instructions "Claude Code" "$HOME/.claude/CLAUDE.md"
retire_instructions Codex "$HOME/.codex/AGENTS.md"
retire_instructions OpenCode "$(installer_config_dir opencode)/AGENTS.md"
retire_instructions Antigravity "$HOME/.gemini/AGENTS.md"
retire_instructions "Kimi Code" "$HOME/.agents/AGENTS.md"

installer_success "Global agent instructions configured"
