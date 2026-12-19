---
status: accepted
---

# Declare MCP servers once and deliver them through each agent's own door

MCP servers were declared separately in Zed, OpenCode and Claude Code, in three
formats and three states: Context7 was enabled in one and disabled in another.
`agents/_mcp-servers.tsv` is now the one declaration, and `_scripts/mcp-servers`
its one consumer.

Since omp became the one coding agent
([ADR-0010](0010-run-omp-from-orca-as-the-only-coding-agent.md)), the consumer
renders two tracked files from the same catalog: the `mcpServers` member of
`omp/mcp.json`, which the `omp` topic links into omp's agent directory, and the
`mcp.servers` mapping of `skillshare/config.yaml`, with `targets: []` so
Skillshare lists and validates the servers without becoming a second writer of
`~/.omp/agent/mcp.json`. The catalog is exhaustive in both files: a server it
does not declare is removed, and the removal is a diff. The machine-local
delivery through `claude mcp` and `codex mcp` left with those agents, as did
the Zed and OpenCode renders.

## Considered options

- **Keep the lists by hand and compare them in a test**, as the Homebrew tap
  and trust lists are. Rejected: those two lists cannot derive each other, while
  every MCP declaration here is the same fact in another format.
- **Edit the machine-local files directly.** Rejected: such files are rewritten
  by their agents and carry state this repository has no business parsing.
- **Use Orca's MCP servers for omp everywhere.** Rejected: Orca hands its
  servers only to the omp sessions it starts, and keeps them in its profile
  database, which this repository does not track.

## Consequences

- The rendered member holds no comments; the reasons live in the catalog.
- Orca and the catalog declare MCP servers separately. Orca's list covers the
  omp sessions Orca starts; the catalog covers omp started anywhere else and
  Skillshare's inventory, and declares only servers that need no sign-in. The
  GitHub MCP lives only in Orca settings because it needs sign-in.
- A local server starts through `mise exec`, because omp hosts it in a daemon
  whose `PATH` need not have Mise activated.
