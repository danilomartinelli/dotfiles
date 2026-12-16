# Homebrew declarations for this machine.
#
# A trailing comment is the entry's catalog description, and the comment above a
# cask block is its catalog group. _scripts/render-software-catalog renders both
# into README.md, so an entry without one stops the render.
#
# Homebrew evaluates this file as Ruby, but _scripts/declared_software.py reads
# it literally and refuses conditionals, loops and entry options
# (docs/adr/0002), so both always see the same software.

cask_args appdir: '/Applications'

# Third-party taps trusted by homebrew/_bundle.sh
tap 'anomalyco/tap'                # Official OpenCode formula tap
tap 'cameroncooke/axe'             # AXe iOS Simulator automation tap
tap 'can1357/tap'                  # omp coding agent formula tap
tap 'coollabsio/coolify-cli'        # Official Coolify CLI formula tap
tap 'hashicorp/tap'                # Official HashiCorp formula tap
tap 'psviderski/tap'                # Uncloud CLI
tap 'stablyai/orca'                # Official Orca cask tap
tap 'vultr/vultr-cli'               # Official Vultr CLI formula tap

# Command line tools
brew 'age'                          # Encryption backend used by SOPS identities
brew 'ansible'                      # Automation and configuration management
brew 'atuin'                        # SQLite-backed shell history with optional sync
brew 'aws-vault'                    # Keychain-backed AWS credentials and SSO sessions
brew 'awscli'                       # AWS command-line interface
brew 'cameroncooke/axe/axe'         # iOS Simulator accessibility and input automation (`axe`)
brew 'bat'                          # Syntax-highlighting `cat` replacement
brew 'bitwarden-cli'                # Bitwarden command-line client
brew 'btop'                         # Process and resource monitor
brew 'cloudflared'                  # Cloudflare Tunnel client for exposing local services
brew 'cocoapods'                    # Cocoa dependency manager for iOS/macOS projects (React Native)
brew 'coollabsio/coolify-cli/coolify-cli' # Coolify API command-line client (`coolify`)
brew 'coreutils'                    # GNU core utilities, including `gls` and `gdate`
brew 'defaultbrowser'               # Inspect or change the macOS default browser
brew 'direnv'                       # Directory-specific environment loading
brew 'dockutil'                     # Programmatic Dock configuration
brew 'duti'                         # Default application associations
brew 'eza'                          # Modern `ls` replacement
brew 'fastlane'                     # iOS and Android deployment automation
brew 'fd'                           # Modern `find` replacement
brew 'fzf'                          # Command-line fuzzy finder
brew 'gawk'                         # GNU awk
brew 'gh'                           # GitHub CLI
brew 'git'                          # Version control
brew 'git-delta'                    # Syntax-highlighting Git pager
brew 'git-lfs'                      # Git Large File Storage
brew 'gitleaks'                     # Secret scanner
brew 'go-task'                      # Project task runner
brew 'glab'                         # GitLab CLI
brew 'gnu-sed'                      # GNU sed as `gsed`
brew 'grc'                          # Colorized output for common commands
brew 'helm'                         # Kubernetes package manager
brew 'helmfile'                     # Declarative Helm release management
brew 'imagemagick'                  # Image conversion and manipulation
brew 'jq'                           # JSON processor
brew 'ksops'                        # SOPS integration for Kustomize
brew 'kubectx'                      # Kubernetes context and namespace switchers (`kubectx`, `kubens`)
brew 'kubernetes-cli'               # `kubectl`
brew 'kustomize'                    # Kubernetes manifest customization
brew 'vultr-cli'                    # Vultr and VKE command-line client
brew 'lazygit'                      # Git terminal UI
brew 'libpq'                        # PostgreSQL client tools (`psql`, `pg_dump`), on PATH through libpq/path.zsh
brew 'mas'                          # Mac App Store CLI
brew 'mise'                         # Runtime and tool version manager (successor to asdf)
brew 'mkcert'                       # Locally trusted development certificates
brew 'neovim'                       # Terminal editor
brew 'nixfmt'                       # Nix formatter
brew 'nmap'                         # Network discovery and port scanning
brew 'ollama'                       # Local large language model runner
brew 'can1357/tap/omp'              # omp coding agent CLI with the IDE wired in (`omp`)
brew 'anomalyco/tap/opencode-v2'    # OpenCode v2 coding agent CLI (`opencode`)
brew 'pandoc'                       # Document converter
brew 'ripgrep'                      # Fast recursive text search
brew 'skillshare'                   # Manage agent skills and power the Skillshare panel in Herdr
brew 'sops'                         # Secrets encryption with age, KMS, or PGP
brew 'spaceman-diff'                # Visual image diffs
brew 'stern'                        # Multi-pod Kubernetes log tailing
brew 'tmux'                         # Terminal multiplexer
brew 'psviderski/tap/uncloud'       # Uncloud deployment CLI (`uc`)
brew 'usage'                        # Usage-spec support for CLI completions
brew 'hashicorp/tap/vault'          # HashiCorp Vault secrets CLI
brew 'watch'                        # Periodically rerun a command
brew 'watchexec'                    # Rerun commands on file changes
brew 'watchman'                     # Filesystem watcher
brew 'wget'                         # File downloader
brew 'yq'                           # YAML, TOML, and XML processor
brew 'zoxide'                       # Smarter directory navigation
brew 'zsh-autosuggestions'          # Fish-like Zsh suggestions
brew 'zsh-syntax-highlighting'      # Zsh command-line highlighting

# Development
cask 'android-studio'               # Android development IDE
cask 'antigravity-cli'              # Google Antigravity terminal agent (`agy`)
cask 'claude'                       # Anthropic desktop app, including Claude Code on the desktop
cask 'cursor-cli'                   # Cursor terminal agent (`cursor-agent`)
cask 'grok-build'                   # xAI Grok Build terminal agent (`grok`)
cask 'herdr-app'                    # Desktop workspace for terminals and coding agents with the Estro layout
cask 'lens'                         # Kubernetes IDE
cask 'opencode-desktop'             # OpenCode desktop app
cask 'stablyai/orca/orca'           # Orca IDE for orchestrating coding agents across terminals and worktrees
cask 'postman'                      # API development and testing tool
cask 'tableplus'                    # Database management tool
cask 't3-code'                      # Desktop GUI for coding agents
cask 'zed'                          # High-performance collaborative code editor

# Terminal and AWS
cask 'ghostty'                      # Fast, native GPU-accelerated terminal emulator
cask 'session-manager-plugin'       # AWS Systems Manager Session Manager plugin

# Window and menu bar
cask 'bartender'                    # Menu bar icon organiser
cask 'keyclu'                       # Discover and browse application shortcuts

# Browsers and productivity
cask 'archiver-app'                 # Archive manager (open, compress, split files)
cask 'caffeine'                     # Prevents the Mac from going to sleep
cask 'thebrowsercompany-dia'        # Dia browser
cask 'google-chrome'                # Google Chrome browser
cask 'google-drive'                 # Google Drive with Finder (File Provider) integration
cask 'grok-bot'                     # xAI assistant that works across apps and tools
cask 'paste'                        # Clipboard history manager
cask 'raycast'                      # Spotlight alternative with extensions
cask 'skim'                         # Free PDF reader with annotation support

# Design and media
cask 'cleanshot'                    # Screenshot and screen recording tool
cask 'figma'                        # Design tool
cask 'spotify'                      # Music streaming service

# Communication
cask 'discord'                      # Voice, video and text chat
cask 'readdle-spark'                # Email client with smart features
cask 'slack'                        # Team communication and collaboration
cask 'whatsapp'                     # Messaging application

# Network and security
cask 'bitwarden'                    # Password manager
cask 'ngrok'                        # Secure tunnels to local services
cask 'tailscale-app'                # Mesh VPN based on WireGuard
cask 'yubico-authenticator'         # Authenticator for YubiKey security keys

# Runtime and containers
cask 'orbstack'                     # Docker Desktop alternative for macOS

# Fonts
cask 'font-jetbrains-mono-nerd-font' # JetBrains Mono with Nerd Font glyphs (terminal font)

# Mac App Store applications
mas 'Xcode', id: 497799835          # Apple's integrated development environment
