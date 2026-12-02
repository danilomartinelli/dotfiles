# OpenCode

OpenCode v2 is the `opencode-v2` formula from the `anomalyco/tap` tap, both
declared in the `Brewfile`, beside the `opencode-desktop` cask for the desktop
app. This topic owns two files in `~/.config/opencode`; OpenCode owns
everything else there. The global agent instructions it reads as `AGENTS.md`
come from the `agents` topic, shared with every other coding agent.

| Path in `~/.config/opencode` | Purpose                                      |
| ---------------------------- | -------------------------------------------- |
| `opencode.jsonc`             | Models, MCP servers and plugins              |
| `cli.json`                   | Theme, interaction and notification defaults |

## Install or refresh

```bash
opencode/install.sh
```

Bootstrap and `dot` also invoke this installer. It only links the two files
and removes the `tui.jsonc` link OpenCode v1 read, so re-running it is
harmless. Start a new OpenCode process to load a change.

The terminal interface uses Catppuccin Macchiato, `ctrl+x` as leader, `ctrl+p`
for commands, accelerated scrolling, a blinking block cursor and silent
notifications.

### `cli.json` becomes OpenCode's own copy

OpenCode v2 saves a setting changed inside it, and views it remembers such as
the full-screen diff, by writing a new `cli.json` over the old one. That
replaces the link with a regular file, after which a change to
`opencode/cli.json` no longer reaches OpenCode. v2 also writes one of its own
when it starts before the installer has linked one, carrying over the
interface state v1 kept in `~/.local/state/opencode/kv.json`. The installer
keeps such a copy rather than backing it up, so `dot` never fails over it, and

```bash
_scripts/link-config --status opencode/cli.json ~/.config/opencode/cli.json
```

reports it as a conflict. To return to the tracked file, carry any setting
worth keeping into `opencode/cli.json`, delete the copy, and run
`opencode/install.sh`.

## Models

`opencode.jsonc` states `model` and, under `agents`, the `plan` and `build`
agents with their variant, so a session does not start on whichever model the
last one picked. The `title` and `summary` agents name the small model, which
the deprecated `small_model` key used to select.

Each agent names its model and variant together, as `provider/model#variant`.
Variants are model-specific. Validate a model ID against the live catalog
before changing it:

```bash
opencode models | grep '^<provider>/'
```

The variant is the only reasoning knob an agent accepts. `reasoningEffort` and
`textVerbosity` are provider option names that OpenCode discards without a
word.

### A deprecated form kept on purpose

The published schema marks `agent`, `small_model`, `plugin` and server entries
directly under `mcp` as deprecated. The file uses the replacements of the
first three. Argent's entry stays directly under `mcp`, because
`_scripts/mcp-servers` renders `mcp.servers` whole from a catalog that has no
timeout or enabled column. `opencode debug config --standalone` on 2.4.3 shows
v2 reading it as a disabled server under `mcp.servers` whose numeric `timeout`
becomes its startup, catalog and execution timeouts.

### Moving from OpenCode v1

OpenCode v1 came from `npm:opencode-ai` in `mise/config.toml`; v2 comes from
Homebrew. The move changed these:

- `tui.jsonc` became `cli.json`, whose keys differ: the theme is
  `theme.name`, the leader timeout is `leader.timeout`, and the command palette
  binding is `command.palette.show`. With `scroll.acceleration` on, v2 ignores
  a scroll speed, so none is set. The diff wrapping, sidebar, scrollbar,
  thinking and animation choices v1 kept as interface state are declared there
  too, because v2 keeps them in that file.
- The `plugin` list became `plugins`, and the Anthropic plugin moved to its
  `2.x` line.
- `@franlol/opencode-md-table-formatter` was dropped. It has no v2 release, and
  v2 refuses to load its v1 one.
- Mise's post-install no longer repairs the OpenCode native executable, which
  only the npm package needed.

## Anthropic provider

OpenCode ships no Anthropic subscription login, so `opencode.jsonc` pins
`@ex-machina/opencode-anthropic-auth`. A listing is no test of it: with the
plugin refused, v2 2.4.3 still lists the `anthropic/*` models in
`opencode models`.

Its two release lines share one npm name and are not cross-compatible: `2.x` on
the `next` tag is the OpenCode v2 plugin, and `1.x` on `latest` is the v1 one.
The pin follows the OpenCode major in the `Brewfile`. v2 refuses the v1 line
and says so in `~/.local/share/opencode/log/opencode.log`; check there after
moving the pin. The line reads `failed to load plugin`, and its cause:

```text
Plugin must export a default definition with an id and an effect or setup function.
```

## Coding-plan providers

Two subscription providers need no plugin: OpenCode ships both and
authenticates each from the environment. Their keys are provider keys: they
belong in the Bitwarden note `dotfiles/provider-keys/opencode`, and
`opencode/provider-keys.zsh` starts OpenCode through `with-provider-keys` so
they reach it and nothing else (see "Secrets" in the root README). `kimi-code-plan-global/*` reads `KIMI_API_KEY` and reaches
`api.kimi.ai/coding/v1`; `zai-coding-plan/*` reads `ZHIPU_API_KEY` and reaches
`api.z.ai/api/coding/paas/v4`. Both are subscription endpoints rather than
metered ones, which is why `opencode models --verbose` reports zero cost for
every model in them.

One key name serves four providers, and that is the trap worth knowing before
choosing a `zai*` model. `ZHIPU_API_KEY` also feeds `zhipuai-coding-plan`, whose
catalog is nearly identical but whose endpoint is `open.bigmodel.cn`, and the
metered `zai` and `zhipuai` pair. `opencode auth list` shows all four as
configured because it only observes that the variable is set; a key issued by
one platform is rejected by the other's endpoint at request time.

## Code navigation: LSP and CodeGraph

`lsp: true` enables OpenCode's built-in language servers, which start on demand
for the languages a project contains. Server availability still depends on the
language and its project dependencies. See the
[LSP guide](https://opencode.ai/docs/lsp/).

CodeGraph is declared through Mise. `mcp.servers` is rendered from
`agents/_mcp-servers.tsv` by `_scripts/mcp-servers render` and is not edited
here. Its CodeGraph row runs `codegraph serve --mcp`, matching
`codegraph install --print-config opencode`, with telemetry disabled; the
declaration replaces running the interactive installer against managed
configuration. An index belongs to one checkout and
nothing builds it automatically: the shared agent instructions tell an agent to
run `codegraph init` when `.codegraph/` is missing. `.codegraph/` is ignored
globally by `git/gitignore.symlink`.

## Skills

No skill discovery flag is set, so OpenCode reads `.agents/skills` and
`.claude/skills` from the home directory and from every directory between the
current one and the Git worktree root, alongside project `.opencode/skills`.
Global configuration carries only the MCP servers and plugins above; anything
else a project needs belongs in that project's own `opencode.json`.

## Argent device control

`argent` is declared in `mise/config.toml` and its MCP server in
`opencode.jsonc`, with `DO_NOT_TRACK=1` because its telemetry is on by default.
`argent_debugger-evaluate` evaluates arbitrary JavaScript inside the running
app, so a project that wants a narrower boundary states it in its own
configuration:

```json
{
  "permission": {
    "argent_*": "allow",
    "argent_debugger-evaluate": "ask"
  }
}
```

Never run `argent init`. It writes its own editor registration and would leave
an untracked configuration beside the managed one. The declaration above
replaces it.

Verify the toolchain without OpenCode before blaming the integration, because
every one of these answers comes from the CLI the MCP server wraps:

```bash
argent tools                 # the 76 tools, by name
argent tools describe <name> # arguments of one tool
argent run list-devices      # what the host can actually reach
argent run <tool> --help     # invoke one tool directly, no agent involved
argent server status         # the shared tool-server this MCP talks to
argent telemetry status      # must report disabled through the environment
```

`argent run` is the honest test: a failure there is the device or the SDK, and
a failure only through the MCP is the integration.

### Why the Argent server declares a timeout

`boot-device` on Android is documented as a 2-10 minute operation and Argent
bounds it itself, clamping `bootTimeoutMs` to fifteen minutes. OpenCode's
request timeout defaults to sixty seconds, and a call it abandons does not
abandon the tool-server: the boot runs on, the emulator registers, later calls
briefly reach it, and then the abandoned attempt's own failure path tears the
device down underneath them. What the agent sees is a device that appeared and
then answered `device '<serial>' not found`. The declared `timeout` exists so
the caller outlives the operation it started; a shorter budget belongs in
`bootTimeoutMs`, where Argent can report which stage failed.

### An Android emulator that boots and disappears

Argent hot-boots from the AVD's `default_boot` snapshot when one exists and
falls back to a cold boot when the restore is unusable. It identifies the
emulator it launched by a serial that was not present before, so when the
abandoned hot-boot instance is still draining out of `adb devices`, the cold
boot reusing the same port is never recognized as new. The boot then fails with
`did not register within 60s` and terminates a device that is in fact up; the
message names `-wipe-data`, which is not the smallest repair. Deleting the
snapshot directory is. `~/.android/avd/<avd>.ini` holds the `path=` line that
locates the AVD, and the directory to remove is `<path>/snapshots/default_boot`.
Confirm through `argent run list-devices` that nothing holds the AVD first.
Userdata and the AVD survive; only the hot-boot path is given up, and every
subsequent boot is a cold boot that registers normally.

Deleting it once is not the end of it, because the failure feeds itself. Argent
tears a failed boot down with `emu kill`, and a cold boot carries no
`-no-snapshot-save`, so the emulator obeys that shutdown by writing a
`default_boot` from whatever half-started guest it had. The next boot restores
that, cannot use it, and is torn down in turn. The snapshot on disk carries no
reliable sign of which kind it is — a half-started guest and a plain lock screen
both save a small `screenshot.png` — so the failing boot is the signal, and
deleting the snapshot is the response to it rather than to anything visible
beforehand.

An emulator that boots through Argent arrives asleep: `dumpsys power` reports
`mWakefulness=Asleep`, and the first-frame probe passes on the all-black screen
that produces. Screenshots are black and the UI tree is a bare `ROOT Screen`
until the device is woken, which reads as a broken emulator and is not one.
Wake it before describing or tapping anything.

### Updating an app without clearing its data

`reinstall-app` is the only install Argent exposes, and it says what it does:
the previous installation is removed first "so app data and runtime permissions
are cleared". There is no flag that keeps them. A retest that depends on state
the app already holds therefore cannot go through the MCP at all, and the
`adb install -r` that does keep it is an ordinary shell command, which only a
task that scopes device work to Argent rules out.

`ANDROID_HOME` and the SDK tool directories come from `android-studio/_sdk.sh`,
which `android-studio/path.zsh` asks, so `adb` is on PATH in every shell an
agent starts from. Two failures are worth recognizing
rather than rediscovering: `INSTALL_FAILED_UPDATE_INCOMPATIBLE` means the new
APK carries a different signature and only an uninstall will take it, which is
the data loss the update was avoiding; `INSTALL_FAILED_VERSION_DOWNGRADE` means
the new `versionCode` is lower and `-d` allows it. `dumpsys package <id>` proves
the outcome, because an update leaves `firstInstallTime` alone and moves
`lastUpdateTime`.

### A locked device makes `describe` slow, not broken

`describe` prefers Argent's own `android-devtools` helper and falls back to
`uiautomator`. The helper is an app, and an Android device that has a PIN and
has not been unlocked since boot refuses to start one that is not Direct Boot
aware. `logcat` carries a `SecurityException` from `startInstrumentation`
saying `com.argent.androiddevtools` is not encryption aware. Argent does not
read that as fatal, so every call waits out the helper's readiness budget
before falling back, and the fallback sometimes loses the race and reports
`Failed to parse uiautomator dump output`. Measured on one AVD locked and
another unlocked: thirty-one seconds through `uiautomator` against one and two
tenths through `android-devtools`. Unlocking past the keyguard is the fix, and
until then the thirty seconds belong to the keyguard rather than to the tool or
the app.
