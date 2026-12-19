# Orca

Orca is the IDE that runs coding agents across terminals and worktrees. It is
the `stablyai/orca/orca` cask from the `stablyai/orca` tap, which also puts the
`orca` CLI on `PATH`. omp, the `can1357/tap/omp` formula, is the primary coding
harness; the `omp` topic links omp's own configuration. `claude-code`
(`claude`), `codex` (`codex`) and `antigravity-cli` (`agy`) are also declared
as Homebrew casks so Orca can track provider usage limits, without agent topics,
MCP wiring or global instruction links.

## What this topic manages

`install.sh` links one file:

| Source               | Destination                         | Holds                                        |
| -------------------- | ----------------------------------- | -------------------------------------------- |
| `pstack-models.json` | `~/.config/pstack-orca/models.json` | The pstack plugin's model and agent per role |

`/setup-pstack` rewrites it through the link, so a change made there shows up
as a diff to keep or discard.

The installer then warns about any removed agent CLI still on `PATH`
(`cursor-agent`, `grok`, `opencode`, `dsh`, `herdr-app`). `claude`, `codex`
and `agy` are excluded because they are declared intentionally for usage-limit
tracking. The `antigravity-cli` cask disables `agy`'s own auto-updater so
Homebrew manages it rather than leaving a standalone binary in `~/.local/bin`.
A removed CLI that is not installed is neither updated nor offered.

## What stays Orca's

Orca keeps its settings, MCP servers, accounts and workspaces in its profile
database under `~/Library/Application Support/Orca`, and its bots, agent hook
scripts and encrypted keys under `~/.orca`. None of it is linked: the database
is live state that Orca rewrites, and `~/.orca/bots` belongs to the bots that
live there. Orca also writes its own omp extensions into
`~/.omp/agent/extensions`, which the `omp` topic leaves alone.

The settings this machine expects are set in Orca itself:

| Setting           | Value                                                       | Why                                                                                      |
| ----------------- | ----------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| Default agent     | OMP                                                         | omp is the primary coding harness                                                        |
| Disabled agents   | every agent except OMP, Claude, Codex, Antigravity and Muse | Orca's usage gate polls Claude, Codex and Antigravity only when they stay enabled        |
| Agent CLI updates | Auto-update                                                 | `omp update` upgrades omp through Homebrew; `antigravity-cli` disables `agy` auto-update |
| MCP servers       | `codegraph`, `context7`, `github`                           | Orca hands them to every omp session it starts                                           |

Orca adds its MCP servers to an omp session itself, so omp started by Orca
does not read `~/.omp/agent/mcp.json`; omp started anywhere else does. The
catalog in `agents/_mcp-servers.tsv` renders both `omp/mcp.json` and
`skillshare/config.yaml` (`mcp.servers`, with `targets: []` so dotfiles stays
the sole writer of `omp/mcp.json`), declaring `codegraph` and `context7`. The
GitHub MCP lives only in Orca settings because it needs sign-in
([ADR-0008](../docs/adr/0008-declare-mcp-servers-once.md)).

Agent CLI updates and the default agent can be changed only from Orca's
Settings window. The disabled-agents list is also reachable through Orca's
local runtime, but no installer writes it: that interface is Orca's, not a
public one.

## pstack skills through Skillshare

The `pstack-orca` skill suite is declared in `skillshare/config.yaml` under
`plugins:` (`https://github.com/posaune0423/pstack-orca.git`, target `omp`)
rather than copied into `danilomartinelli/skills`. Keeping the full plugin tree
together lets its relative links (`../../docs/harness/runtime.md`, `vendor/`,
sibling skills) resolve cleanly without escaping a standalone skill root.

On a fresh Mac, after `dot` links `skillshare/config.yaml`, sync skills and
install the plugin from an ordinary shell (outside an `omp` session where
`PI_CODING_AGENT_DIR` is set):

```bash
skillshare sync --all --plugins -g
```

To pull a newer `pstack-orca` release later, run
`skillshare plugin update pstack-orca -g`.
