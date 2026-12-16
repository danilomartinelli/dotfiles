<div align="center">

# dotfiles

Personal, declarative macOS setup for software development, operations, and
infrastructure work.

[![CI](https://github.com/danilomartinelli/dotfiles/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/danilomartinelli/dotfiles/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

[Page](https://dotfiles.witek.workers.dev) ·
[Install](#install-on-a-new-mac) · [Update](#keep-the-machine-current) ·
[Software](#software-catalog) · [Commands](#public-commands) ·
[Architecture](#how-the-repository-works) · [Validation](#validation)

</div>

This repository declares applications, command-line tools, language runtimes,
macOS preferences, Zsh behavior, and application configuration. A single
bootstrap configures a new Mac; the `dot` command keeps an existing machine in
sync with the declarations.

> [!WARNING]
> These are personal dotfiles, not a universal macOS installer. Review the
> repository before applying it: bootstrap installs software, changes macOS
> preferences, and links configuration into your home directory.

## What this repository manages

- Homebrew taps, formulae, casks, fonts, and Xcode from the Mac App Store.
- Language runtimes and globally installed language-package CLIs through Mise.
- Deterministic, worktree-aware linking of dotfiles and application config.
- Idempotent topic installers for Git, Zsh, editors, terminal tools, SSH, SOPS,
  coding agents, and macOS applications.
- A private-machine boundary for credentials and account-specific settings.
- Fixture-based tests for setup, linking, shell startup, package contracts, and
  application provisioning.

## Install on a new Mac

### Requirements

- macOS
- Git
- Xcode Command Line Tools
- Internet access for Homebrew, Mise, and declared packages

Install the command-line tools, clone the repository to the conventional path,
and run bootstrap:

```bash
xcode-select --install
git clone https://github.com/danilomartinelli/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
_scripts/bootstrap
```

Bootstrap performs the complete first-machine workflow:

1. Creates `.localrc` from the secret-free `.localrc.example` template and
   restricts it to mode `600`.
1. Prompts for the Git author name and email only when the private
   `git/gitconfig.local.symlink` does not exist.
1. Links `.localrc`, root-level `*.symlink` entries, and topic `*.symlink`
   entries.
1. Applies the tracked macOS defaults and attempts hostname normalization.
1. Installs Homebrew and reconciles every declaration in `Brewfile`.
1. Runs each discovered topic installer in deterministic order.

The `xcode` and `android-studio` topic installers perform local-only mobile
runtime checks during bootstrap and updates. Missing runtimes produce an
actionable `mobile-setup` warning; normal setup never downloads runtimes,
accepts licenses, opens an app, or boots a device.

Existing destinations are never replaced silently. Interactive bootstrap lets
you skip, overwrite, or back up a conflict, and stops rather than guess when it
cannot read an answer. Topic installers remain non-interactive and select an
explicit conflict policy: keep the existing file or back it up.

Backing up uses one `.backup` slot per destination. When that slot already holds
an earlier backup, the link cannot be made, so the run stops and names both
paths instead of reporting a link it never created. Move or remove the named
backup and rerun.

If a link source is missing, linking stops and reports its path before changing
that destination.

> [!IMPORTANT]
> Bootstrap and normal updates do not open graphical applications, recover
> credentials, or reset Keychain state. Application sign-in remains manual.

After installation, open a new terminal or load the new shell configuration:

```bash
source ~/.zshrc
```

To print the post-install checklist and intentionally open the listed apps, use
an interactive terminal:

```bash
_scripts/setup checklist --open-apps
```

The checklist is declared in `_scripts/_checklist.tsv`. Its app column is the
single owner of both what that command opens and what the printed list calls
opened, so edit a row there rather than `_scripts/setup`. A row may name
several `|`-separated application paths in preference order: the first one
installed is the one opened, and a row with none installed is printed as not
installed rather than as one that opens.

SSH and SOPS installers never invent credentials. Create keys only through the
explicit commands when needed:

```bash
ssh-key-create default
ssh-key-create personal
ssh-key-create work
ssh-key-create work --rsa

sops-key-create default
sops-key-create personal
sops-key-create work
```

## Keep the machine current

Run the public update command:

```bash
dot
```

`dot` attempts `git pull`, restores a missing private environment file from its
template, conservatively recreates missing dotfile links, updates Homebrew,
reconciles `Brewfile` without blanket upgrades, and reruns topic installers. It
then reports available upgrades for declared software and opens an interactive
picker. Checkout refresh, Homebrew refresh, and optional upgrade failures warn
and continue; declared dependency and installer failures stop the run. So does
a checkout left with unresolved conflicts: `git pull` reapplies local changes
from an autostash and exits 0 even when they conflict with the update. Resolve
the listed files, then drop the stash entry that still holds those changes.

Use Tab or Space to select packages, Ctrl-A to select all, and Enter to review
the selection. The final `Apply selected upgrades? [y/N]` confirmation defaults
to no. Escape cancels. Without an interactive terminal, `dot` reports candidates
and advisory vulnerability results but does not apply newly discovered releases.
If `fzf` is unavailable, selection is skipped with an actionable warning.

The picker includes declared Homebrew formulae, casks, App Store apps, and Mise
tools. Formulae held with `brew pin` are left out. Packages installed outside
the declarations are not independent upgrade targets, although selected packages
or newly installed declarations can require dependency changes. Homebrew itself
and its catalog are refreshed before selection. Apps may also update themselves
outside this flow; this repository disables only the updaters that would install
a second copy outside Homebrew or Mise (Claude Code, Grok Build, Cursor CLI).

Versions already committed to the Mise lock, including those received by
`git pull`, are applied before the picker. Selecting a new Mise release updates
the appropriate declaration, regenerates its lock, installs the selected tools,
and refreshes the README catalog. Review and commit that diff separately:
`dot` does not commit or push. Channels such as Node `lts`, Java `temurin-25`
and Erlang `29` are retained; exact pins can advance across major versions,
which the picker highlights.
The Mise installer also checks the installed formatter plugins against their
pins and refreshes only mdformat when those versions differ, or when a pruned
Python runtime has left its environment without an interpreter.

Vulnerability checks only advise in this CLI flow; they are not a CI gate.
`brew vulns` checks declared installed formulae and their dependencies, reporting
skipped coverage. OSV queries cover direct npm/PyPI packages in the Mise lock and
their available candidates, not their transitive dependency trees. Casks, App
Store apps, formatter extras, other backends, and runtimes are explicitly outside
that scan. A failed query is reported as unavailable, never as a clean audit.
The package names and versions queried are sent to the public OSV service.

Candidates are checked again before applying. Selected Mise tools apply first,
then Homebrew packages, then App Store apps. Mise prepares and validates its
source changes in a temporary directory. Failed preparation or installation
from that directory leaves tracked declarations intact and stops the run before
any other upgrade. A failed install may leave an inactive tool copy. Before
publishing, the flow checks that the configuration, lock, README, and `Brewfile`
still match their snapshots; a concurrent edit aborts publication. `Brewfile`
is checked because it supplies the catalog, but is never published or restored.

Homebrew upgrades run without its installed-dependents check, so a selection
does not pull in unselected upgrades. A selected dependency can then leave a
dependent linked to a library it no longer ships, as an `llhttp` upgrade once
left `libgit2` broken and `eza` crashing. Every run that finishes without an
error therefore ends with `brew linkage --test` over the installed formulae,
whether or not it applied anything. A keg
with missing libraries or broken dependencies is upgraded when Homebrew has
rebuilt it, otherwise reinstalled: offered with `Repair them now? [Y/n]` in a
terminal, applied and reported without one. Other linkage findings, such as an
undeclared dependency, are not breakage and are ignored.

If a source write fails, restoration attempts every file already published.
The error reports the initial failure and any files that could not be restored.
Originals are saved before publication and removed after success or complete
restoration. An incomplete restoration retains them in the reported recovery
directory: inspect those copies and the current checkout to recover, then remove
the recovery directory when finished. Publication is not atomic across files
and does not provide recovery after a crash; see the
[publication decision](docs/adr/0001-controlled-software-upgrades.md#source-publication).

After publishing, the normal Mise installer repairs links, extras, and agent
binaries. A failure there retains the published sources and stops later
upgrades. Package-manager operations are not a transaction: an earlier
successful upgrade is retained if a later one fails. Avoid running concurrent
package upgrades against the same Mac.

Unlike first bootstrap, an update does not prompt for Git identity or reapply
macOS defaults.

| Command                                   | Purpose                                                           |
| ----------------------------------------- | ----------------------------------------------------------------- |
| `dot`                                     | Update the checkout, dependencies, links, and topic configuration |
| `dot --edit`                              | Open the checkout containing `dot` in `$EDITOR`                   |
| `dot --help`                              | Print supported lifecycle options                                 |
| `_scripts/bootstrap`                      | Run the complete first-machine installation                       |
| `_scripts/setup bootstrap`                | Invoke the canonical bootstrap implementation                     |
| `_scripts/setup update`                   | Invoke the canonical daily-update implementation                  |
| `set-defaults`                            | Explicitly reapply tracked macOS preferences                      |
| `_scripts/render-software-catalog`        | Rewrite the README software catalog from the declarations         |
| `_scripts/render-software-catalog --page` | Rewrite the public page's runners from the declarations           |

## Software catalog

`Brewfile` is the source of truth for system packages and applications.
`mise/config.toml` declares language runtimes and language-distributed CLIs;
`mise/mise.lock` pins their resolved versions and checksums.

Mise installs the versions recorded in that lock. Homebrew preserves installed
packages during normal reconciliation and offers controlled upgrades, but a
new installation still uses its current catalog. The repository reproduces the
declared setup and configuration, not a frozen machine image. See the
[controlled-upgrade decision](docs/adr/0001-controlled-software-upgrades.md).

The tables below are rendered from those two files by
`_scripts/render-software-catalog`, so a name, a version, a group, or a catalog
description is written once, where the software is declared. Each entry's
trailing comment is its catalog description. Run the renderer after changing a
declaration; `tests/documentation_test.sh` fails while the catalog is out of
date.

The [public page](#public-page) shows the same declarations as numbered parts.
`_scripts/render-software-catalog --page` renders them into `_site/index.html`,
and the documentation check fails while that page is out of date as well.

Both files stay literal, one declaration per line: the catalog, the
documentation check and controlled upgrades all read them through
`_scripts/declared_software.py`, which refuses Brewfile conditionals or entry
options, and Mise declarations that span lines or list several versions. See the
[declaration-grammar decision](docs/adr/0002-read-declarations-as-closed-literal-grammars.md).

### Homebrew command-line tools

<!-- generated: homebrew-formulae -->

| Formula                              | Purpose                                                                     |
| ------------------------------------ | --------------------------------------------------------------------------- |
| `age`                                | Encryption backend used by SOPS identities                                  |
| `ansible`                            | Automation and configuration management                                     |
| `atuin`                              | SQLite-backed shell history with optional sync                              |
| `aws-vault`                          | Keychain-backed AWS credentials and SSO sessions                            |
| `awscli`                             | AWS command-line interface                                                  |
| `cameroncooke/axe/axe`               | iOS Simulator accessibility and input automation (`axe`)                    |
| `bat`                                | Syntax-highlighting `cat` replacement                                       |
| `bitwarden-cli`                      | Bitwarden command-line client                                               |
| `btop`                               | Process and resource monitor                                                |
| `cloudflared`                        | Cloudflare Tunnel client for exposing local services                        |
| `cocoapods`                          | Cocoa dependency manager for iOS/macOS projects (React Native)              |
| `coollabsio/coolify-cli/coolify-cli` | Coolify API command-line client (`coolify`)                                 |
| `coreutils`                          | GNU core utilities, including `gls` and `gdate`                             |
| `defaultbrowser`                     | Inspect or change the macOS default browser                                 |
| `direnv`                             | Directory-specific environment loading                                      |
| `dockutil`                           | Programmatic Dock configuration                                             |
| `duti`                               | Default application associations                                            |
| `eza`                                | Modern `ls` replacement                                                     |
| `fastlane`                           | iOS and Android deployment automation                                       |
| `fd`                                 | Modern `find` replacement                                                   |
| `fzf`                                | Command-line fuzzy finder                                                   |
| `gawk`                               | GNU awk                                                                     |
| `gh`                                 | GitHub CLI                                                                  |
| `git`                                | Version control                                                             |
| `git-delta`                          | Syntax-highlighting Git pager                                               |
| `git-lfs`                            | Git Large File Storage                                                      |
| `gitleaks`                           | Secret scanner                                                              |
| `go-task`                            | Project task runner                                                         |
| `glab`                               | GitLab CLI                                                                  |
| `gnu-sed`                            | GNU sed as `gsed`                                                           |
| `grc`                                | Colorized output for common commands                                        |
| `helm`                               | Kubernetes package manager                                                  |
| `helmfile`                           | Declarative Helm release management                                         |
| `imagemagick`                        | Image conversion and manipulation                                           |
| `jq`                                 | JSON processor                                                              |
| `ksops`                              | SOPS integration for Kustomize                                              |
| `kubectx`                            | Kubernetes context and namespace switchers (`kubectx`, `kubens`)            |
| `kubernetes-cli`                     | `kubectl`                                                                   |
| `kustomize`                          | Kubernetes manifest customization                                           |
| `vultr-cli`                          | Vultr and VKE command-line client                                           |
| `lazygit`                            | Git terminal UI                                                             |
| `libpq`                              | PostgreSQL client tools (`psql`, `pg_dump`), on PATH through libpq/path.zsh |
| `mas`                                | Mac App Store CLI                                                           |
| `mise`                               | Runtime and tool version manager (successor to asdf)                        |
| `mkcert`                             | Locally trusted development certificates                                    |
| `neovim`                             | Terminal editor                                                             |
| `nixfmt`                             | Nix formatter                                                               |
| `nmap`                               | Network discovery and port scanning                                         |
| `ollama`                             | Local large language model runner                                           |
| `can1357/tap/omp`                    | omp coding agent CLI with the IDE wired in (`omp`)                          |
| `anomalyco/tap/opencode-v2`          | OpenCode v2 coding agent CLI (`opencode`)                                   |
| `pandoc`                             | Document converter                                                          |
| `ripgrep`                            | Fast recursive text search                                                  |
| `skillshare`                         | Manage agent skills and power the Skillshare panel in Herdr                 |
| `sops`                               | Secrets encryption with age, KMS, or PGP                                    |
| `spaceman-diff`                      | Visual image diffs                                                          |
| `stern`                              | Multi-pod Kubernetes log tailing                                            |
| `tmux`                               | Terminal multiplexer                                                        |
| `psviderski/tap/uncloud`             | Uncloud deployment CLI (`uc`)                                               |
| `usage`                              | Usage-spec support for CLI completions                                      |
| `hashicorp/tap/vault`                | HashiCorp Vault secrets CLI                                                 |
| `watch`                              | Periodically rerun a command                                                |
| `watchexec`                          | Rerun commands on file changes                                              |
| `watchman`                           | Filesystem watcher                                                          |
| `wget`                               | File downloader                                                             |
| `yq`                                 | YAML, TOML, and XML processor                                               |
| `zoxide`                             | Smarter directory navigation                                                |
| `zsh-autosuggestions`                | Fish-like Zsh suggestions                                                   |
| `zsh-syntax-highlighting`            | Zsh command-line highlighting                                               |

<!-- generated-end -->

Third-party taps are declared in `Brewfile`. `homebrew/_bundle.sh` maintains a
narrow trust list for `anomalyco/tap`, `cameroncooke/axe`, `can1357/tap`,
`coollabsio/coolify-cli`, `hashicorp/tap`, `psviderski/tap`, `stablyai/orca`,
and `vultr/vultr-cli` before running `brew bundle`. Orca is declared as
`stablyai/orca/orca`, because the bare `orca` names an unrelated, disabled
`homebrew/cask` entry.

[Coolify CLI](https://coolify.io/docs/cli/installation) installs the `coolify`
command from its official tap. `coolify/completion.zsh` loads Zsh completion
from the installed CLI after `compinit`, when the command is available.

### Applications and fonts

<!-- generated: homebrew-casks -->

| Group                     | Homebrew casks                                                                                                                                                                     |
| ------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Development               | `android-studio`, `antigravity-cli`, `claude`, `cursor-cli`, `grok-build`, `herdr-app`, `lens`, `opencode-desktop`, `stablyai/orca/orca`, `postman`, `tableplus`, `t3-code`, `zed` |
| Terminal and AWS          | `ghostty`, `session-manager-plugin`                                                                                                                                                |
| Window and menu bar       | `bartender`, `keyclu`                                                                                                                                                              |
| Browsers and productivity | `archiver-app`, `caffeine`, `thebrowsercompany-dia`, `google-chrome`, `google-drive`, `grok-bot`, `paste`, `raycast`, `skim`                                                       |
| Design and media          | `cleanshot`, `figma`, `spotify`                                                                                                                                                    |
| Communication             | `discord`, `readdle-spark`, `slack`, `whatsapp`                                                                                                                                    |
| Network and security      | `bitwarden`, `ngrok`, `tailscale-app`, `yubico-authenticator`                                                                                                                      |
| Runtime and containers    | `orbstack`                                                                                                                                                                         |
| Fonts                     | `font-jetbrains-mono-nerd-font`                                                                                                                                                    |

<!-- generated-end -->

<!-- generated: mac-app-store -->

| Mac App Store app | App ID      | Purpose                                    |
| ----------------- | ----------- | ------------------------------------------ |
| `Xcode`           | `497799835` | Apple's integrated development environment |

<!-- generated-end -->

Topic installers configure Ghostty, Zed, Neovim, OrbStack, Bartender, KeyClu,
Raycast script commands, Tailscale, OpenCode, Claude Code, Codex, Herdr,
direnv, SOPS directories, SSH, Workspace, Mise, iOS Simulator and Android
Emulator readiness, Archiver associations, the btop, lazygit, eza and Atuin
themes, and the Dock.
The Dock layout is declared in `dock/_layout.tsv`, one row per entry, and the
file types each app claims are declared in `<topic>/_associations.tsv`. Both are
applied once so later manual changes survive: a Dock you rearranged and a
default application you set in Finder both outlive an update run. Editing a row
therefore takes effect on the next `DOTFILES_RESET=dock dot`,
`DOTFILES_RESET=archiver-associations dot`, `DOTFILES_RESET=skim-associations dot`,
or `DOTFILES_RESET=zed-associations dot`; `DOTFILES_RESET=all dot` re-arms every
run-once step. Both catalogs are still checked whenever their installer runs,
even once applied, and before anything changes: a malformed row stops `dot` at
that installer and names the file and line. CI runs the same checks over every
tracked catalog.

### Mise runtimes and global CLIs

Versions may be floating declarations such as `latest`, `lts`, or a minor
series. Reproducibility comes from the generated `mise/mise.lock`, and `dot`
installs exactly what it records with `mise install --locked`. Reconciliation
does not rewrite it. `_scripts/mise-policy` selects the calling checkout's
declarations, applies the trusted roots, and enforces locked execution for
setup, the installer, controlled upgrades, and CI.

After changing declarations manually, regenerate only the selected tools from
the checkout root, then review and commit the declaration and generated lock
together:

```bash
_scripts/mise-policy "$PWD" lock node
```

Use `lock --bump node` to advance that tool's channel deliberately. The
interactive updater uses the same operation against staged copies and verifies
that unselected entries did not change. The explicit checkout argument keeps
regeneration in a worktree from accidentally writing the active checkout's
global lock. A missing or incompatible lock stops reconciliation with guidance.

The root `.mise.toml` also makes ordinary execution inside this checkout consume
recorded versions without rewriting the lock. If a required resolution is
missing or incompatible, the command fails instead of resolving a newer release.
This local policy preserves normal project and global configuration discovery.
Outside the checkout, ordinary Mise commands can still write the global lock
through its link to the active checkout; that path is outside this protection.
A worktree of this repository at another commit activates that commit's
declarations inside it and warns about the versions not yet installed; run
`mise install` there or ignore the warnings
([details](mise/README.md#lock-boundary-and-validation)).
See [Mise maintenance](mise/README.md) for the policy interface and validation.

<!-- generated: mise-tools -->

| Tool                                        | Declared version | Role                                                      |
| ------------------------------------------- | ---------------- | --------------------------------------------------------- |
| `aqua:koalaman/shellcheck`                  | `latest`         | Shell linting                                             |
| `aqua:yarnpkg/berry`                        | `4.19.0`         | Yarn JavaScript package manager                           |
| `bun`                                       | `1.4.5`          | JavaScript runtime and toolkit                            |
| `elixir`                                    | `1.20`           | Elixir runtime                                            |
| `erlang`                                    | `29`             | BEAM runtime                                              |
| `go`                                        | `1.27.5`         | Go toolchain                                              |
| `go:mvdan.cc/sh/v3/cmd/shfmt`               | `latest`         | Shell formatting                                          |
| `java`                                      | `temurin-25`     | Java runtime                                              |
| `node`                                      | `lts`            | Node.js LTS                                               |
| `npm:@anthropic-ai/claude-code`             | `2.1.347`        | Claude Code CLI                                           |
| `npm:@agentclientprotocol/claude-agent-acp` | `0.117.1`        | Claude ACP agent                                          |
| `npm:@agentclientprotocol/codex-acp`        | `2.15.0`         | Codex ACP agent                                           |
| `npm:@colbymchenry/codegraph`               | `1.6.7`          | Repository code graph CLI                                 |
| `npm:@deepseek-ai/dsh`                      | `0.3.0-rc.2`     | DeepSeek Harness CLI                                      |
| `npm:@swmansion/argent`                     | `0.38.0`         | Device and simulator control MCP                          |
| `npm:@openai/codex`                         | `0.177.4`        | Codex CLI                                                 |
| `npm:eas-cli`                               | `28.3.1`         | Expo Application Services CLI                             |
| `npm:neonctl`                               | `9.16.1`         | Neon CLI                                                  |
| `npm:skills`                                | `1.11.0`         | Agent skills CLI                                          |
| `npm:typescript-language-server`            | `6.1.0`          | TypeScript and JavaScript language server for Claude Code |
| `npm:wrangler`                              | `4.173.1`        | Cloudflare Workers CLI                                    |
| `pipx:mdformat`                             | `latest`         | Markdown formatter with GFM/frontmatter plugins           |
| `pnpm`                                      | `12.29.0`        | JavaScript package manager                                |
| `python`                                    | `3.15.3`         | Python runtime                                            |
| `ruby`                                      | `4.0`            | Ruby runtime                                              |
| `rust`                                      | `1.100.1`        | Rust toolchain                                            |
| `terraform`                                 | `1.17.3`         | Infrastructure as code CLI                                |
| `uv`                                        | `latest`         | Python package and environment manager                    |

<!-- generated-end -->

Generated `.codegraph/` and `.wrangler/` directories are machine-local and
must not be committed.

## Public commands

`bin/` is added to `PATH` ahead of Homebrew, so a package that ships a command
of the same name, such as Graphviz's `dot`, cannot shadow one of these.
Executables named `git-*` can be called directly or through their preferred Git
subcommand form.

### General utilities

| Command              | Usage and purpose                                                                                |
| -------------------- | ------------------------------------------------------------------------------------------------ |
| `battery-status`     | Print the macOS battery indicator used by the prompt                                             |
| `dns-flush`          | Flush the macOS DNS cache with `sudo`                                                            |
| `dot`                | Run normal dotfiles maintenance                                                                  |
| `e`                  | `e [path]`: open a path or the current directory in `$EDITOR`                                    |
| `headers`            | `headers URL`: print HTTP response headers                                                       |
| `key-backup`         | `key-backup [key...]`: store the SSH and age identities in Bitwarden                             |
| `key-restore`        | `key-restore [key...]`: put back backed-up identities this Mac lacks                             |
| `keyclu-import`      | Open the tracked KeyClu shortcut collection for import                                           |
| `mobile-setup`       | `mobile-setup [--check] [ios\|android\|all]`: provision mobile simulators                        |
| `nix-install`        | Explicitly install Nix; never runs during bootstrap or `dot`                                     |
| `provider-keys-sync` | `provider-keys-sync [tool...]`: copy provider keys from Bitwarden to this Mac's encrypted stores |
| `set-defaults`       | Apply tracked macOS preferences                                                                  |
| `sops-key-create`    | `sops-key-create <role>`: create a non-overwriting age identity                                  |
| `with-provider-keys` | `with-provider-keys <tool> -- <command>`: run a command with one tool's provider keys            |
| `ssh-key-create`     | `ssh-key-create <role> [--rsa]`: create a non-overwriting SSH key                                |

### Mobile simulator provisioning

`mobile-setup` is the explicit opt-in for heavy mobile runtime provisioning:

```bash
mobile-setup --check all
mobile-setup ios
mobile-setup android
```

`--check` is local-only and read-only. It exits successfully only when the
selected target is ready. The default target is `all`; `ios` and `android`
limit work to one platform.

The iOS path reads the selected full Xcode's iPhone Simulator SDK and skips the
download when an available matching runtime exists. Otherwise it asks Xcode for
the latest compatible runtime with `xcodebuild -downloadPlatform iOS`. Rerun the
check after an Xcode update.

The Android path uses only `$HOME/Library/Android/sdk`, with `ANDROID_HOME`
pointing at that root. It reconciles API 36 `google_apis` `arm64-v8a`, including
`platform-tools`, `emulator`, `cmdline-tools;latest`,
`platforms;android-36`, `build-tools;36.0.0`, and
`system-images;android-36;google_apis;arm64-v8a`. It creates the default
`Pixel_API36` AVD only when it is absent and selects an available Pixel hardware
profile. An incompatible existing AVD is never overwritten or deleted; the
command stops with a recovery instruction.

Vendor first-launch/setup-wizard work and Apple or Android license acceptance
remain manual. `mobile-setup` never pipes answers to license prompts, signs in,
opens an app, or boots an emulator.

### Git utilities

| Executable                | Preferred invocation and purpose                                          |
| ------------------------- | ------------------------------------------------------------------------- |
| `git-all`                 | `git all`: stage every change                                             |
| `git-amend`               | `git amend`: amend while preserving the commit message                    |
| `git-copy-branch-name`    | `git copy-branch-name`: copy the current branch name                      |
| `git-credit`              | `git credit "Name" email`: replace the author of the last commit          |
| `git-delete-local-merged` | `git delete-local-merged`: remove merged local branches safely            |
| `git-edit-new`            | `git edit-new`: open untracked files in `$EDITOR`                         |
| `git-nuke`                | `git nuke branch`: force-delete a local and matching remote branch        |
| `git-promote`             | `git promote`: publish a new branch and configure tracking                |
| `git-rank-contributors`   | `git rank-contributors [-v] [-o] [-h]`: rank authors by changed lines     |
| `git-track`               | `git track`: track the matching branch on `origin`                        |
| `git-undo`                | `git undo`: soft-reset the latest commit                                  |
| `git-unpushed`            | `git unpushed`: inspect commits not present on the matching remote branch |
| `git-unpushed-stat`       | `git unpushed-stat`: summarize the unpushed diff and commit count         |
| `git-up`                  | `git up [pull options]`: pull and list received commits                   |
| `git-wtf`                 | `git wtf [options]`: summarize branch relationships                       |

`git promote` pushes the current branch only when it does not exist on
`origin`. If it already exists, the command only configures tracking; use
`git push` to publish subsequent commits.

> [!CAUTION]
> `git nuke` changes local and remote state. `git credit`, `git amend`, and
> `git undo` rewrite local history. Inspect the target before using them.

### Raycast script commands

`raycast/scripts` holds the script commands; add that folder once in Raycast →
Settings → Extensions → Script Commands. A script command takes typed
arguments and cannot offer a list, so the project commands open the best match
for a few typed characters among the `<owner>/<repository>` directories under
`$PROJECTS`: a repository named exactly as typed, then one whose name starts
with it, then one that contains it.

| Command                  | Purpose                                                    |
| ------------------------ | ---------------------------------------------------------- |
| Open Dotfiles            | Open the checkout holding the script in Zed                |
| Open Project             | Open the best-matching project in Zed                      |
| Open Project in Terminal | Open a Ghostty window in the best-matching project         |
| Update Dotfiles          | Run `dot` in a Ghostty window that stays open when it ends |

## Zsh functions and aliases

`functions/` is added to Zsh `fpath`. Files without a leading underscore are
public autoload functions; underscore-prefixed files are internal completion
implementations.

| Function  | Usage and purpose                                                  |
| --------- | ------------------------------------------------------------------ |
| `c`       | `c [project]`: enter `$PROJECTS/project`                           |
| `extract` | Extract common archive formats or mount a `.dmg` on macOS          |
| `gf`      | `gf remote-branch`: switch locally or track `origin/remote-branch` |
| `pubkey`  | Copy the default SSH public key, preferring Ed25519                |

Arguments provided after an alias are passed to the expanded command. The Files
aliases are for a person's shell; a tool shell, such as a coding agent's command
shell, keeps the standard `ls` and `cat` (see
[Zsh loading order](#zsh-loading-order)).

| Area                      | Aliases                                                                                                                              |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| Shell                     | `reload!`, `cls`, `grep`                                                                                                             |
| Files                     | `ls`, `l`, `ll`, `la`, `lt`, `cat`                                                                                                   |
| Editor                    | `v`, `vi`, `vim`, `vimrc`                                                                                                            |
| Homebrew                  | `bi`, `bu`, `bug`, `bs`, `binfo`, `brews`, `brewsc`                                                                                  |
| Mise                      | `m`, `mi`, `mu`, `ml`, `mc`                                                                                                          |
| Docker                    | `d`, `dc`, `dps`, `dpsa`, `dimg`, `dex`, `dlog`, `dlogf`, `dctx`, `dcu`, `dcd`, `dcl`                                                |
| tmux                      | `ta`, `tls`, `tn`, `tk`, `t`                                                                                                         |
| Mobile                    | `android`, `android_devices`, `ios`, `ios_devices`, `rn`, `rni`, `rna`, `pods`, `fl`                                                 |
| Tailscale                 | `ts`, `tsstatus`, `tsip`, `tsup`, `tsdown`, `tsping`                                                                                 |
| SOPS                      | `sops-encrypt`, `sops-decrypt`, `sops-decrypt-inplace`, `sops-edit`, `sops-env`, `sops-run`                                          |
| SSH                       | `sshclean`                                                                                                                           |
| Git                       | `g`, `gl`, `glog`, `gp`, `gpf`, `gd`, `gc`, `gca`, `gcm`, `gco`, `gsw`, `gcb`, `gb`, `gs`, `gac`, `ge`, `grb`, `gcp`, `gsta`, `gstp` |
| Kubectl context           | `k`, `kctx`, `kctx-list`, `kcurrent`, `konfig`, `kns`                                                                                |
| Kubectl resources         | `kgp`, `kgpa`, `kgs`, `kgsa`, `kgd`, `kgda`, `kgn`, `kgns`                                                                           |
| Kubectl operations        | `kdp`, `kds`, `kdd`, `kdn`, `kl`, `klf`, `klt`, `kaf`, `kdf`, `kex`, `kpf`, `kwp`, `kwpa`                                            |
| AWS basics/output         | `awsl`, `awswho`, `awsregion`, `awsjson`, `awstable`, `awstext`, `awscost`                                                           |
| AWS profiles/SSO          | `awsp`, `awssso`, `awslogout`, `av`                                                                                                  |
| AWS S3                    | `s3ls`, `s3cp`, `s3mv`, `s3rm`, `s3sync`, `s3mb`, `s3rb`, `s3web`                                                                    |
| AWS EC2                   | `ec2ls`, `ec2start`, `ec2stop`, `ec2reboot`, `ec2terminate`, `ec2ip`                                                                 |
| AWS Lambda/CloudFormation | `lambdals`, `lambdainvoke`, `lambdalogs`, `lambdadeploy`, `cfnls`, `cfnvalidate`, `cfnevents`, `cfnoutputs`                          |
| AWS ECS/RDS               | `ecsls`, `ecsservices`, `ecstasks`, `ecsdescribe`, `rdsls`, `rdsstart`, `rdsstop`                                                    |
| AWS IAM/SSM               | `iamusers`, `iamroles`, `iamgroups`, `iampolicies`, `ssmls`, `ssmget`, `ssmput`, `ssmsession`                                        |
| AWS CloudWatch/DynamoDB   | `cwlogs`, `cwtail`, `cwalarms`, `dynamols`, `dynamoscan`, `dynamoquery`                                                              |

## How the repository works

### Topic architecture

```text
dotfiles/
├── bin/                    # Public executables
├── functions/              # Public autoload functions
├── tests/                  # Fixture-based repository tests
├── _scripts/               # Private setup and linking machinery
├── _macos/                 # macOS defaults implementation
├── topic/
│   ├── install.sh          # Optional idempotent installer
│   ├── *.symlink           # Home-directory link source
│   ├── path.zsh            # Loaded before other topic files
│   ├── aliases.zsh         # Main Zsh configuration
│   ├── env.zsh             # Main Zsh configuration
│   └── completion.zsh      # Loaded after compinit
├── Brewfile
└── .localrc.example
```

`_scripts/topic-catalog <repository-root>` is the single classifier used by
setup, Zsh startup, and documentation coverage. It emits deterministic
`kind<TAB>absolute-path` records for topics, links, installers, path files,
main Zsh files, the prompt, completions, and alias files.

Names beginning with `_` or `.` are private and excluded from discovery.
`bin/`, `docs/`, `functions/`, and `tests/` are visible but explicitly
classified as non-topics.

### Setup lifecycle

`_scripts/setup` owns orchestration:

- `bootstrap` creates private templates and identity, links dotfiles, applies
  macOS defaults, installs Homebrew declarations, and runs topic installers.
- `update` refreshes the checkout and links, updates Homebrew, reconciles
  declarations, and reruns topic installers without reapplying macOS defaults.
- `checklist --open-apps` is the only intentional graphical app-opening path.

`_scripts/bootstrap` and `bin/dot` are stable public adapters. Homebrew
availability, maintenance, and bundle reconciliation remain separate private
phases so failures have clear ownership.

Each run reads the topic catalog once, after the Git identity and before the
first link, and every later phase takes its links and installers from that one
reading. The Homebrew topic's installer runs before the Brewfile is reconciled.
The prerequisite topics run next, in declared order, and the remaining topic
installers follow in catalog order.

### Zsh loading order

`zsh/zshenv.symlink` is linked as `~/.zshenv`, the one startup file every Zsh
shell reads unless started with `-f`, and classifies the shell by who reads its
output
([ADR-0003](docs/adr/0003-classify-shells-by-who-reads-their-output.md)):

- A shell whose standard output is a terminal is a person's shell, in any app,
  an integrated terminal included. It gets `LANG=pt_BR.UTF-8` and drops an
  inherited `LC_MESSAGES`, and startup adds the Files aliases.
- Any other shell is a tool shell: an app capturing its environment with
  `$SHELL -ilc env`, or Claude Code, Codex and OpenCode replaying startup for
  their command shells. It gets `LANG=en_US.UTF-8` and `LC_MESSAGES=C`, and
  keeps the standard `ls` and `cat`.

Other locale categories, such as `LC_TIME`, pass through unchanged, and neither
`.commonrc` nor `~/.localrc` sets the locale: both run after `~/.zshenv` in a
shell an app captures. English must arrive through `LANG` itself because a tool
may forward the captured `LANG` to clean `zsh -f` shells, which skip startup
files and do not inherit `LC_MESSAGES`, and then parse a Git diagnostic it
expects in English. `~/.zshenv` must be that link: a copy keeps the policy it
was copied from. A shell that skipped `~/.zshenv` is treated as a person's
shell.

`zsh/zshrc.symlink` follows the `~/.zshrc` link to the checkout containing it,
the active checkout, and loads `zsh/_startup.zsh` once. Startup then:

1. Loads optional `~/.localrc`, followed by tracked `.commonrc`.
1. Initializes Homebrew, unique `PATH`/`MANPATH`, functions, and topic paths.
1. Sources sorted `path.zsh` files, then prepares Mise when its topic is present.
1. Sources other visible topic `*.zsh` files in catalog order.
1. Loads `zsh/prompt.zsh` as the sole prompt implementation.
1. Runs `compinit` once and loads sorted completion files.
1. Loads optional syntax highlighting last.

Startup owns tool preparation order: Android selects Java after successful Mise
activation and preserves the previous Java environment when preparation fails.
Mise still discovers the current project's configuration and preserves personal
overrides. See the [startup decision](docs/adr/0007-prepare-tool-context-before-topic-configuration.md).

After topic configuration and activation, startup restores the checkout's `bin`
to the front of `PATH`. Its hooks restore that priority after runtime hooks,
before each prompt and after directory changes. Mise still switches project
runtimes. Reloading is idempotent: paths, hooks, and implementation state remain
de-duplicated.

The prompt is drawn from state rather than by running commands. Its battery
and Git segments are computed in the background and arrive a moment after the
prompt, so a large repository never holds up typing; in the same directory the
previous answer stands in until the new one arrives. The right-hand side shows
the context a command would act on: the current Kubernetes context, read from
the kubeconfig without starting `kubectl`, and the AWS profile when
`AWS_PROFILE` or an `aws-vault` session sets one. A name containing `prod` is
shown in red.

A topic whose CLI generates its own completion (`kubectl`, `docker`, `coolify`,
`codex`) sources it from `~/.cache/dotfiles`, regenerated when the command
resolves to another file or that file changes.

`pnpm/path.zsh` supplies `PNPM_HOME` (defaulting to `~/Library/pnpm`) and adds
both `$PNPM_HOME/bin`, where pnpm 11 and newer link global executables, and
`$PNPM_HOME`, which can hold standalone pnpm and older global commands. Both
follow the active checkout's `bin` on `PATH`, so a global package cannot shadow
managed commands such as `dot`. A custom `PNPM_HOME` is preserved. `pnpm setup`
is unnecessary: the tracked topic already supplies the environment without
rewriting `~/.zshrc`.

`libpq/path.zsh` appends Homebrew's keg-only `libpq` bin, so `psql`, `pg_dump`
and the other PostgreSQL clients resolve by name. Appending leaves a project's
own PostgreSQL clients first.

If a tool replaces `~/.zshrc` with a regular file, startup can report
`no such file or directory: /Users/zsh/_startup.zsh`. Without startup, `dot`
may resolve to Graphviz and wait for graph input. Restore just the startup
link with the existing linker, without running maintenance:

```bash
checkout="$HOME/.dotfiles" # Use the checkout whose configuration should be active.
"$checkout/_scripts/link-config" --policy numbered-backup \
  "$checkout/zsh/zshrc.symlink" "$HOME/.zshrc"
exec zsh -l
```

The replaced file, including any lines a tool appended, is preserved as
`~/.zshrc.backup` (or the next free numbered suffix). Review those additions
before moving any needed environment settings to `~/.localrc`; keep
`~/.zshrc` as the managed link. `command -v dot` should then name the active
checkout's `bin/dot`, and `dot --help` should print the dotfiles management help.

### Configuration ownership

| Configuration          | Installed location                 | Ownership rule                                                                 |
| ---------------------- | ---------------------------------- | ------------------------------------------------------------------------------ |
| Private environment    | `~/.localrc`                       | Generated locally, mode `600`, never committed; machine values, no credentials |
| Provider-key stores    | `~/.config/dotfiles/provider-keys` | Written by `provider-keys-sync`, SOPS-encrypted, mode `600`, never tracked     |
| Shared shell defaults  | `.commonrc`                        | Tracked and secret-free                                                        |
| Git identity           | `git/gitconfig.local.symlink`      | Generated locally and gitignored                                               |
| Git worktree overrides | `~/.gitconfig.worktree`            | Tracked; applied only to linked worktrees, above the machine-local include     |
| Private SSH hosts      | `~/.ssh/config_local`              | Preserved by the tracked SSH config                                            |
| SOPS age identities    | `~/.config/sops/age/`              | Machine-private, mode `600`                                                    |
| Zed settings           | `~/.config/zed/settings.json`      | Tracked JSONC-compatible config, no plaintext credentials                      |
| Neovim configuration   | `~/.config/nvim`                   | `init.lua` and the plugin lock linked; Neovim's own writes land as a diff      |
| OpenCode config        | `~/.config/opencode`               | `opencode.jsonc` and `cli.json` linked; the rest is OpenCode's own             |
| Claude Code settings   | `~/.claude/settings.json`          | Tracked; Claude Code's own writes land as a diff                               |
| Herdr settings         | `~/.config/herdr-app`              | Settings, programs, theme and Estro layout and mods                            |
| btop settings          | `~/.config/btop`                   | `btop.conf` and the theme linked; btop's own writes land as a diff             |
| Tool themes            | `~/.config`, `~/.atuin/themes`     | lazygit, eza and Atuin theme files linked from their topics                    |
| Codex configuration    | `~/.codex/config.toml`             | Machine-local: Codex records project trust and plugin state in it              |
| direnv config          | `~/.config/direnv/direnv.toml`     | Rendered locally from the trusted roots and gitignored                         |

Never place secrets in tracked configuration or simulate interpolation with
`$VARIABLE`: Zed treats such values literally in settings fields. Prefer OAuth
or a process-backed integration that reads inherited environment. Zed formats
JSON and JSONC on save with its managed Prettier; `.prettierrc.json` applies
Zed's [documented JSONC parser workaround](https://zed.dev/docs/languages/json#jsonc-prettier-formatting)
to prevent trailing commas. Keep keys, kubeconfigs, auth receipts, and
account-specific state outside this repository.

### Secrets

No shell exports a credential: every shell's environment is inherited by every
process started from it, coding agents included. There are two kinds of
secret, and each is delivered only where it is needed
([ADR-0009](docs/adr/0009-deliver-secrets-to-the-project-or-command.md)).

A **project secret** belongs to one project. Keep it in that project as a
SOPS-encrypted dotenv file and load it with direnv:

```bash
sops encrypt --age "$SOPS_AGE_RECIPIENTS" --input-type dotenv \
  --output-type dotenv plain.env >secrets.sops.env
printf 'use sops\n' >.envrc
```

`use sops [file]` comes from `direnv/lib/sops.sh`, which the `direnv`
installer links into `~/.config/direnv/lib`. The variables exist only inside
that directory and direnv reloads them when the file changes. Edit the file
with `sops edit secrets.sops.env`.

A **provider key** belongs to an account, and a tool needs it wherever it
runs, such as OpenCode's model providers. Bitwarden is where it is kept and
rotated: one secure note per tool, named `dotfiles/provider-keys/<tool>`,
holding `KEY=value` lines.

```bash
export BW_SESSION=$(bw unlock --raw)
provider-keys-sync
```

`provider-keys-sync` writes each note to
`~/.config/dotfiles/provider-keys/<tool>.env`, encrypted to the default age
identity, and prints key names, never values. Run it on a new Mac and after
changing a note. `with-provider-keys <tool> -- <command>` then decrypts that
store into the environment of that one command; without a store it runs the
command without keys and says so. Three shell functions start their tool this
way, each with its own store: `opencode` (the `opencode` store,
also used by Zed's OpenCode agent), `grok` (the `grok` store, whose
`GITHUB_PERSONAL_ACCESS_TOKEN` authenticates the GitHub MCP server of Grok's
plugins) and `vultr-cli` (the `vultr` store, `VULTR_API_KEY`). A tool with a
credential store of its own, such as `gh auth login` or OMP's `/login`, keeps
its key there instead.

`sops/install.sh` derives a missing `recipient.txt` from the default identity,
which is what `SOPS_AGE_RECIPIENTS` is read from.

The SSH and age identities exist only on this Mac, and losing the age identity
loses every secret encrypted to it. `key-backup` stores each identity that
`ssh-key-create` and `sops-key-create` can create (`ssh-default`,
`ssh-personal`, `ssh-work`, `age-default`, `age-personal`, `age-work`) in
Bitwarden as the secure note `dotfiles/keys/<key>`, replacing a note already
there. Every other SSH private key directly in `~/.ssh`, such as one a service
handed out, is backed up as `ssh/<file>` in the note `dotfiles/keys/ssh/<file>`;
a file counts as a key when its first line is a private-key header, and the
files SSH itself keeps there never do. A key no such name can cover, a link or
a file name outside letters, digits and `._@+-`, is reported and skipped. On a
new Mac, `key-restore` writes back
each backed-up key that Mac lacks, the `ssh/<file>` notes included, before any
key is created there. It never overwrites a key: naming one
that exists is refused, and without names an existing key is left alone. Both
need the unlocked vault, print no key material, and are never run by an
installer.

### Commit signing and secret scanning

`git/install.sh` signs commits and tags with the default SSH key once
`ssh-key-create default` has created it: it adds `user.signingkey`,
`commit.gpgsign` and `tag.gpgsign` to `~/.gitconfig.local`, and leaves a value
already there alone, so `gpgsign = false` in that file keeps signing off.
GitHub shows a commit as verified only after the key is registered as a
signing key, which the checklist names:
`gh ssh-key add ~/.ssh/id_ed25519.pub --type signing`.

The tracked gitconfig sets `core.hooksPath` to `~/.config/git/hooks`, a link
to `git/hooks`. Git then reads no repository's own hooks directory, so every
hook there is a link to `_dispatch`, which runs `gitleaks` over the staged
changes before a commit and then the repository's own hook of the same name,
with the same arguments and input. A finding stops the commit; `--no-verify`
overrides a wrong one. A repository that sets `core.hooksPath` itself, as
husky does, never reaches the dispatcher: add `gitleaks` to that project's own
pre-commit hook if it should be scanned.

CI scans this repository's whole history with the same tool.
`.gitleaksignore` lists the findings reviewed as placeholders. Dependabot
proposes updates for the SHA-pinned GitHub Actions only; Homebrew and Mise
software moves through the controlled upgrade.

### Editors

Neovim is the editor every shell opens: `EDITOR`, `VISUAL` and Git's
`core.editor` all name `nvim`, so a commit message, `sops edit` or
`kubectl edit` opens in the terminal that asked for it, locally, inside tmux
and over SSH. `neovim/init.lua` configures it for that job and nothing more. It
holds one plugin, the Catppuccin colorscheme, installed by Neovim's built-in
`vim.pack` at the revision `neovim/nvim-pack-lock.json` records; when the
plugin cannot be fetched Neovim still starts, on a bundled colorscheme. Update
the plugin with `:lua vim.pack.update()` and keep the lock's diff.

Zed is the project editor, opened on purpose with `zed <path>`. Override
`EDITOR` in `~/.localrc` to change the default.

### Terminals and themes

Three tools can split a screen or hold a session, and each has one job here:

- **Ghostty** owns layout: tabs, splits and the quick terminal.
- **Herdr** owns the coding agents' sessions and their worktrees.
- **tmux** owns persistence only: a session that has to outlive its terminal,
  on this Mac or a remote host. `t` attaches to one or creates it. tmux never
  starts by itself, and `tmux.conf` binds no pane navigation or resizing.

Every themable tool is fixed on Catppuccin Macchiato, whatever the system
appearance: Ghostty, Zed, Herdr, Neovim, tmux, delta, bat, fzf, btop, lazygit,
eza and Atuin. bat and delta bundle the theme; Neovim installs it as its one
plugin; the `btop`, `lazygit`, `eza` and `atuin` topics link the official
theme files, vendored unchanged with their upstream revision in the first
line; the fzf colours are set in `zsh/config.zsh`. Lens and Postman take their
theme from their own preferences.

### Coding agents

One instruction file, `agents/instructions.md`, is every coding agent's global
`AGENTS.md`: the `agents` installer links it as `~/.claude/CLAUDE.md`,
`~/.codex/AGENTS.md`, `~/.config/opencode/AGENTS.md`, and
`~/.gemini/AGENTS.md` for Antigravity. A
project's own instructions still take precedence.

- **Claude Code** runs from Mise; the `claude` cask is the desktop app, which
  includes Claude Code on the desktop. `claude/settings.json` is linked, so a
  change made through `/model` or `/config` shows up as a diff to keep or
  discard. `~/.claude.json` and the rest of `~/.claude` stay machine-local.
  Its `env` sets `DISABLE_UPDATES`, because Claude Code's own updater runs
  `npm install -g` with the first Node on `PATH` and leaves a copy outside the
  Mise declaration that shadows it; upgrade through `dot`'s software picker.
  Its hooks run Impeccable through `claude/impeccable-hook.sh`, linked into
  `~/.claude`, which does nothing unless the project has a root `DESIGN.md`:
  Claude Code cannot limit a user-level hook to certain projects.
  The remaining hook entries and the `statusLine`, which call
  `~/.orca/agent-hooks`, belong to Orca, which writes them into this file and into
  `herdr/codex-hooks.json` on every install or update. They are kept
  committed rather than fought: without Orca's environment they read their
  input and exit without a decision. Change them only through Orca.
- **Codex** runs from Mise. Its `config.toml` records project trust, plugin
  state and desktop preferences, so it is not versioned. Upgrade the managed CLI through
  `dot`'s software picker; its package-manager self-update installs a separate
  copy outside the Mise declaration and lock. Its Impeccable hooks in
  `herdr/codex-hooks.json` run the same gate, linked as
  `~/.codex/impeccable-hook.sh` and given Codex's own `~/.agents/skills`.
- **OpenCode** is v2, the `opencode-v2` formula from the `anomalyco/tap` tap;
  the `opencode-desktop` cask is its desktop app. `opencode.jsonc` declares the
  models, the Argent MCP server, two plugins, and the MCP servers rendered from
  the catalog below; `cli.json` holds the terminal defaults. OpenCode has no Anthropic subscription login of its own,
  so that file pins the Anthropic auth plugin on the release line matching the
  installed OpenCode; see the
  [Anthropic provider notes](opencode/README.md#anthropic-provider).
  [`opencode/README.md`](opencode/README.md#moving-from-opencode-v1) records
  what the move from v1 changed and the deprecated form the file keeps.
- **Grok Build** is the `grok-build` cask, which installs `grok` and its shell
  completion. `grok/env.zsh` sets `GROK_DISABLE_AUTOUPDATER`, because its own
  updater would install a second copy below `~/.grok` outside Homebrew.
  `~/.grok/config.toml` records the installer, plugins and marketplace state,
  so it stays machine-local. Grok reads the shared instructions through
  `~/.claude/CLAUDE.md`. Sign in with `grok login`.
- **Antigravity CLI** is the `antigravity-cli` cask, whose `agy` wrapper
  disables the built-in updater so Homebrew owns the version. Its
  `settings.json` holds the workspace trust list and is rewritten on every
  start, so it stays machine-local; the shared instructions are linked as
  `~/.gemini/AGENTS.md`. The first `agy` opens the browser sign-in.
- **Cursor CLI** is the `cursor-cli` cask, which installs `cursor-agent`. It
  has no user-level settings or instruction file to link; it reads a project's
  `AGENTS.md`. Sign in with `cursor-agent login`. On any channel but `static`
  it updates itself on start into `~/.local/share/cursor-agent` and links
  `cursor-agent`, `agent` and `cursor` into `~/.local/bin`, a copy the cask
  never sees; `cursor/install.sh` sets `channel` to `static` in the otherwise
  machine-local `~/.cursor/cli-config.json` and warns while such a copy
  remains. `cursor-agent update` still installs that copy: upgrade through
  `dot`'s software picker.
- **Orca** is the `stablyai/orca/orca` cask, an IDE that runs these agents in
  terminals and worktrees and updates itself. Its agent-status hooks are
  described under Claude Code above; its own state stays machine-local.
- **omp** is the `omp` formula from the `can1357/tap` tap, a terminal coding
  agent. Nothing of its configuration is linked.
- **Herdr** is the `herdr-app` cask, a desktop workspace that runs these agents
  side by side. `herdr/install.sh` links settings, programs, the theme and the
  Estro layout into `~/.config/herdr-app`. For the bundled mods, helpers and
  shortcuts, see [Estro setup](herdr/README.md). `settings.json` uses the
  terminal font and the Catppuccin Macchiato palette for both appearances and
  turns telemetry off. Changes made in the Settings window appear in the
  working tree.
  `programs.json` starts Cursor as `cursor-agent`, because Herdr's default
  `agent` is the name Grok Build also installs. It starts Claude Code with
  `--dangerously-skip-permissions` and Codex with
  `--dangerously-bypass-approvals-and-sandbox`, so an agent Herdr starts runs
  every command without asking; Codex keeps the `--no-daemon` Herdr itself
  passes. Herdr needs `herdr-core`, which
  Homebrew does not package: accept the install Herdr offers on first launch.
- **T3 Code** is the `t3-code` cask, a desktop GUI for coding agents. No topic
  links anything of it, so its settings stay machine-local.

The installers of Grok, Antigravity and Cursor outside Homebrew append `PATH`
lines to `~/.zshrc`, which is a link into this checkout. Discard that diff
instead of committing it; `tests/zsh_startup_test.sh` fails while it is there.

CodeGraph indexes are per checkout and nothing builds them automatically: the
shared instructions tell an agent to run `codegraph init` when `.codegraph/` is
missing, and to list `.codegraph/**` among the files a repository copies into
new worktrees.

### MCP servers

`agents/_mcp-servers.tsv` declares the MCP servers once, one row per server
with the agents that use it: CodeGraph and Context7 for every agent, and
PostHog where no plugin or sign-in already covers it. `_scripts/mcp-servers`
is its one consumer
([ADR-0008](docs/adr/0008-declare-mcp-servers-once.md)):

| Command                               | Purpose                                                        |
| ------------------------------------- | -------------------------------------------------------------- |
| `_scripts/mcp-servers render`         | Rewrite the server lists in the tracked Zed and OpenCode files |
| `_scripts/mcp-servers render --check` | Fail when one of those files no longer matches the catalog     |
| `_scripts/mcp-servers apply`          | Add or update the servers in Claude Code and Codex             |

Edit the catalog, run `render`, and commit both. The tracked files hold
exactly what the catalog declares, so do not edit their server lists by hand.
`agents/install.sh` runs `apply` during `dot`: Claude Code and Codex keep MCP
servers in machine-local files, so they receive them through `claude mcp` and
`codex mcp`. A server one of them holds that the catalog does not declare is
listed and left alone.

### Trusted roots

A project's `.envrc`, `.env` and Mise configuration take effect without a
per-project `direnv allow` or `mise trust` when the project lives beneath a
trusted root: this checkout, `$WORKSPACE`, or `~/.herdr/worktrees`, where Herdr
creates agent worktrees. Everywhere else,
direnv and Mise still ask. `_scripts/trusted-roots` is the one declaration of
that list. `direnv/install.sh` renders it into the whitelist of
`~/.config/direnv/direnv.toml`, which also loads `.env` files, and
`_scripts/mise-policy` supplies it to Mise startup and managed commands. Moving `WORKSPACE`
in `.localrc` therefore takes effect for direnv on the next `dot` run.

### Public page

`_site/` holds a single static page that introduces this repository to someone
who found it on GitHub: every declared tool as a numbered part on one of three
runners, the bootstrap and update lifecycle as an instruction sheet, and links
to the suites and the decision records. Open `_site/index.html` in a browser to
read it; it needs no server and no build step.

The page is published at <https://dotfiles.witek.workers.dev> as Cloudflare
static assets, with no Worker code. `wrangler.jsonc` names the directory and
nothing else: it holds no account identifier, so Wrangler deploys to the
account its active profile is signed in to. Publish from the repository root,
from a clean checkout of `main`, after the suites pass:

```bash
_scripts/test
wrangler deploy
```

No workflow publishes the page, so those suites are the only check between a
change and a visitor. Wrangler prints the profile it is about to use; when the
home directory is bound to another account, bind this checkout to the right
one once with `wrangler auth activate <profile>`. That binding is machine-local
and is not tracked.

The page is HTML and CSS only. It runs no script and loads its stylesheet, its
icon and its two typefaces from `_site/` itself, so a visit sends no request to
another server. The typefaces are Archivo and M PLUS Rounded 1c, each under the
SIL Open Font License kept beside it in `_site/fonts/`.

Its three runners are generated regions.
`_scripts/render-software-catalog --page` writes each part's number, name,
description and the line of `Brewfile` or `mise/config.toml` that declares it. Versions are left off the
page on purpose: an upgrade rewrites them, and the page would go stale with
every upgrade. A part's line number does move when lines are added above it, so
run the renderer after any edit to either file, not only after a new
declaration. Everything outside the generated regions is written by hand.

`PRODUCT.md` records who the page is for and what it must stay true to, and
`DESIGN.md` records its visual system.

## Validation

The test suites create isolated homes and fake external commands; they do not
apply configuration to the real Mac. Run every safe suite without maintaining
a duplicated filename list:

```bash
_scripts/test
```

`tests/documentation_test.sh` ensures that every public `bin/` command, Zsh
function, alias, Homebrew declaration, Mise tool, and installer helper remains
documented, and that the public page still shows every declaration and links
every decision record. `tests/site_test.sh` holds that page to running no
script and loading nothing from another server. `tests/zed_settings_test.sh`
validates the JSON/JSONC formatter contract. Run the focused suite first, then the complete suite for
repository-wide work.

Static checks used by this repository include:

```bash
git grep -IlzE '^#!.*(bin/sh|bash)([[:space:]]|$)' -- ':!*.md' ':!.agents/' \
  | xargs -0 shellcheck
git grep -IlzE '^#!.*(bin/sh|bash)([[:space:]]|$)' -- ':!*.md' ':!.agents/' \
  | xargs -0 shfmt -d -i 2 -ci -bn
git ls-files -z -- '*.zsh' | xargs -0 -n1 zsh -n
while IFS= read -r -d '' markdown_path; do
  [ ! -f "$markdown_path" ] || mdformat --check "$markdown_path"
done < <(
  git ls-files -z --cached --others --exclude-standard -- '*.md' ':!.agents/'
)
git diff --check
```

The Mise-managed `mdformat` includes the GFM and frontmatter plugins required
to preserve tables and skill metadata. The checks skip the vendored agent
skills under `.agents/`, which `skills-lock.json` records.

GitHub Actions runs the same checks and `_scripts/test` on macOS for every pull
request and every push to `main`; see `.github/workflows/ci.yml`.

CI installs only its required check tools through Mise with `--locked`, using
the repository's config and lock: ShellCheck, shfmt, Go, Python, uv, and mdformat.
The formatter's GFM and frontmatter plugins have explicit versions in the same
declaration. Actions use full commit SHAs, Mise has an explicit version, and the
runner names macOS 15. GitHub may still update that runner image, and the legacy
Mise lock does not freeze all transitive language-package dependencies.

## Extend the setup

### Add a topic

1. Create a visible top-level directory that does not use a reserved name.
1. Add only the files the topic needs: `install.sh`, `*.symlink`, `path.zsh`,
   `aliases.zsh`, `env.zsh`, or `completion.zsh`.
1. Make `install.sh` executable, non-interactive, and idempotent.
1. Use `_scripts/installer-preamble.sh` for guards, output, and links.
1. Add fixture coverage and update this README for any public surface.

### Add a dependency

- Add system packages, applications, fonts, and taps to `Brewfile`.
- Add language-package CLIs and runtimes to `mise/config.toml`, regenerate the
  lock from the repository root, and review the generated diff.
- Keep the declaration literal and on one line; a line the declaration reader
  does not accept stops the catalog, the documentation check and upgrade
  discovery for that file.
- Give the new declaration a trailing comment: it is the catalog description
  the catalog renders, and a declaration without one stops the render.
- Run `_scripts/render-software-catalog` to update the catalog tables.
  Documentation coverage reports a stale table, including a declaration missing
  from it.
- Run `_scripts/render-software-catalog --page` to update the public page.
  Documentation coverage reports a stale page the same way.

Implementation, testing, and delivery rules live in
[`CODING_STANDARDS.md`](CODING_STANDARDS.md). Agent-specific instructions live
in [`AGENTS.md`](AGENTS.md).
