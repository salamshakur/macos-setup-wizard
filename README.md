# Mac Startup Script

One command to set up a fresh Mac — apps, CLI tools, Claude Code, and its MCP
servers — on both **Intel** and **Apple Silicon**.

## Usage

```bash
cd "Startup Script"
./setup.sh
```

That's it. The wizard runs everything in order and pauses only where a human is
genuinely required.

## What it does (7 phases)

| Phase | What happens | Needs you? |
|------:|--------------|:----------:|
| 1 | Preflight + cache your password (sudo). Prompts you to sign into the App Store. | ✋ sign in |
| 2 | Installs Homebrew (arch-aware) and updates it. | auto |
| 3 | Installs **everything** in the `Brewfile` (apps, tools, Claude Code, usage tracker). | auto |
| 4 | Log into GitHub (`gh`), then **log into the Claude Code CLI** — Claude must be logged in before MCPs can be added. | ✋ browser, `/login` |
| 5 | Registers all Claude MCP servers at **user scope** (available in every folder). | auto |
| 6 | Opens System Settings so you can approve `node`/`claude` automation permissions. | ✋ approve |
| 7 | Opens your daily-driver apps. | optional |

The wizard is **idempotent** — re-run `./setup.sh` anytime and it skips whatever
is already done (great for retrying a flaky download).

## The two hard ordering rules

1. **Claude Code CLI must be logged in before MCP servers are added** (`claude mcp add`
   writes to a config the CLI owns). Phase 4 handles this checkpoint.
2. **App Store sign-in must happen before the `mas` apps install.** Phase 1 prompts you.

Everything else is automatic.

## Files

- **`setup.sh`** — the wizard. Run this.
- **`Brewfile`** — declarative list of every package. Edit here to add/remove apps.
- **`README.md`** — this file.

## Notes & gotchas

- **Third-party tap trust:** since Homebrew 6.0 (June 2026) untrusted taps fail
  the bundle. The `Brewfile` marks the `claude-usage` tap `trusted: true`, so you
  do **not** need to run `brew trust --cask ...` by hand anymore.
- **Logitech:** the old manual installer download/patch is gone — replaced by the
  official `logi-options+` cask in the `Brewfile`.
- **claude-usage-tracker:** installs anytime, but only shows data after you've
  actually used Claude for a bit.
- **`gfxcardstatus`** is an Intel-only GPU switcher; it's idle/harmless on Apple
  Silicon.
- **MCP permissions:** the first time each Apple MCP runs, macOS prompts to allow
  `node` (and `claude`) to control that app — just click **Allow**. Phase 6 opens
  the Automation pane so you can review/pre-authorize.
- **claude.ai connectors** (Vercel, Gmail, Google Drive, etc.) aren't in this
  script. They belong to your claude.ai account and load automatically once the
  Claude Code CLI is logged in with that account.
- **DigitalOcean MCP:** it's hosted by DigitalOcean and needs a one-time browser
  sign-in after setup. Run `claude`, type `/mcp`, and pick `digitalocean`. No API
  token is needed.

## Adding more apps or MCPs

- **App:** add a `brew "..."` or `cask "..."` line to the `Brewfile`.
- **Local MCP:** add an `add_mcp <name> npx <package>` line in Phase 5 of `setup.sh`.
- **Hosted MCP:** add an `add_http_mcp <name> <url>` line in the same place.