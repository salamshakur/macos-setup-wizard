#!/usr/bin/env bash
# =============================================================================
# setup.sh — one-command Mac setup wizard (Intel + Apple Silicon).
#
# Just run:   ./setup.sh
#
# It runs every automatable step back-to-back and PAUSES only at the points
# that genuinely need a human:
#   1. Signing into the App Store                                 -> Phase 1
#   2. Logging into GitHub and the Claude Code CLI (browser)      -> Phase 4
#   3. Granting node/claude permissions in System Settings        -> Phase 6
#
# The script is idempotent: safe to re-run. Finished steps are skipped.
# =============================================================================

set -uo pipefail   # NOTE: not -e; we handle errors per-step so one flaky cask
                   #       can't abort the whole wizard.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BREWFILE="$SCRIPT_DIR/Brewfile"

# ---- pretty output ----------------------------------------------------------
c_reset=$'\033[0m'; c_bold=$'\033[1m'; c_blue=$'\033[34m'
c_green=$'\033[32m'; c_yellow=$'\033[33m'; c_red=$'\033[31m'
step()  { printf "\n${c_bold}${c_blue}==> %s${c_reset}\n" "$*"; }
info()  { printf "    %s\n" "$*"; }
ok()    { printf "    ${c_green}✓ %s${c_reset}\n" "$*"; }
warn()  { printf "    ${c_yellow}! %s${c_reset}\n" "$*"; }
err()   { printf "    ${c_red}✗ %s${c_reset}\n" "$*"; }
pause() { printf "\n${c_yellow}%s${c_reset}\n" "$*"; read -r -p "    Press Enter when ready to continue... " _; }
ask()   { # ask "Question?"  -> returns 0 for yes
  local reply; read -r -p "    $* [y/N] " reply
  case "$reply" in [yY]|[yY][eE][sS]) return 0;; *) return 1;; esac
}

printf "${c_bold}🚀 Mac setup wizard${c_reset}\n"
info "Working folder: $SCRIPT_DIR"

# =============================================================================
# Phase 1 — Preflight
# =============================================================================
step "Phase 1/7 — Preflight"

if [[ ! -f "$BREWFILE" ]]; then
  err "No Brewfile found next to this script. Aborting."; exit 1
fi
ok "Found Brewfile"

info "Two things need YOUR attention before the App Store apps can install:"
info "  • Open the App Store app and make sure you're signed in with your Apple ID."
pause "Sign into the App Store now (needed for 1Password-for-Safari & Goodnotes)."

# Keep sudo alive so Homebrew/casks don't stop to re-prompt for your password.
step "Caching your password (sudo) for the rest of the run"
if sudo -v; then
  ( while true; do sudo -n true; sleep 60; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
  ok "sudo cached"
else
  warn "Could not cache sudo; you may be prompted for your password later."
fi

# =============================================================================
# Phase 2 — Homebrew
# =============================================================================
step "Phase 2/7 — Homebrew"

# Quiet, non-interactive Homebrew.
export HOMEBREW_NO_ANALYTICS=1
export HOMEBREW_NO_ENV_HINTS=1
export HOMEBREW_INSTALL_FROM_API=1
export NONINTERACTIVE=1

# Pick the right prefix for this Mac's architecture.
if [[ "$(uname -m)" == "arm64" ]]; then
  BREW_PREFIX="/opt/homebrew"      # Apple Silicon
else
  BREW_PREFIX="/usr/local"         # Intel
fi

if ! command -v brew >/dev/null 2>&1; then
  info "Installing Homebrew (may ask for your password / install Xcode tools)..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Load brew into this shell (works whichever prefix it landed in).
if [[ -x "$BREW_PREFIX/bin/brew" ]]; then
  eval "$("$BREW_PREFIX/bin/brew" shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

if ! command -v brew >/dev/null 2>&1; then
  err "Homebrew still not on PATH. Aborting."; exit 1
fi
ok "Homebrew ready: $(command -v brew)"

info "Updating Homebrew..."
brew update || warn "brew update had issues; continuing."

# =============================================================================
# Phase 3 — Install everything from the Brewfile
# =============================================================================
step "Phase 3/7 — Installing all apps & tools from the Brewfile"
info "This is the long one. Grab a coffee ☕"
if brew bundle install --file="$BREWFILE"; then
  ok "All Brewfile packages installed"
else
  warn "One or more packages failed (often a flaky download or App Store sign-in)."
  warn "Re-running './setup.sh' later will retry just the missing ones."
fi

# =============================================================================
# Phase 4 — GitHub + Claude Code CLI logins  (INTERACTIVE CHECKPOINT)
# =============================================================================
step "Phase 4/7 — GitHub & Claude Code CLI logins"

if ! command -v gh >/dev/null 2>&1; then
  warn "The 'gh' CLI isn't on PATH — re-run this script to retry installing it."
elif gh auth status --hostname github.com >/dev/null 2>&1; then
  ok "GitHub CLI already logged in"
elif ask "Log into GitHub now? (opens your browser)"; then
  # ssh: git pushes/pulls use your SSH key; gh offers to create/upload one.
  if gh auth login --hostname github.com --git-protocol ssh --web; then
    ok "GitHub CLI logged in"
  else
    warn "GitHub login didn't finish. Run 'gh auth login' later."
  fi
else
  info "Skipped. Run 'gh auth login' whenever you're ready."
fi

if ! command -v claude >/dev/null 2>&1; then
  # The cask symlinks `claude` into the brew prefix; re-source just in case.
  eval "$("$BREW_PREFIX/bin/brew" shellenv)" 2>/dev/null || true
fi

if ! command -v claude >/dev/null 2>&1; then
  err "The 'claude' CLI isn't on PATH — the claude-code cask may have failed."
  warn "Fix that (re-run this script), then continue; MCP setup needs it."
else
  ok "claude CLI found: $(claude --version 2>/dev/null || echo present)"
  info "The MCP servers can only be added AFTER the CLI is logged in."
  info "In a moment, run '/login' inside Claude (or it opens a browser to sign in)."
  if ask "Open Claude now to log in? (say no if you're already logged in)"; then
    info "Launching Claude — type /login, sign in, then type /exit to come back here."
    claude || true
  fi
  pause "Make sure Claude is logged in before continuing to MCP setup."
fi

# =============================================================================
# Phase 5 — Register MCP servers (user scope = available everywhere)
# =============================================================================
step "Phase 5/7 — Registering Claude MCP servers"

# add_mcp <name> <command> [args...]
add_mcp() {
  local name="$1"; shift
  if ! command -v claude >/dev/null 2>&1; then
    warn "Skipping MCP '$name' — claude CLI unavailable."; return
  fi
  if claude mcp list 2>/dev/null | grep -qi -- "$name"; then
    ok "MCP '$name' already registered"; return
  fi
  if claude mcp add -s user "$name" -- "$@" >/dev/null 2>&1; then
    ok "Added MCP '$name'"
  else
    warn "Could not add MCP '$name' (is the CLI logged in?)"
  fi
}

# add_http_mcp <name> <url>   — for hosted (remote) servers; nothing runs locally.
add_http_mcp() {
  local name="$1" url="$2"
  if ! command -v claude >/dev/null 2>&1; then
    warn "Skipping MCP '$name' — claude CLI unavailable."; return
  fi
  if claude mcp list 2>/dev/null | grep -qi -- "$name"; then
    ok "MCP '$name' already registered"; return
  fi
  if claude mcp add --transport http -s user "$name" "$url" >/dev/null 2>&1; then
    ok "Added MCP '$name'"
  else
    warn "Could not add MCP '$name' (is the CLI logged in?)"
  fi
}

# -s user makes these available in EVERY folder, not just this one.
add_mcp apple-notes    npx @griches/apple-notes-mcp
add_mcp apple-messages npx @griches/apple-messages-mcp
add_mcp apple-contacts npx @griches/apple-contacts-mcp
add_mcp apple-reminders npx @griches/apple-reminders-mcp
add_mcp apple-calendar npx @griches/apple-calendar-mcp
add_mcp apple-maps     npx @griches/apple-maps-mcp
add_mcp apple-mail     npx @griches/apple-mail-mcp
add_mcp playwright     npx @playwright/mcp@latest

# Hosted servers: these sign in through the browser, so no API token is stored.
add_http_mcp digitalocean https://mcp.digitalocean.com/mcp
info "DigitalOcean needs a one-time sign-in: run 'claude', type /mcp, pick digitalocean."

# =============================================================================
# Phase 6 — System permissions  (MANUAL CHECKPOINT)
# =============================================================================
step "Phase 6/7 — Grant node & claude system permissions"
info "The Apple MCPs control Notes/Mail/Calendar/etc. via automation. macOS will"
info "prompt to approve 'node' (and 'claude') the FIRST time each MCP runs — just"
info "click Allow. You can also pre-authorize them here."
info ""
info "Opening System Settings → Privacy & Security → Automation."
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation" 2>/dev/null || true
info "If an app doesn't work later, also check these panes:"
info "  • Accessibility     (Privacy & Security → Accessibility)"
info "  • Full Disk Access  (Privacy & Security → Full Disk Access) — for Mail/Notes"
pause "Review the Automation list (node/claude appear after first use)."

# =============================================================================
# Phase 7 — Open your daily-driver apps
# =============================================================================
step "Phase 7/7 — Open apps"
OPEN_APPS=("1Password" "Google Chrome" "Slack" "Spotify" "Craft" "Cursor")
info "Will open: ${OPEN_APPS[*]}"
info "(Edit the OPEN_APPS list near the bottom of this script to change these.)"
if ask "Open these apps now?"; then
  for app in "${OPEN_APPS[@]}"; do
    if open -a "$app" >/dev/null 2>&1; then ok "Opened $app"; else warn "Couldn't open $app"; fi
  done
fi

# =============================================================================
# Done
# =============================================================================
printf "\n${c_bold}${c_green}✅ Setup complete!${c_reset}\n"
info "Re-run './setup.sh' anytime — it safely skips what's already done."
info "The claude-usage-tracker menu-bar app fills in once you've used Claude a bit."
