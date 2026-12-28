# =============================================================================
# Brewfile — declarative list of everything Homebrew installs.
# Run indirectly via ./setup.sh, or directly with:  brew bundle --file=Brewfile
# Works on both Intel and Apple Silicon Macs.
# =============================================================================

# ---- Taps -------------------------------------------------------------------
# Since Homebrew 6.0 (June 2026) third-party taps must be trusted or the bundle
# fails. `trusted: true` does this declaratively, so you no longer need to run
# `brew trust --cask hamed-elfayome/claude-usage/claude-usage-tracker` by hand.
tap "hamed-elfayome/claude-usage", trusted: true

# ---- CLI tools --------------------------------------------------------------
brew "mas"    # Mac App Store CLI — drives the `mas` entries at the bottom
brew "htop"   # process monitor
brew "gh"     # GitHub CLI — used by Claude Code for repos, PRs & issues
brew "node"   # REQUIRED: the Claude MCP servers run via `npx`

# ---- Applications (casks) ---------------------------------------------------
cask "1password"
cask "1password-cli"
cask "discord"
cask "betterdisplay"
cask "nordvpn"
cask "insomnia"
cask "slack"
cask "spotify"
cask "steam"
cask "cursor"
cask "whatsapp"           # cask is actively maintained and works (verified 2026)
cask "zoom"
cask "craft"
cask "cyberduck"          # SFTP client with drag-and-drop
cask "docker-desktop"
cask "gfxcardstatus"      # Intel-only GPU switcher; harmless/idle on Apple Silicon
cask "qbittorrent"
cask "balenaetcher"
cask "godot"
cask "google-chrome"
cask "visual-studio-code"
cask "terax"
cask "logi-options+"      # replaces the old manual Logitech installer download/patch

# ---- Claude Code CLI + usage tracker ---------------------------------------
cask "claude-code@latest"    # bleeding-edge channel (newest features)
cask "claude-usage-tracker"  # menu-bar usage meter; shows data after Claude is used

# ---- Mac App Store (requires being signed into the App Store app) -----------
mas "1Password for Safari", id: 1569813296
mas "Goodnotes", id: 1444383602
