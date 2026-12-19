#!/usr/bin/env bash
#
# The MCP server catalog and its one consumer: what it renders into the tracked
# omp/mcp.json and skillshare/config.yaml.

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
# shellcheck source=tests/_support/jsonc.sh
# shellcheck disable=SC1091
source "$TEST_DIR/_support/jsonc.sh"
scenario_init dotfiles-mcp-servers-tests

TAB=$'\t'

# A checkout holding the consumer, a two-row catalog, and both tracked files
# carrying stale servers, sibling settings, and comments.
new_fixture() {
  local fixture file
  fixture=$(installer_fixture)
  for file in _scripts/mcp-servers _scripts/jsonc_splice.py \
    _scripts/yaml_splice.py _scripts/catalog.sh \
    _scripts/installer-output.sh agents/_mcp-servers-rules.sh; do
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
  scenario_write_file "$fixture/checkout/omp/mcp.json" <<'EOF'
{
  // A comment the render must keep.
  "$schema": "https://example.invalid/schema.json",
  "mcpServers": {
    "stale": { "type": "http", "url": "https://stale.invalid" }
  },
  "disabledServers": ["kept"]
}
EOF
  scenario_write_file "$fixture/checkout/skillshare/config.yaml" <<'EOF'
# yaml-language-server: $schema=https://example.invalid/skillshare.json
mode: merge
mcp:
  targets: []
  servers:
    stale:
      url: https://stale.invalid
      targets: []
  # Comment inside servers at sibling indent must not keep stale-two behind.
    stale-two:
      url: https://stale-two.invalid
      targets: []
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

test_the_tracked_files_match_the_catalog() {
  local fixture
  fixture=$(scenario_tmpdir tracked)
  "$REPOSITORY_ROOT/_scripts/mcp-servers" render --check >"$fixture/stdout.log" 2>&1 \
    || scenario_fail "a tracked file is stale:"$'\n'"$(cat "$fixture/stdout.log")"
}

test_rendering_replaces_the_servers_and_nothing_else() {
  local fixture expected_yaml
  fixture=$(new_fixture)
  run_consumer "$fixture" render

  jsonc_to_json "$fixture/checkout/omp/mcp.json" | jq -e '
    ."$schema" == "https://example.invalid/schema.json"
    and .disabledServers == ["kept"]
    and .mcpServers == {
      "local-one": {
        "type": "stdio",
        "command": "mise",
        "args": ["exec", "--", "tool", "serve", "--mcp"],
        "env": {"TOOL_QUIET": "1", "TOOL_MODE": "a"}
      },
      "remote-one": {"type": "http", "url": "https://example.invalid/mcp"}
    }' >/dev/null || scenario_fail 'omp did not receive exactly the catalog rows'
  assert_contains "$fixture/checkout/omp/mcp.json" '// A comment the render must keep.'

  expected_yaml=$(
    cat <<'EOF'
# yaml-language-server: $schema=https://example.invalid/skillshare.json
mode: merge
mcp:
  targets: []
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
      targets: []
    remote-one:
      url: https://example.invalid/mcp
      targets: []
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
  local fixture before_omp before_skillshare
  fixture=$(new_fixture)
  before_omp=$(cat "$fixture/checkout/omp/mcp.json")
  before_skillshare=$(cat "$fixture/checkout/skillshare/config.yaml")

  assert_fails_with_status 1 run_consumer "$fixture" render --check
  assert_contains "$fixture/stderr.log" 'omp/mcp.json is stale'
  assert_contains "$fixture/stderr.log" 'skillshare/config.yaml is stale'
  assert_equal "$before_omp" "$(cat "$fixture/checkout/omp/mcp.json")" 'checked omp file'
  assert_equal "$before_skillshare" "$(cat "$fixture/checkout/skillshare/config.yaml")" \
    'checked skillshare file'

  run_consumer "$fixture" render
  run_consumer "$fixture" render --check
}

test_an_invalid_catalog_changes_nothing() {
  local fixture before_omp before_skillshare
  fixture=$(new_fixture)
  printf 'bad name\tsocket\tx\t-\n' >>"$fixture/checkout/agents/_mcp-servers.tsv"
  before_omp=$(cat "$fixture/checkout/omp/mcp.json")
  before_skillshare=$(cat "$fixture/checkout/skillshare/config.yaml")

  assert_fails_with_status 1 run_consumer "$fixture" render
  assert_contains "$fixture/stderr.log" "unknown transport 'socket'"
  assert_contains "$fixture/stderr.log" "name 'bad name' may hold only"
  assert_equal "$before_omp" "$(cat "$fixture/checkout/omp/mcp.json")" 'rendered omp file'
  assert_equal "$before_skillshare" "$(cat "$fixture/checkout/skillshare/config.yaml")" \
    'rendered skillshare file'
}

test_a_missing_member_is_an_error() {
  local fixture
  fixture=$(new_fixture)

  if printf '{}' | "$REPOSITORY_ROOT/_scripts/jsonc_splice.py" \
    "$fixture/checkout/omp/mcp.json" absent.member >/dev/null 2>"$fixture/splice.log"; then
    scenario_fail 'splicing an absent JSONC member succeeded'
  fi
  assert_contains "$fixture/splice.log" 'no member absent.member'

  if printf '{}' | "$REPOSITORY_ROOT/_scripts/yaml_splice.py" \
    "$fixture/checkout/skillshare/config.yaml" mcp.absent >/dev/null 2>"$fixture/yaml-splice.log"; then
    scenario_fail 'splicing an absent YAML key succeeded'
  fi
  assert_contains "$fixture/yaml-splice.log" 'no key mcp.absent'
}

scenario_run 'the tracked files match the catalog' \
  test_the_tracked_files_match_the_catalog
scenario_run 'rendering replaces the servers and nothing else' \
  test_rendering_replaces_the_servers_and_nothing_else
scenario_run 'a stale file fails the check and is left alone' \
  test_a_stale_file_fails_the_check_and_is_left_alone
scenario_run 'an invalid catalog changes nothing' \
  test_an_invalid_catalog_changes_nothing
scenario_run 'a missing member is an error' \
  test_a_missing_member_is_an_error

scenario_finish
