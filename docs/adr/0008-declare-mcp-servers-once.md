---
status: accepted
---

# Declare MCP servers once and deliver them through each agent's own door

MCP servers were declared separately in Zed, OpenCode and Claude Code, in three
formats and three states: Context7 was enabled in one and disabled in another.
`agents/_mcp-servers.tsv` is now the one declaration, and `_scripts/mcp-servers`
its one consumer.

Since omp became the one coding agent
([ADR-0010](0010-run-omp-from-orca-as-the-only-coding-agent.md)) and Skillshare
became the cross-agent distributor, the consumer renders one tracked mapping
from the catalog: `mcp.servers` in `skillshare/config.yaml`, omitting per-server
`targets` so every server inherits Skillshare's default `mcp.targets`
(`claude`, `codex`, `omp`). The catalog is exhaustive in `mcp.servers`: a server
it does not declare is removed, and the removal is a diff.

Skillshare is the single writer of each target agent's native MCP file
(`~/.omp/agent/mcp.json`, `~/.claude.json`, `~/.codex/config.toml`) and requires
those files to be regular files rather than symlinks. `omp/mcp.json` is retired:
`omp/install.sh` removes any legacy symlink owned by this checkout and leaves
Skillshare's regular file untouched, and `skillshare/install.sh` runs
`skillshare sync mcp -g --no-tui` after linking `skillshare/config.yaml` so a
fresh machine reaches a working MCP setup during bootstrap and update.

## Considered options

- **Keep the lists by hand and compare them in a test**, as the Homebrew tap
  and trust lists are. Rejected: those two lists cannot derive each other, while
  every MCP declaration here is the same fact in another format.
- **Symlink `omp/mcp.json` and pin Skillshare's servers to `targets: []`.**
  Rejected: Skillshare refuses to sync through a symlinked
  `~/.omp/agent/mcp.json` and a hardcoded `targets: []` overrides the default
  `mcp.targets` selected in the Skillshare UI.
- **Edit the machine-local files directly from dotfiles scripts.** Rejected:
  such files are rewritten by their agents and carry state this repository has
  no business parsing; Skillshare already owns native per-agent merging,
  conflict detection and backups.
- **Use Orca's MCP servers for omp everywhere.** Rejected: Orca hands its
  servers only to the omp sessions it starts, and keeps them in its profile
  database, which this repository does not track.

## Consequences

- `agents/_mcp-servers.tsv` remains the single catalog, `skillshare/config.yaml`
  holds the rendered `mcp.servers` (no comments inside the rendered block) and
  the UI-editable `mcp.targets`, and Skillshare is the sole writer of agent MCP
  files.
- Orca and the catalog declare MCP servers separately. Orca's list covers the
  omp sessions Orca starts; Skillshare distributes the catalog's servers to
  `claude`, `codex` and `omp` (covering omp started anywhere outside Orca), and
  declares only servers that need no sign-in. The GitHub MCP lives only in Orca
  settings because it needs sign-in.
- A local server starts through `mise exec`, because omp hosts it in a daemon
  whose `PATH` need not have Mise activated.
