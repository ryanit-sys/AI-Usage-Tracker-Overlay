# AI Usage Tracker Overlay

A click-through Windows 11 HUD for Codex and Claude Code. Track both five-hour and seven-day limits without switching windows.

[Website & setup guide](https://ryanit-sys.github.io/AI-Usage-Tracker-Overlay/) · [Download v0.3.6 for Windows x64](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases/download/v0.3.6/AIUsageTrackerOverlay.exe) · [All releases](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases)

<p align="center">
  <img src="docs/images/remaining.png" width="48%" alt="Remaining quota for Codex and Claude across five hours and seven days">
  <img src="docs/images/used.png" width="48%" alt="Used percentages with the same remaining quota bars">
</p>

*The same sample data in Remaining and Used modes. The colored bars always show how much quota is left.*

**New in v0.3.6** — Switch between English and Vietnamese from the Language menu. Your choice is saved automatically.

**Bật tiếng Việt** — Nhấn **Ctrl + Alt + U**, chọn **Language → Tiếng Việt**. Để đổi lại, chọn **Ngôn ngữ → English**.

## Getting started

1. Exit any older instance from its tray menu. Run the unsigned executable.
2. Right-click the information icon in the Windows notification area. Check hidden icons if needed.
3. Choose Used or Remaining, select one or more corners and enable Hide near pointer to clear the area under your mouse.

Press **Ctrl+Alt+U** or run the executable again to open settings. The HUD hides providers without current limits. If no provider is active, the tray menu stays available.

Bars always show remaining quota. Green means more than 40% left, amber means over 20% through 40%, and red means 20% or less.

The backdrop slider adjusts Windows blur, acrylic and tint. Zero disables native blur. The percentage is a visual strength setting.

Drag **Font size** to resize the card live. Reset restores size 11. Preferences persist between sessions.

## Customize the overlay

Press **Ctrl+Alt+U** to open this menu at the pointer. Drag the sliders to preview changes, or choose **Corners** to show the HUD in one or more locations.

<img src="docs/images/settings.png" width="255" alt="Tray menu with backdrop blur, font size, corner and pointer controls"> <img src="docs/images/settings-vi.png" width="255" alt="Menu tùy chỉnh bằng tiếng Việt">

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

EA98BA86283631D46DE649D056FFC2025A244730085E8C1B3A69B1507FAB61C3

## Community

[Report a bug](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/issues/new?template=bug_report.md) · [Request a feature](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/issues/new?template=feature_request.md) · [Contribute a change](CONTRIBUTING.md)

Please remove personal information from screenshots. Never post raw session logs or credentials.

## License

[MIT](LICENSE) © 2026 ryanit-sys