# Repository guide for coding agents

## Project and owner

This repository is the source of truth for Danilo Martinelli's personal macOS
environment. It declares Homebrew software, Mise-managed runtimes, macOS
defaults, Zsh startup, public shell commands, application configuration, and
idempotent topic installers.

This is operating-system configuration, not an application with a build
artifact or deployment pipeline. Applying it changes the current Mac; develop
against isolated fixtures whenever possible.

Danilo is the sole owner unless a user request says otherwise. Do not invent
reviewers, approvers, teams, or external stakeholders.

## Instructions and documentation

- `AGENTS.md` defines repository-wide agent workflow.
- `CODING_STANDARDS.md` defines normative implementation and validation rules.
- `README.md` is the human-facing installation, operation, and command guide.
- `orca/README.md` owns the Orca settings this machine expects.
- `agents/instructions.md` is a payload: omp, the one coding agent on this
  machine, reads it as its global `AGENTS.md`. It does not replace this root
  guide.

Explicit user instructions take precedence. For a file below a nested
`AGENTS.md`, also follow the closest applicable instructions.

## Agent skills

### Issue tracker

Issues and specs live in GitHub Issues for `danilomartinelli/dotfiles`, managed
with `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

Use the five canonical triage labels already present in GitHub.
See `docs/agents/triage-labels.md`.

### Domain docs

Use a single-context layout: root `GLOSSARY.md` and `docs/adr/`.
See `docs/agents/domain.md`.

## Repository map

```text
dotfiles/
├── bin/                  # Public executables added to PATH
├── functions/            # Public Zsh autoload functions
├── tests/                # Isolated behavioral and contract tests
├── .github/              # CI workflow, issue forms, PR template
├── _scripts/             # Private setup, linking, and discovery machinery
├── _macos/               # macOS defaults catalog and adapters
├── _site/                # Static public page and its fonts
├── <topic>/              # Tool-specific shell files and optional installer
├── Brewfile              # Homebrew declarations
├── mise/config.toml      # Runtime and language-package CLI declarations
├── mise/mise.lock        # Generated Mise resolution lock
└── .localrc.example      # Secret-free machine-local template
```

Visible top-level directories are topics unless `_scripts/topic-catalog`
classifies them as reserved. `bin/`, `docs/`, `functions/`, and `tests/` are not
topics; hidden and underscore-prefixed names are excluded from discovery.

## Start every task safely

1. Inspect the checkout before editing:

   ```bash
   git -c core.fsmonitor=false status --short --branch
   git -c core.fsmonitor=false diff
   ```

1. Preserve all unrelated tracked and untracked work. Never discard user work
   merely to obtain a clean tree.

1. Locate the owning source, adapter, fixture test, and documentation with
   `rg` and `rg --files`.

1. Distinguish repository source, installed machine state, and live external
   state. A source diff does not prove that configuration was applied.

1. Read only secret-free examples such as `.localrc.example`. Never inspect or
   print `.localrc`, the provider-key stores, a project's decrypted secrets, auth stores, private keys, kubeconfigs, generated Git
   identity, or account-specific state.

## Sources of truth

| Concern                                         | Source                          |
| ----------------------------------------------- | ------------------------------- |
| Homebrew taps, formulae, casks, fonts, MAS apps | `Brewfile`                      |
| README software catalog tables                  | rendered from declarations      |
| Public page runners in `_site/index.html`       | rendered from declarations      |
| Public page audience and commitments            | `PRODUCT.md`                    |
| Public page visual system                       | `DESIGN.md`                     |
| Public page publishing target                   | `wrangler.jsonc`                |
| Reading Brewfile and Mise declarations          | `_scripts/declared_software.py` |
| Runtimes and language-package CLIs              | `mise/config.toml`              |
| Mise versions and checksums                     | `mise/mise.lock` (generated)    |
| macOS preferences                               | `_macos/defaults.tsv`           |
| Dock layout                                     | `dock/_layout.tsv`              |
| Post-bootstrap checklist                        | `_scripts/_checklist.tsv`       |
| Topic discovery and load classes                | `_scripts/topic-catalog`        |
| Setup orchestration                             | `_scripts/setup`                |
| Global coding-agent instructions                | `agents/instructions.md`        |
| MCP servers for omp and Skillshare              | `agents/_mcp-servers.tsv`       |
| Trusted roots for direnv and Mise               | `_scripts/trusted-roots`        |
| Mise configuration, trust, and lock policy      | `_scripts/mise-policy`          |
| Public lifecycle and commands                   | `README.md`                     |
| Coding and validation rules                     | `CODING_STANDARDS.md`           |

Never edit `mise/mise.lock` manually. Regenerate selected entries with
`_scripts/mise-policy "$PWD" lock <tool>...` from the repository root and review
the generated diff narrowly. Normal
reconciliation installs with `--locked` without rewriting it. Only explicitly
selected interactive upgrades stage and regenerate the selected tools' lock
entries before publishing their config, lock, and rendered catalog together.

## Core implementation contracts

### Topics and installers

A topic may contain `install.sh`, direct `*.symlink` entries, `path.zsh`,
`aliases.zsh`, `env.zsh`, `completion.zsh`, and other visible `.zsh` files.

- Installers are executable, non-interactive, idempotent, and safe during both
  bootstrap and update.
- Source `_scripts/installer-preamble.sh` immediately after shell error-mode
  setup and use its guards, messages, and linking wrapper.
- Read every tab-separated catalog *file* through `catalog_each_row` from
  `_scripts/catalog.sh`, which the preamble sources. No such consumer writes
  its own `read` loop. A catalog arriving as a command's stdout, such as
  `_scripts/topic-catalog` output, is read directly.
- Check a catalog whole with `catalog_check` before its consumer's first effect
  and before any run-once gate. Its rules live in a rules file beside the
  consumer, and `tests/catalog_rules_test.sh` runs them over every tracked
  catalog, so a new catalog adds a row there.
- Do not duplicate checkout resolution, Darwin detection, dependency hints,
  output conventions, or conflict handling in individual topics.
- Only `*.symlink` files and directories are linked automatically.
- Keep shell startup safe to source repeatedly and preserve catalog ordering.

### Dependencies

- Put system binaries, libraries, applications, fonts, MAS apps, and taps in
  `Brewfile`.
- Put npm, PyPI/pipx, Ruby gem, Go module, and comparable CLIs in
  `mise/config.toml`.
- Add a third-party tap to both `Brewfile` and the narrow trust flow in
  `homebrew/_bundle.sh`. `tests/documentation_test.sh` holds the two lists to
  each other, because trust is not expressible in a Brewfile and neither list
  can derive the other.
- Keep declarations literal and one per line. `_scripts/declared_software.py`
  is the only reader of `Brewfile` and `mise/config.toml` and rejects anything
  else (`docs/adr/0002-read-declarations-as-closed-literal-grammars.md`); read
  declarations through it instead of parsing either file.
- Give every declaration a trailing comment; it is the catalog description
  `_scripts/render-software-catalog` renders into the README catalog tables
  and, with `--page`, into the runners of the public page. Run both with the
  declaration change. The page links each part to its line, so any edit that
  moves lines in `Brewfile` or `mise/config.toml` needs the `--page` run too.
- Do not run broad package-manager repair commands such as `npm audit fix`.

### Public page

`_site/` is published as tracked, with no build step between the checkout and a
visitor.

- Keep it HTML and CSS only: no script, and no stylesheet, font, image or
  embed from another origin. `tests/site_test.sh` enforces both.
- Write everything outside the generated regions by hand, and never edit
  inside one; `_scripts/site_parts.py` owns what a runner holds.
- Keep Mise versions off the page, so an upgrade cannot make it stale.
- Follow `PRODUCT.md` for what the page may claim and `DESIGN.md` for how it
  looks. State no number about the repository that is not generated or
  checked.
- `wrangler deploy` publishes `_site/` to Cloudflare as static assets, at
  `dotfiles.witek.workers.dev`. Publishing changes a live site and picks a
  Cloudflare account: run it only on the owner's explicit request, after
  `_scripts/test` passes, and after checking the profile Wrangler names.
- Keep `wrangler.jsonc` free of account identifiers and Worker code, and do
  not add a second deployment path.

### Coding agents

omp, the `omp` formula from `can1357/tap`, is the primary coding harness, and
Orca, the `stablyai/orca/orca` cask, is where it runs
(`docs/adr/0010-run-omp-from-orca-as-the-only-coding-agent.md`). `claude-code`,
`codex` and `antigravity-cli` are declared as Homebrew casks solely so Orca can
track provider usage limits; do not add harness topics, instruction links or
dotfiles-owned MCP installers for them (Skillshare's `mcp.targets` still
distributes the shared MCP catalog to `claude`, `codex` and `omp`), do not
declare any other agent CLI, agent desktop app or local model runner, and keep
Zed's `disable_ai` on. The agent topics link only
credential-free files:

- `omp/config.yml`, `orca/pstack-models.json`, `skillshare/config.yaml`,
  `neovim/nvim-pack-lock.json` and `btop/btop.conf` are linked files their apps
  also write, as Zed's settings are. A diff in one may be the app's; keep or
  discard it deliberately rather than reverting it as noise.
- Orca's settings, MCP servers, accounts and bots stay in Orca's profile
  database and `~/.orca`. Never link, move or edit `~/.orca/bots`, and leave
  the omp extensions Orca writes into `~/.omp/agent/extensions` to Orca (the
  tracked `skillshare/config.yaml` marks `orca-*.ts` as external hooks for the
  same reason).
- `agents/install.sh` links `agents/instructions.md` as
  `~/.omp/agent/AGENTS.md`, the only user-level instructions omp reads. Change
  the shared instructions there, once.
- `agents/_mcp-servers.tsv` declares the MCP servers once. Edit it and run
  `_scripts/mcp-servers render`; never edit `mcp.servers` in
  `skillshare/config.yaml` by hand. Per-server `targets` is omitted so every
  server inherits Skillshare's `mcp.targets` (`claude`, `codex`, `omp`).
  Skillshare is the sole writer of `~/.omp/agent/mcp.json` (as a regular file,
  never symlinked by dotfiles) and of the other target agents' MCP files, via
  `skillshare/install.sh`'s `skillshare sync mcp -g --no-tui`. The GitHub MCP
  lives only in Orca settings because it needs sign-in
  (`docs/adr/0008-declare-mcp-servers-once.md`).
- Orca owns both its bundled skills (`orca/install.sh` runs
  `orca skills install --all` idempotently into `~/.agents/skills`, linking
  them into `~/.claude/skills` and `~/.gemini/config/skills`) and `pstack-orca`
  skills in `~/.agents/skills` (linked into `~/.gemini/config/skills`, with
  `pstack-orca` subagents in `~/.claude/agents`).
  `skillshare/config.yaml` must not target those directories (no `universal`,
  `antigravity`, `zed`, `claude` under `targets:`, or `codex` pointing at
  `~/.agents/skills`), must not declare a duplicate `pstack-orca` omp plugin,
  and Skillshare must never collect Orca's bundled skills into
  `~/.config/skillshare/skills`; `claude` stays in `mcp.targets` only.
  Skillshare syncs personal skills to `~/.omp/agent/skills` (`omp` target) so
  omp loads personal skills from `~/.omp/agent/skills` and one copy of each
  Orca bundled skill and pstack skill from `~/.agents/skills`.

`_scripts/trusted-roots` is the one declaration of the trusted roots. direnv's
whitelist is rendered from it by `direnv/install.sh` and Mise receives it
through `_scripts/mise-policy`; a project outside those roots keeps its explicit
`direnv allow` or `mise trust`.

## Editing and simplification

- Follow `CODING_STANDARDS.md` and the neighboring file's dialect.
- Prefer a small, explicit change over broad speculative refactoring.
- Preserve behavior unless the request or an evidenced defect requires a
  contract change.
- Remove dead or duplicate code only after finding all references and extending
  focused coverage for the retained path.
- Keep public adapters small and place shared behavior in the private owner.
- Add or update fixtures for behavior changes and documentation contracts.
- Do not edit generated files or machine-local runtime state.

## Validation

Do not run `_scripts/bootstrap`, `dot`, `set-defaults`, Homebrew mutation,
credential creation, app-opening setup, or destructive Git utilities merely to
validate source changes.

Use the focused matrix in `CODING_STANDARDS.md`, then expand in proportion to
risk. Repository-wide changes require every safe test:

```bash
_scripts/test
```

`_scripts/test` owns discovery, ordering, and the pass/fail verdict, and names
every suite that failed. Pass a pattern — `_scripts/test link_config` — to run
one row of the focused matrix.

Run all applicable static checks from `CODING_STANDARDS.md`. At minimum, review
`git diff --check`; lint and format changed Shell, Zsh, Markdown, JSON/JSONC,
and Nix files with their declared repository tools. Never run `shfmt` on
Zsh-only syntax.

`.github/workflows/ci.yml` runs those static checks and `_scripts/test` on
macOS for every pull request and push to `main`. A local run is still required;
CI confirms it on a clean machine.

## Documentation ownership

- Keep `README.md` self-contained for installation, normal operation, public
  commands, and dependency discovery.
- Keep this file concise and actionable for automated contributors.
- Keep normative style, testing, and delivery rules in
  `CODING_STANDARDS.md`.
- Keep subsystem maintenance and troubleshooting in the owning topic README.
- Do not add generic license, contribution, changelog, support, or governance
  sections unsupported by this personal repository.

`tests/documentation_test.sh` enforces coverage of public commands, functions,
aliases, package declarations, and installer helpers. Update documentation in
the same change as the public surface.

## Security boundaries

- No shell exports a credential. A project secret lives in that project's
  SOPS-encrypted `secrets.sops.env` and is loaded by direnv; a provider key
  lives in Bitwarden and in the encrypted stores `provider-keys-sync` writes,
  and reaches a command only through `with-provider-keys`
  (`docs/adr/0009-deliver-secrets-to-the-project-or-command.md`). Gitignored
  `.localrc`, mode `600`, holds machine values, not credentials.
- Generated Git identity, SSH private keys, SOPS identities, kubeconfigs, auth
  receipts, agent runtime state, and account identifiers are machine-private.
- `ssh-key-create` and `sops-key-create` are the only key-creation paths in the
  repository. Any installer may repair safe links, directories, and
  permissions, and may report that a key is missing by naming the command that
  creates it; none runs a generator. They share the guards in
  `_scripts/key-provisioning.sh`.
- `key-backup` copies those keys, and every other SSH private key in `~/.ssh`,
  to Bitwarden and `key-restore` writes back one this Mac lacks. Neither
  creates a key, `key-restore` never overwrites one, and no installer runs
  either. They are the only other code that reads or
  writes private key material, and they never pass it as an argument or print
  it.
- Tracked Zed, omp and Orca configuration must not contain
  plaintext credentials or pretend that settings interpolate `$VARIABLE` when
  they do not.
- Resolve the exact target and confirm user authorization before destructive or
  remote-changing operations.

## Commit and publication workflow

Commit or push only when explicitly requested.

1. Review `git status`, `git diff`, and `git diff --check`.

1. Stage only confirmed task paths.

1. Use a concise imperative commit message consistent with repository history.

1. Push the requested branch explicitly, such as `git push origin main`.

1. Verify cleanliness and synchronization:

   ```bash
   git -c core.fsmonitor=false status --short --branch
   git -c core.fsmonitor=false rev-list --left-right --count origin/main...main
   ```

If Git reports `fsmonitor_ipc__send_query` errors, repeat inspection with
`-c core.fsmonitor=false`; do not reset or recreate the checkout. The usual
source of those errors is a daemon that died with the worktree it watched, and
`git/gitconfig.worktree.symlink` now keeps linked worktrees out of fsmonitor
for that reason, so treat a recurrence in a main working tree as new
information rather than the known case.

## Definition of done

A task is complete only when the requested behavior is implemented in its
owning source, focused and repository-wide validation are green as required,
documentation matches behavior, the diff contains no unrelated work or secret
material, and every explicitly requested push is verified on the target branch.
