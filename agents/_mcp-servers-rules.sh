#!/bin/sh
#
# What an MCP server row must satisfy on its text alone.
#
# Sourced after _scripts/catalog.sh by _scripts/mcp-servers, which checks the
# whole catalog before it writes anything, and by tests/catalog_rules_test.sh.
# Whether a server answers is not a rule.

# Usage: catalog_check <catalog> mcp_servers_check_row
mcp_servers_check_row() {
  case $1 in
    '') catalog_reject 'missing name' ;;
    *[!a-z0-9_-]*) catalog_reject "name '$1' may hold only a-z, 0-9, '-' and '_'" ;;
    *) catalog_reject_duplicate "$1" ;;
  esac

  case $2 in
    remote)
      case $3 in
        https://?*) ;;
        *) catalog_reject "remote target '$3' is not an https URL" ;;
      esac
      [ "$4" = - ] || catalog_reject 'a remote server takes no environment'
      ;;
    local)
      [ -n "$3" ] || catalog_reject 'missing command'
      mcp_servers_check_environment "$4"
      ;;
    *) catalog_reject "unknown transport '$2'" ;;
  esac

  return 0
}

mcp_servers_check_environment() {
  case $1 in
    '') catalog_reject 'missing environment; write - for none' ;;
    -) return 0 ;;
  esac
  for mcp_servers_pair in $1; do
    case $mcp_servers_pair in
      [A-Z_]*=*) ;;
      *) catalog_reject "environment entry '$mcp_servers_pair' is not KEY=value" ;;
    esac
  done
  unset mcp_servers_pair
}
