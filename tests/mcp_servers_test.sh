#!/usr/bin/env bash
#
# The MCP server catalog and its one consumer: what it renders into the tracked
# skillshare/config.yaml.

set -euo pipefail

TEST_DIR=$(CDPATH='' cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPOSITORY_ROOT=$(CDPATH='' cd -P -- "$TEST_DIR/.." && pwd)
# shellcheck source=tests/_support/shell-scenario.sh
# shellcheck disable=SC1091
source "$TEST_DIR/_support/shell-scenario.sh"
# shellcheck source=tests/_support/stubs.sh
# shellcheck disable=SC1091
source "$TEST_DIR/_support/stubs.sh"
# shellcheck source=tests/_support/fixture.sh
# shellcheck disable=SC1091
source "$TEST_DIR/_support/fixture.sh"
scenario_init dotfiles-mcp-servers-tests

TAB=$'\t'

# A checkout holding the consumer, a two-row catalog, and a Skillshare config
# carrying stale servers, default mcp.targets, sibling settings, and comments.
new_fixture() {
  local fixture file
  fixture=$(installer_fixture)
  for file in _scripts/mcp-servers _scripts/yaml_splice.py \
    _scripts/catalog.sh _scripts/installer-output.sh \
    agents/_mcp-servers-rules.sh; do
    mkdir -p "$fixture/checkout/$(dirname "$file")"
    cp "$REPOSITORY_ROOT/$file" "$fixture/checkout/$file"
  done
  ln -s "$(command -v jq)" "$fixture/fake-bin/jq"
  ln -s "$(command -v python3)" "$fixture/fake-bin/python3"

  scenario_write_file "$fixture/checkout/agents/_mcp-servers.tsv" <<EOF
# name, transport, target, environment
local-one${TAB}local${TAB}tool serve --mcp${TAB}TOOL_QUIET=1 TOOL_MODE=a
remote-one${TAB}remote${TAB}https://example.invalid/mcp${TAB}-
EOF
  scenario_write_file "$fixture/checkout/skillshare/config.yaml" <<'EOF'
# yaml-language-server: $schema=https://example.invalid/skillshare.json
mode: merge
mcp:
  servers:
    stale:
      url: https://stale.invalid
      targets: []
  # Comment inside servers at sibling indent must not keep stale-two behind.
    stale-two:
      url: https://stale-two.invalid
      targets: []
  targets:
    - claude
    - codex
    - omp
# Section comment outside mcp must be preserved.
hooks:
  external:
    - file: orca-*.ts
EOF
  printf '%s\n' "$fixture"
}

# Usage: run_consumer <fixture> <operation> [option]
run_consumer() {
  local fixture=$1
  shift
  fixture_run "$fixture" -- "$fixture/checkout/_scripts/mcp-servers" "$@"
}

test_the_tracked_file_matches_the_catalog() {
  local fixture
  fixture=$(scenario_tmpdir tracked)
  "$REPOSITORY_ROOT/_scripts/mcp-servers" render --check >"$fixture/stdout.log" 2>&1 \
    || scenario_fail "skillshare/config.yaml is stale:"$'\n'"$(cat "$fixture/stdout.log")"
}

test_rendering_replaces_the_servers_and_preserves_mcp_targets() {
  local fixture expected_yaml
  fixture=$(new_fixture)
  run_consumer "$fixture" render

  expected_yaml=$(
    cat <<'EOF'
# yaml-language-server: $schema=https://example.invalid/skillshare.json
mode: merge
mcp:
  servers:
    local-one:
      command: mise
      args:
        - exec
        - --
        - tool
        - serve
        - --mcp
      env:
        TOOL_QUIET: "1"
        TOOL_MODE: a
    remote-one:
      url: https://example.invalid/mcp
  targets:
    - claude
    - codex
    - omp
# Section comment outside mcp must be preserved.
hooks:
  external:
    - file: orca-*.ts
EOF
  )
  assert_equal "$expected_yaml" "$(cat "$fixture/checkout/skillshare/config.yaml")" \
    'rendered skillshare config'
}

test_a_stale_file_fails_the_check_and_is_left_alone() {
  local fixture before_skillshare
  fixture=$(new_fixture)
  before_skillshare=$(cat "$fixture/checkout/skillshare/config.yaml")

  assert_fails_with_status 1 run_consumer "$fixture" render --check
  assert_contains "$fixture/stderr.log" 'skillshare/config.yaml is stale'
  assert_equal "$before_skillshare" "$(cat "$fixture/checkout/skillshare/config.yaml")" \
    'checked skillshare file'

  run_consumer "$fixture" render
  run_consumer "$fixture" render --check
}

test_an_invalid_catalog_changes_nothing() {
  local fixture before_skillshare
  fixture=$(new_fixture)
  printf 'bad name\tsocket\tx\t-\n' >>"$fixture/checkout/agents/_mcp-servers.tsv"
  before_skillshare=$(cat "$fixture/checkout/skillshare/config.yaml")

  assert_fails_with_status 1 run_consumer "$fixture" render
  assert_contains "$fixture/stderr.log" "unknown transport 'socket'"
  assert_contains "$fixture/stderr.log" "name 'bad name' may hold only"
  assert_equal "$before_skillshare" "$(cat "$fixture/checkout/skillshare/config.yaml")" \
    'rendered skillshare file'
}

test_a_missing_key_is_an_error() {
  local fixture
  fixture=$(new_fixture)

  if printf '{}' | "$REPOSITORY_ROOT/_scripts/yaml_splice.py" \
    "$fixture/checkout/skillshare/config.yaml" mcp.absent >/dev/null 2>"$fixture/yaml-splice.log"; then
    scenario_fail 'splicing an absent YAML key succeeded'
  fi
  assert_contains "$fixture/yaml-splice.log" 'no key mcp.absent'
}

scenario_run 'the tracked file matches the catalog' \
  test_the_tracked_file_matches_the_catalog
scenario_run 'rendering replaces the servers and preserves mcp.targets' \
  test_rendering_replaces_the_servers_and_preserves_mcp_targets
scenario_run 'a stale file fails the check and is left alone' \
  test_a_stale_file_fails_the_check_and_is_left_alone
scenario_run 'an invalid catalog changes nothing' \
  test_an_invalid_catalog_changes_nothing
scenario_run 'a missing key is an error' \
  test_a_missing_key_is_an_error

scenario_finish
