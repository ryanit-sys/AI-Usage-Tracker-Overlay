# AI Usage Tracker Overlay

A click-through Windows 11 HUD for Codex and Claude Code. Track both five-hour and seven-day limits without switching windows.

[Download v0.3.0 for Windows x64](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases/download/v0.3.0/AIUsageTrackerOverlay.exe) · [All releases](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases)

**New in v0.3.0** — Compact text HUD, independent corners and pointer avoidance.

## Getting started

1. Exit any older instance from its tray menu. Run the unsigned executable.
2. Right-click the information icon in the Windows notification area. Check hidden icons if needed.
3. Choose Used or Remaining, select one or more corners and enable Hide near pointer to clear the area under your mouse.

## Setup and privacy

Codex reads the last 2 MiB of each of the 12 newest JSONL files in CODEX_HOME/sessions (default ~/.codex/sessions). Snapshots can lag behind account activity. Accounts sharing a folder are not separated.

For Claude Code, merge this example into ~/.claude/settings.json. Adjust the executable path. Preserve other settings and integrate with any existing status line.

~~~json
{
  "statusLine": {
    "type": "command",
    "command": "\"C:/Apps/AIUsageTrackerOverlay.exe\" --claude"
  }
}
~~~

Restart Claude Code and use it until its [status line](https://code.claude.com/docs/en/statusline) receives rate_limits. Claude Desktop alone does not populate this widget.

AIUsageTrackerOverlay checks local data every minute without network requests. Preferences live in %LOCALAPPDATA%/AIUsageTrackerOverlay.json and Claude percentages and timestamps in ~/.quotaview-claude.json. Remove the hook, exit and delete those files and the executable to uninstall.

## Build

Run **cargo build --release --locked** with stable Rust on Windows. Launch target/release/AIUsageTrackerOverlay.exe. The executable embeds a WPF interface hosted by Windows PowerShell 5.1 with Add-Type.


## Windows executable SHA-256

C0915C9CBE584108A7FDB5740286CB4E1D9EE00302A5FB70F4D56EA6F2A900E7
