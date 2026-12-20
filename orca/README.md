# Orca

Orca is the IDE that runs coding agents across terminals and worktrees. It is
the `stablyai/orca/orca` cask from the `stablyai/orca` tap, which also puts the
`orca` CLI on `PATH`. omp, the `can1357/tap/omp` formula, is the primary coding
harness; the `omp` topic links omp's own configuration. `claude-code`
(`claude`), `codex` (`codex`) and `antigravity-cli` (`agy`) are also declared
as Homebrew casks so Orca can track provider usage limits, without agent topics,
dotfiles-owned MCP links or global instruction links (Skillshare still
distributes the shared MCP catalog to `claude`, `codex` and `omp`).

## What this topic manages

`install.sh` links one file:

| Source               | Destination                         | Holds                                        |
| -------------------- | ----------------------------------- | -------------------------------------------- |
| `pstack-models.json` | `~/.config/pstack-orca/models.json` | The pstack plugin's model and agent per role |

`/setup-pstack` rewrites it through the link, so a change made there shows up
as a diff to keep or discard.

`install.sh` also runs `orca skills install --all` (with profile override
variables cleared) whenever the `orca` CLI is installed. That command reads
Orca's local bundled skill registry offline, idempotently installing or updating
Orca's bundled skills in `~/.agents/skills` and linking them into detected
agent skill directories (`~/.claude/skills` and `~/.gemini/config/skills`).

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
catalog in `agents/_mcp-servers.tsv` renders `mcp.servers` in
`skillshare/config.yaml` (without per-server `targets`, inheriting
`mcp.targets`: `claude`, `codex`, `omp`), declaring `codegraph`, `context7` and
`stitch`.
Skillshare owns `~/.omp/agent/mcp.json` as a regular file (synced by
`skillshare/install.sh` via `skillshare sync mcp -g --no-tui`). The GitHub MCP
lives only in Orca settings because it needs sign-in
([ADR-0008](../docs/adr/0008-declare-mcp-servers-once.md)).

Agent CLI updates and the default agent can be changed only from Orca's
Settings window. The disabled-agents list is also reachable through Orca's
local runtime, but no installer writes it: that interface is Orca's, not a
public one.

## Orca and pstack skills ownership

Orca owns both its bundled skills (installed and updated idempotently by
`orca/install.sh` via `orca skills install --all` into `~/.agents/skills`, with
symlinks in `~/.claude/skills` and `~/.gemini/config/skills`) and its
`pstack-orca` plugin skills (each carrying `.pstack-orca.json` in
`~/.agents/skills`, with symlinks in `~/.gemini/config/skills` and Claude Code
subagents in `~/.claude/agents`: `comment-sicko.md`, `poteto-agent.md`),
keeping them current across Reinstall and upgrades.

Skillshare owns only Danilo's personal skills in `~/.config/skillshare/skills`
(`danilomartinelli/skills`) and must never collect Orca's bundled skills or
`pstack-orca` skills into that source repository. Because Skillshare's
local-skill and local-agent scanners treat every regular entry in a configured
target (including built-in `~/.claude/skills` and `~/.claude/agents` whenever
`claude` is under `targets:`) as collectible, `skillshare/config.yaml` does not
declare `universal`, `antigravity`, `zed`, or `claude` under `targets:` (leaving
`claude` in `mcp.targets` only) and does not declare a second `pstack-orca`
plugin for `omp`. Instead, Skillshare syncs personal skills from
`danilomartinelli/skills` directly into `~/.omp/agent/skills` (plus
`~/.gemini/antigravity-cli/skills`). That gives each directory one writer and
lets `omp` load personal skills from `~/.omp/agent/skills` alongside a single
copy of every Orca bundled skill and `pstack-orca` skill from
`~/.agents/skills`.

On a fresh Mac, after `dot` links `skillshare/config.yaml` and syncs MCP
servers, sync skills, agents, extras, MCP and hooks with:

```bash
skillshare sync --all -g
```

When upgrading a machine that previously had Skillshare's `pstack-orca` omp
plugin or `universal`/`antigravity` skill targets active, run these once before
pulling the updated config so no stale plugin registration or old Skillshare
symlinks remain in `~/.omp/plugins` or `~/.agents/skills`:

```bash
env -u PI_CODING_AGENT_DIR skillshare plugin remove pstack-orca --target omp -g --no-tui
env -u PI_CODING_AGENT_DIR skillshare plugin remove pstack-orca -g --no-tui
skillshare target universal --skills=false -g
skillshare target antigravity --skills=false -g
```
