# QuotaView

A click-through Windows 11 overlay for Codex and Claude Code.

[Download Windows x64 v0.2.0](https://github.com/ryanit-sys/QuotaView/raw/refs/heads/main/bin/QuotaView.exe)

Run the unsigned executable. Right-click the tray information icon to switch between **Remaining** (default) and **Used**, toggle **Glass blur**, select a corner, refresh, hide or exit. The menu shows local snapshot and reset times. Windows composition support determines blur availability.

The five-hour and seven-day bars show the selected percentage. Colors always track consumption. Green means below 60%, amber starts at 60%, and red starts at 80%. A dash means expired or missing data.

## Setup and privacy

Codex reads the last 2 MiB of each of the 12 newest JSONL files in CODEX_HOME/sessions (default ~/.codex/sessions). Snapshots can lag behind account activity. Accounts sharing a folder are not separated.

For Claude Code, merge this example into ~/.claude/settings.json. Adjust the executable path. Preserve other settings and integrate with any existing status line.

~~~json
{
  "statusLine": {
    "type": "command",
    "command": "\"C:/Apps/QuotaView.exe\" --claude"
  }
}
~~~

Restart Claude Code and use it until its [status line](https://code.claude.com/docs/en/statusline) receives rate_limits. Claude Desktop alone does not populate this widget.

QuotaView checks local data every minute without network requests. Preferences live in %LOCALAPPDATA%/QuotaView.json and Claude percentages and timestamps in ~/.quotaview-claude.json. Remove the hook, exit and delete those files and the executable to uninstall.

## Build

Run **cargo build --release --locked** with stable Rust on Windows. Launch target/release/QuotaView.exe. The executable embeds a WPF interface hosted by Windows PowerShell 5.1 with Add-Type.

## Windows executable SHA-256
1ACFF58B6097F03D9CF1533371ACCD908C29FAE625F59401255991E2FB8694AA
