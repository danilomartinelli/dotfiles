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
instructions omp reads; the MCP catalog renders `omp/mcp.json`; CodeGraph
stays, because both the shared instructions and Orca's MCP servers use it; and
`skillshare` and `skills` stay, because omp reads the skills they install.

## Considered options

- **Keep the other agents installed but unconfigured.** Rejected: Orca updates
  every agent CLI it finds through that CLI's own updater and writes its hooks
  into each one's configuration, so an installed agent keeps changing this
  Mac outside the declarations.
- **Keep Zed's agent panel as a second agent.** Rejected: it needs its own
  models, MCP servers and agent servers, the duplication this removal ends.

## Consequences

- Orca's settings, MCP servers and bots stay in Orca's profile database and
  `~/.orca`. The settings this machine expects, among them the disabled-agents
  list, are set in Orca and documented in `orca/README.md`.
- `orca/install.sh` names a removed agent CLI still on `PATH`, because Orca
  would otherwise keep updating it.
- Re-adding an agent means a new declaration and topic, and a reason this
  record does not already answer.
