---
status: accepted
---

# Run omp from Orca as the only coding agent

The repository declared seven agent CLIs, five agent desktop apps, a local
model runner and the ACP adapters between them, each with its own topic,
updater workaround and instruction link. omp, run from Orca, does the work all
of them were there for. omp is now the one coding agent and Orca the one place
it runs; every other agent CLI, agent desktop app and local model runner was
removed from the declarations, with its topic, and Zed keeps its own AI
features off. Muse, which the repository never declared, is left alone.

The pieces omp and Orca rely on stay and are pointed at them: the shared
instructions are linked as `~/.omp/agent/AGENTS.md`, the only user-level
instructions omp reads; the MCP catalog renders `mcp.servers` in
`skillshare/config.yaml`, and Skillshare distributes MCP servers to `omp`,
`claude` and `codex` as regular files (`~/.omp/agent/mcp.json`, `~/.claude.json`,
`~/.codex/config.toml`), while the GitHub MCP stays in Orca settings; CodeGraph
stays, because both the shared instructions and Orca's MCP servers use it; and
`skillshare` (with its `skillshare/` topic and `runkids/tap/skillshare-app`
desktop GUI) and `skills` stay, syncing personal skills into
`~/.omp/agent/skills` while Orca owns its bundled skills and `pstack-orca`
skills in `~/.agents/skills`.

## Amendment: provider CLIs kept for Orca usage-limit tracking

Orca's usage-limit bar (`providerUsageGate`) polls Claude, Codex and
Antigravity quotas through their CLIs and accounts, and only when those three
agents remain enabled in Orca. To keep provider usage limits visible in Orca
without bringing back competing harnesses, `Brewfile` declares the native
Homebrew casks `claude-code` (`claude`), `codex` (`codex`) and
`antigravity-cli` (`agy`).

The single-harness boundary still holds:

- omp remains the default and only configured coding harness in Orca.
- No `claude/`, `codex/` or Antigravity topics, dotfiles-owned MCP links,
  Impeccable hooks, ACP adapters, desktop apps or global instruction links
  (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/AGENTS.md`) are
  re-added (Skillshare still distributes the shared MCP catalog to `claude`,
  `codex` and `omp` via `mcp.targets`).
- `antigravity-cli` is installed from Homebrew rather than the standalone
  installer so `agy`'s self-updater stays disabled and `~/.zshrc`/`~/.zprofile`
  need no `~/.local/bin` PATH edit.
- Every other removed agent CLI (`cursor-agent`, `grok`, `opencode`, `dsh`,
  `herdr-app`) remains undeclared and warned about by `orca/install.sh`.

## Considered options

- **Keep all other agents installed and configured.** Rejected: maintaining
  separate topics, hooks, instruction links and MCP wiring across seven agent
  CLIs duplicates configuration and drifts outside the declarations.
- **Keep Zed's agent panel as a second agent.** Rejected: it needs its own
  models, MCP servers and agent servers, the duplication this removal ends.

## Consequences

- Orca's settings, MCP servers and bots stay in Orca's profile database and
  `~/.orca`. The settings this machine expects — `omp` as default agent,
  `claude`, `codex` and `antigravity` enabled for usage-limit tracking, and all
  other removed agents disabled — are set in Orca and documented in
  `orca/README.md`.
- `orca/install.sh` warns about removed agent CLIs (`cursor-agent`, `grok`,
  `opencode`, `dsh`, `herdr-app`) still on `PATH`, while treating `claude`,
  `codex` and `agy` as intentional usage-tracking CLIs.
- Re-adding any other agent or wiring a second harness means a new declaration
  and topic, and a reason this record does not already answer.
