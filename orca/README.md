# Orca

Orca is the IDE that runs coding agents across terminals and worktrees. It is
the `stablyai/orca/orca` cask from the `stablyai/orca` tap, which also puts the
`orca` CLI on `PATH`. omp, the `can1357/tap/omp` formula, is the one agent CLI
it starts; the `omp` topic links omp's own configuration.

## What this topic manages

`install.sh` links one file:

| Source               | Destination                         | Holds                                        |
| -------------------- | ----------------------------------- | -------------------------------------------- |
| `pstack-models.json` | `~/.config/pstack-orca/models.json` | The pstack plugin's model and agent per role |

`/setup-pstack` rewrites it through the link, so a change made there shows up
as a diff to keep or discard.

The installer then warns about any removed agent CLI still on `PATH`
(`claude`, `codex`, `cursor-agent`, `agy`, `grok`, `opencode`, `dsh`,
`herdr-app`). Orca updates every agent CLI it finds through that CLI's own
updater, which for several of them installs a copy outside Homebrew and Mise:
`cursor-agent update` writes `~/.local/share/cursor-agent` and links `agent`,
`cursor-agent` and `cursor` into `~/.local/bin`, and `agy update` replaces the
binary inside its Caskroom. A CLI that is not installed is neither updated nor
offered.

## What stays Orca's

Orca keeps its settings, MCP servers, accounts and workspaces in its profile
database under `~/Library/Application Support/Orca`, and its bots, agent hook
scripts and encrypted keys under `~/.orca`. None of it is linked: the database
is live state that Orca rewrites, and `~/.orca/bots` belongs to the bots that
live there. Orca also writes its own omp extensions into
`~/.omp/agent/extensions`, which the `omp` topic leaves alone.

The settings this machine expects are set in Orca itself:

| Setting           | Value                             | Why                                                                     |
| ----------------- | --------------------------------- | ----------------------------------------------------------------------- |
| Default agent     | OMP                               | omp is the one agent CLI                                                |
| Disabled agents   | every agent except OMP and Muse   | Orca stops offering them and removes its hooks from their configuration |
| Agent CLI updates | Auto-update                       | Only omp remains, and `omp update` upgrades it through Homebrew         |
| MCP servers       | `codegraph`, `context7`, `github` | Orca hands them to every omp session it starts                          |

Orca adds its MCP servers to an omp session itself, so omp started by Orca
does not read `~/.omp/agent/mcp.json`; omp started anywhere else does. The
catalog in `agents/_mcp-servers.tsv` renders that file and declares
`codegraph` and `context7`, the two Orca hands out that need no sign-in.

Agent CLI updates and the default agent can be changed only from Orca's
Settings window. The disabled-agents list is also reachable through Orca's
local runtime, but no installer writes it: that interface is Orca's, not a
public one.
