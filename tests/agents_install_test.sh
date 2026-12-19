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

test_omp_links_its_settings_and_mcp_servers() {
  local fixture file
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/omp" <<<'#!/bin/sh'
  mkdir -p "$fixture/home/.omp/agent"
  printf 'chosen before\n' >"$fixture/home/.omp/agent/config.yml"
  invoke_topic "$fixture" omp

  for file in config.yml mcp.json; do
    assert_links_to "$fixture/home/.omp/agent/$file" "$REPOSITORY_ROOT/omp/$file"
  done
  assert_contains "$fixture/home/.omp/agent/config.yml.backup" 'chosen before'
}

test_omp_configuration_waits_for_omp() {
  local fixture
  fixture=$(installer_fixture)
  invoke_topic "$fixture" omp

  [ ! -e "$fixture/home/.omp" ] || scenario_fail 'omp configuration linked without omp'
  assert_contains "$fixture/stderr.log" 'omp not installed'
}

test_orca_links_the_pstack_model_routing() {
  local fixture
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/orca" <<<'#!/bin/sh'
  invoke_topic "$fixture" orca

  assert_links_to "$fixture/home/.config/pstack-orca/models.json" \
    "$REPOSITORY_ROOT/orca/pstack-models.json"
  assert_not_contains "$fixture/stderr.log" 'is still installed'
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

test_skillshare_links_its_config_and_backs_up_existing() {
  local fixture
  fixture=$(installer_fixture)
  scenario_write_executable "$fixture/fake-bin/skillshare" <<<'#!/bin/sh'
  mkdir -p "$fixture/home/.config/skillshare"
  printf 'previous config\n' >"$fixture/home/.config/skillshare/config.yaml"
  invoke_topic "$fixture" skillshare

  assert_links_to "$fixture/home/.config/skillshare/config.yaml" \
    "$REPOSITORY_ROOT/skillshare/config.yaml"
  assert_contains "$fixture/home/.config/skillshare/config.yaml.backup" 'previous config'

  invoke_topic "$fixture" skillshare
  assert_count "$fixture/stdout.log" 'Skillshare config already linked' 1
}

test_skillshare_configuration_waits_for_skillshare() {
  local fixture
  fixture=$(installer_fixture)
  invoke_topic "$fixture" skillshare

  [ ! -e "$fixture/home/.config/skillshare" ] \
    || scenario_fail 'Skillshare configuration linked without skillshare'
  assert_contains "$fixture/stderr.log" 'Skillshare not installed'
}

scenario_run 'omp reads the shared instructions' test_omp_reads_the_shared_instructions
scenario_run 'existing instructions are backed up once' \
  test_existing_instructions_are_backed_up_once
scenario_run 'a second run reports the link current' test_a_second_run_reports_the_link_current
scenario_run 'the retired instructions links are removed' \
  test_the_retired_instructions_links_are_removed
scenario_run 'foreign instructions at a retired path are kept' \
  test_foreign_instructions_at_a_retired_path_are_kept
scenario_run 'omp links its settings and MCP servers' \
  test_omp_links_its_settings_and_mcp_servers
scenario_run 'omp configuration waits for omp' test_omp_configuration_waits_for_omp
scenario_run 'Orca links the pstack model routing' test_orca_links_the_pstack_model_routing
scenario_run 'Orca names a removed agent CLI left on PATH' \
  test_orca_names_a_removed_agent_cli_left_on_path
scenario_run 'pstack routes every role to omp' test_pstack_routes_every_role_to_omp
scenario_run 'Skillshare links its config and backs up an existing file' \
  test_skillshare_links_its_config_and_backs_up_existing
scenario_run 'Skillshare configuration waits for skillshare' \
  test_skillshare_configuration_waits_for_skillshare

scenario_finish
