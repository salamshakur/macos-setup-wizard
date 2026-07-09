#!/usr/bin/env bash
set -e

echo "🚀 Starting Mac bootstrap..."
echo "⚠️ Make sure you're logged into the Mac App Store for mas apps beforehand."

# Keep sudo alive (asks once)
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

# Disable Homebrew analytics & prompts
export HOMEBREW_NO_ANALYTICS=1
export HOMEBREW_NO_ENV_HINTS=1
export HOMEBREW_INSTALL_FROM_API=1
export NONINTERACTIVE=1

# Install Homebrew if missing
if ! command -v brew &>/dev/null; then
  echo "🍺 Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Ensure brew is in PATH (Intel + Apple Silicon safe)
eval "$(/usr/local/bin/brew shellenv 2>/dev/null || /opt/homebrew/bin/brew shellenv)"

brew update

# Install mas (for App Store)
brew install mas

echo "📦 Installing Brewfile packages..."
brew bundle install

echo "⌨️ Installing Logitech Options+..."
curl https://download01.logi.com/web/ftp/pub/techsupport/optionsplus/logioptionsplus_installer_patch.zip --output ~/Downloads/logioptionsplus_installer_patch.zip
unzip ~/Downloads/logioptionsplus_installer_patch.zip -d ~/Downloads/logioptionsplus_installer_patch >> /dev/null
cd ~/Downloads/logioptionsplus_installer_patch
open *.app
rm ~/Downloads/logioptionsplus_installer_patch.zip

# Gotta make sure this claude cli is logged in though...
claude mcp add apple-notes -- npx @griches/apple-notes-mcp
claude mcp add apple-messages -- npx @griches/apple-messages-mcp
claude mcp add apple-contacts -- npx @griches/apple-contacts-mcp
claude mcp add apple-reminders -- npx @griches/apple-reminders-mcp
claude mcp add apple-calendar -- npx @griches/apple-calendar-mcp
claude mcp add apple-maps -- npx @griches/apple-maps-mcp
claude mcp add apple-mail -- npx @griches/apple-mail-mcp
claude mcp add playwright npx @playwright/mcp@latest

echo "✅ Bootstrap complete!"