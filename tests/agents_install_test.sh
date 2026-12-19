#!/usr/bin/env bash
#
# The agent topics: the shared instructions omp reads, omp's own settings, and
# the Orca configuration that runs it.

set -u

TEST_DIR=$(CDPATH='' cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPOSITORY_ROOT=$(CDPATH='' cd -P -- "$TEST_DIR/.." && pwd)
# shellcheck source=tests/_support/shell-scenario.sh
source "$TEST_DIR/_support/shell-scenario.sh"
# shellcheck source=tests/_support/stubs.sh
source "$TEST_DIR/_support/stubs.sh"
# shellcheck source=tests/_support/fixture.sh
# shellcheck disable=SC1091
source "$TEST_DIR/_support/fixture.sh"
scenario_init dotfiles-agents-install-tests

invoke_topic() {
  local fixture=$1
  local topic=$2
  fixture_run "$fixture" -- "$REPOSITORY_ROOT/$topic/install.sh"
}

assert_links_to() {
  local link=$1
  local source=$2

  [ -L "$link" ] || {
    scenario_fail "$link is not a symbolic link"
    return 1
  }
  assert_equal "$source" "$(readlink "$link")" "source of $link"
}

test_omp_reads_the_shared_instructions() {
  local fixture
  fixture=$(installer_fixture)
  invoke_topic "$fixture" agents

  assert_links_to "$fixture/home/.omp/agent/AGENTS.md" \
    "$REPOSITORY_ROOT/agents/instructions.md"
}

test_existing_instructions_are_backed_up_once() {
  local fixture
  fixture=$(installer_fixture)
  mkdir -p "$fixture/home/.omp/agent"
  printf 'hand-written\n' >"$fixture/home/.omp/agent/AGENTS.md"
  invoke_topic "$fixture" agents

  assert_contains "$fixture/home/.omp/agent/AGENTS.md.backup" 'hand-written'
  assert_links_to "$fixture/home/.omp/agent/AGENTS.md" \
    "$REPOSITORY_ROOT/agents/instructions.md"
}

test_a_second_run_reports_the_link_current() {
  local fixture
  fixture=$(installer_fixture)
  invoke_topic "$fixture" agents
  invoke_topic "$fixture" agents

  assert_count "$fixture/stdout.log" 'instructions already linked' 1
}

# Claude Code, Codex, OpenCode, Antigravity and Kimi Code read the shared
# instructions from their own directories until they were removed.
test_the_retired_instructions_links_are_removed() {
  local fixture link
  local -a retired=(.claude/CLAUDE.md .codex/AGENTS.md .config/opencode/AGENTS.md
    .gemini/AGENTS.md .agents/AGENTS.md)
  fixture=$(installer_fixture)
  for link in "${retired[@]}"; do
    mkdir -p "$(dirname -- "$fixture/home/$link")"
    ln -s "$REPOSITORY_ROOT/agents/instructions.md" "$fixture/home/$link"
  done
  invoke_topic "$fixture" agents

  for link in "${retired[@]}"; do
    [ ! -L "$fixture/home/$link" ] || scenario_fail "the retired link ~/$link is still present"
  done
}

test_foreign_instructions_at_a_retired_path_are_kept() {
  local fixture
  fixture=$(installer_fixture)
  mkdir -p "$fixture/home/.agents"
  printf 'hand-written\n' >"$fixture/home/.agents/AGENTS.md"
  invoke_topic "$fixture" agents

  assert_contains "$fixture/home/.agents/AGENTS.md" 'hand-written'
}

test_omp_links_its_settings_and_retires_the_mcp_link() {
  local fixture
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/omp" <<<'#!/bin/sh'
  mkdir -p "$fixture/home/.omp/agent"
  printf 'chosen before\n' >"$fixture/home/.omp/agent/config.yml"
  ln -s "$REPOSITORY_ROOT/omp/mcp.json" "$fixture/home/.omp/agent/mcp.json"
  invoke_topic "$fixture" omp

  assert_links_to "$fixture/home/.omp/agent/config.yml" "$REPOSITORY_ROOT/omp/config.yml"
  assert_contains "$fixture/home/.omp/agent/config.yml.backup" 'chosen before'
  [ ! -L "$fixture/home/.omp/agent/mcp.json" ] \
    || scenario_fail 'retired omp MCP symlink is still present'
}

test_omp_leaves_skillshare_mcp_file_alone() {
  local fixture
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/omp" <<<'#!/bin/sh'
  mkdir -p "$fixture/home/.omp/agent"
  printf '{"mcpServers":{}}\n' >"$fixture/home/.omp/agent/mcp.json"
  invoke_topic "$fixture" omp

  [ -f "$fixture/home/.omp/agent/mcp.json" ] && [ ! -L "$fixture/home/.omp/agent/mcp.json" ] \
    || scenario_fail 'regular mcp.json must stay a regular file'
  assert_contains "$fixture/home/.omp/agent/mcp.json" '"mcpServers"'
}

test_omp_configuration_waits_for_omp() {
  local fixture
  fixture=$(installer_fixture)
  invoke_topic "$fixture" omp

  [ ! -e "$fixture/home/.omp" ] || scenario_fail 'omp configuration linked without omp'
  assert_contains "$fixture/stderr.log" 'omp not installed'
}

test_omp_retires_legacy_mcp_link_even_when_omp_is_absent() {
  local fixture
  fixture=$(installer_fixture)
  mkdir -p "$fixture/home/.omp/agent"
  ln -s "$REPOSITORY_ROOT/omp/mcp.json" "$fixture/home/.omp/agent/mcp.json"
  invoke_topic "$fixture" omp

  [ ! -L "$fixture/home/.omp/agent/mcp.json" ] \
    || scenario_fail 'retired omp MCP symlink must be removed even without omp'
  [ ! -e "$fixture/home/.omp/agent/config.yml" ] \
    || scenario_fail 'omp settings must not link without omp'
  assert_contains "$fixture/stderr.log" 'omp not installed'
}

test_orca_links_the_pstack_model_routing() {
  local fixture
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/orca" <<'EOF'
#!/bin/sh
printf 'orca %s|xdg=%s|pi=%s|codex=%s|claude=%s\n' \
  "$*" "${XDG_CONFIG_HOME-}" "${PI_CODING_AGENT_DIR-}" "${CODEX_HOME-}" "${CLAUDE_CONFIG_DIR-}" \
  >>"$SCENARIO_EVENT_LOG"
exit "${FAIL_ORCA_SKILLS_INSTALL:-0}"
EOF
  fixture_run "$fixture" \
    XDG_CONFIG_HOME="$fixture/other-xdg" \
    PI_CODING_AGENT_DIR="$fixture/other-omp" \
    CODEX_HOME="$fixture/other-codex" \
    CLAUDE_CONFIG_DIR="$fixture/other-claude" \
    -- "$REPOSITORY_ROOT/orca/install.sh"

  assert_links_to "$fixture/home/.config/pstack-orca/models.json" \
    "$REPOSITORY_ROOT/orca/pstack-models.json"
  assert_contains "$fixture/events.log" \
    'orca skills install --all|xdg=|pi=|codex=|claude='
  assert_contains "$fixture/stdout.log" 'Orca bundled skills installed'
  assert_not_contains "$fixture/stderr.log" 'is still installed'

  invoke_topic "$fixture" orca
  assert_count "$fixture/stdout.log" 'pstack model routing already linked' 1
}

test_orca_warns_when_bundled_skills_are_skipped() {
  local fixture
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/orca" <<'EOF'
#!/bin/sh
printf "orca-cli: No change · 1 skipped: A different skill uses this name\n"
EOF
  invoke_topic "$fixture" orca

  assert_contains "$fixture/stdout.log" '1 skipped:'
  assert_not_contains "$fixture/stdout.log" 'Orca bundled skills installed'
  assert_contains "$fixture/stderr.log" 'Orca skipped one or more bundled skills due to conflicts'
  assert_contains "$fixture/stderr.log" 'orca skills install --all --dry-run'
}

test_orca_fails_loudly_when_skills_install_fails() {
  local fixture
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/orca" <<'EOF'
#!/bin/sh
printf 'permission denied\n' >&2
exit 1
EOF
  assert_fails_with_status 1 invoke_topic "$fixture" orca
  assert_contains "$fixture/stderr.log" 'Failed to install Orca bundled skills'
  assert_contains "$fixture/stderr.log" 'orca skills install --all --dry-run'
}

test_orca_configuration_waits_for_orca() {
  local fixture
  fixture=$(installer_fixture)
  invoke_topic "$fixture" orca

  [ ! -e "$fixture/home/.config/pstack-orca" ] \
    || scenario_fail 'Orca configuration linked without orca'
  assert_contains "$fixture/stderr.log" 'Orca not installed'
}

# Orca updates every agent CLI it finds through the CLI's own updater, so a
# removed one left on PATH is named, while claude, codex and agy stay quiet
# because they are declared for Orca usage-limit tracking.
test_orca_names_a_removed_agent_cli_left_on_path() {
  local fixture cli
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/orca" <<<'#!/bin/sh'
  scenario_write_executable "$fixture/fake-bin/cursor-agent" <<<'#!/bin/sh'
  for cli in claude codex agy; do
    scenario_write_executable "$fixture/fake-bin/$cli" <<<'#!/bin/sh'
  done
  invoke_topic "$fixture" orca

  assert_contains "$fixture/stderr.log" \
    "cursor-agent is still installed at $fixture/fake-bin/cursor-agent"
  for cli in claude codex agy; do
    assert_not_contains "$fixture/stderr.log" "$cli is still installed"
  done
}

# omp routes every pstack role, because it is the primary coding harness.
test_pstack_routes_every_role_to_omp() {
  jq -e '[.roles[] | if type == "array" then .[] else . end | .agent]
    | length > 0 and all(. == "omp")' \
    "$REPOSITORY_ROOT/orca/pstack-models.json" >/dev/null \
    || scenario_fail 'every pstack role must name omp'
}

test_skillshare_links_its_config_and_syncs_mcp() {
  local fixture
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/skillshare" <<'EOF'
#!/bin/sh
printf 'skillshare %s|xdg=%s|pi=%s|codex=%s|claude=%s\n' \
  "$*" "${XDG_CONFIG_HOME-}" "${PI_CODING_AGENT_DIR-}" "${CODEX_HOME-}" "${CLAUDE_CONFIG_DIR-}" \
  >>"$SCENARIO_EVENT_LOG"
exit "${FAIL_SKILLSHARE_SYNC_MCP:-0}"
EOF
  mkdir -p "$fixture/home/.config/skillshare"
  printf 'previous config\n' >"$fixture/home/.config/skillshare/config.yaml"
  fixture_run "$fixture" \
    XDG_CONFIG_HOME="$fixture/other-xdg" \
    PI_CODING_AGENT_DIR="$fixture/other-omp" \
    CODEX_HOME="$fixture/other-codex" \
    CLAUDE_CONFIG_DIR="$fixture/other-claude" \
    -- "$REPOSITORY_ROOT/skillshare/install.sh"

  assert_links_to "$fixture/home/.config/skillshare/config.yaml" \
    "$REPOSITORY_ROOT/skillshare/config.yaml"
  assert_contains "$fixture/home/.config/skillshare/config.yaml.backup" 'previous config'
  assert_contains "$fixture/events.log" \
    'skillshare sync mcp -g --no-tui|xdg=|pi=|codex=|claude='
  assert_contains "$fixture/stdout.log" 'Skillshare MCP servers synced'

  invoke_topic "$fixture" skillshare
  assert_count "$fixture/stdout.log" 'Skillshare config already linked' 1
}

test_skillshare_fails_loudly_when_mcp_sync_fails() {
  local fixture
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/skillshare" <<'EOF'
#!/bin/sh
printf 'conflict in mcp.json\n' >&2
exit 1
EOF
  assert_fails_with_status 1 invoke_topic "$fixture" skillshare
  assert_contains "$fixture/stderr.log" 'Failed to sync MCP servers through Skillshare'
  assert_contains "$fixture/stderr.log" 'skillshare sync mcp -g --dry-run'
}

test_skillshare_configuration_waits_for_skillshare() {
  local fixture
  fixture=$(installer_fixture)
  invoke_topic "$fixture" skillshare

  [ ! -e "$fixture/home/.config/skillshare" ] \
    || scenario_fail 'Skillshare configuration linked without skillshare'
  assert_contains "$fixture/stderr.log" 'Skillshare not installed'
}

# Orca owns its bundled skills and pstack-orca skills in ~/.agents/skills,
# ~/.claude/skills, ~/.gemini/config/skills and ~/.claude/agents; Skillshare
# must neither target those directories (or declare claude under targets:, which
# implicitly scans ~/.claude/skills and ~/.claude/agents) nor register a second
# pstack-orca plugin for omp, while syncing personal skills to omp and MCP
# servers to claude, codex and omp.
test_skillshare_config_keeps_orca_pstack_dirs_external() {
  local cfg=$REPOSITORY_ROOT/skillshare/config.yaml
  local target

  if grep -Eq '[~]/\.agents/skills|[~]/\.gemini/config/skills|[~]/\.claude/(skills|agents)' "$cfg"; then
    scenario_fail 'skillshare/config.yaml must not target Orca-owned skill or agent dirs'
  fi
  if awk '
    /^targets:/ { in_targets = 1; next }
    in_targets && /^[^ ]/ { in_targets = 0 }
    in_targets && /^  claude:/ { found = 1 }
    END { exit !found }
  ' "$cfg"; then
    scenario_fail 'skillshare/config.yaml must not declare claude under targets: (scans ~/.claude/agents)'
  fi
  if grep -Eq '^plugins:' "$cfg"; then
    scenario_fail 'skillshare/config.yaml must not duplicate Orca pstack-orca via omp plugins'
  fi
  awk '
    /^  omp:/ { in_omp = 1; next }
    in_omp && /^  [^ ]/ { in_omp = 0 }
    in_omp && /path:[[:space:]]+~\/\.omp\/agent\/skills$/ { found_path = 1 }
    in_omp && /enabled:[[:space:]]+false/ { disabled = 1 }
    END { exit !(found_path && !disabled) }
  ' "$cfg" || scenario_fail 'skillshare/config.yaml must enable omp skills at ~/.omp/agent/skills'
  for target in claude codex omp; do
    awk -v target="$target" '
      /^mcp:/ { in_mcp = 1; next }
      in_mcp && /^[^ ]/ { in_mcp = 0 }
      in_mcp && /^  targets:/ { in_targets = 1; next }
      in_targets && /^  [^ ]/ { in_targets = 0 }
      in_targets && $0 == "    - " target { found = 1 }
      END { exit !found }
    ' "$cfg" || scenario_fail "skillshare/config.yaml must include $target in mcp.targets"
  done
}

scenario_run 'omp reads the shared instructions' test_omp_reads_the_shared_instructions
scenario_run 'existing instructions are backed up once' \
  test_existing_instructions_are_backed_up_once
scenario_run 'a second run reports the link current' test_a_second_run_reports_the_link_current
scenario_run 'the retired instructions links are removed' \
  test_the_retired_instructions_links_are_removed
scenario_run 'foreign instructions at a retired path are kept' \
  test_foreign_instructions_at_a_retired_path_are_kept
scenario_run 'omp links its settings and retires the MCP link' \
  test_omp_links_its_settings_and_retires_the_mcp_link
scenario_run 'omp leaves Skillshare MCP regular file alone' \
  test_omp_leaves_skillshare_mcp_file_alone
scenario_run 'omp configuration waits for omp' test_omp_configuration_waits_for_omp
scenario_run 'omp retires legacy MCP link even when omp is absent' \
  test_omp_retires_legacy_mcp_link_even_when_omp_is_absent
scenario_run 'Orca links the pstack model routing and installs bundled skills' \
  test_orca_links_the_pstack_model_routing
scenario_run 'Orca warns when bundled skills are skipped due to conflicts' \
  test_orca_warns_when_bundled_skills_are_skipped
scenario_run 'Orca fails loudly when bundled skills install fails' \
  test_orca_fails_loudly_when_skills_install_fails
scenario_run 'Orca configuration waits for orca' \
  test_orca_configuration_waits_for_orca
scenario_run 'Orca names a removed agent CLI left on PATH' \
  test_orca_names_a_removed_agent_cli_left_on_path
scenario_run 'pstack routes every role to omp' test_pstack_routes_every_role_to_omp
scenario_run 'Skillshare links its config and syncs MCP servers' \
  test_skillshare_links_its_config_and_syncs_mcp
scenario_run 'Skillshare fails loudly when MCP sync fails' \
  test_skillshare_fails_loudly_when_mcp_sync_fails
scenario_run 'Skillshare configuration waits for skillshare' \
  test_skillshare_configuration_waits_for_skillshare
scenario_run 'Skillshare config keeps Orca pstack-orca dirs external' \
  test_skillshare_config_keeps_orca_pstack_dirs_external

scenario_finish
