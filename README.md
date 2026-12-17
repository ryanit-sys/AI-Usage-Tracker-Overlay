# AI Usage Tracker Overlay

A click-through Windows 11 HUD for Codex, Claude Code and Google Antigravity. Track both five-hour and seven-day limits without switching windows.

[Website & setup guide](https://ryanit-sys.github.io/AI-Usage-Tracker-Overlay/) · [Download v0.3.10 for Windows x64](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases/download/v0.3.10/AIUsageTrackerOverlay.exe) · [All releases](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases)

<p align="center">
  <img src="docs/images/remaining.png" width="48%" alt="Remaining quota for Codex and Claude across five hours and seven days">
  <img src="docs/images/used.png" width="48%" alt="Used percentages with the same remaining quota bars">
</p>

*The same sample data in Remaining and Used modes. The colored bars always show how much quota is left.*

**New in v0.3.10** — The animated border follows the lowest remaining quota on the HUD. It glows green above 40%, amber above 20% through 40%, and red at 20% or less. Open Appearance → Quota glow to turn it on or off. Preview glow cycles through all three colors in 20 seconds.

Viền sáng chạy theo hạn mức còn lại thấp nhất trên HUD. Viền xanh ngọc khi còn trên 40%, vàng khi còn trên 20% đến 40% và đỏ khi còn 20% trở xuống. Chọn Giao diện → Viền sáng theo hạn mức để bật hoặc tắt. Chọn Xem thử viền sáng để xem cả ba màu trong 20 giây.

Open apps only is enabled by default. The HUD checks for running apps every three seconds. Choose **AI visibility** to exclude individual providers. Turn off **Open apps only** to see available data even after closing an app.

**Bật tiếng Việt** — Nhấn **Ctrl + Alt + U**, chọn **Settings → Language → Tiếng Việt**. Để đổi lại, chọn **Cài đặt → Ngôn ngữ → English**.

## Getting started

1. Exit any older instance from its tray menu. Save the unsigned executable in a dedicated folder before running it. The overlay can launch a neighboring agy.exe automatically. Only place an authentic Google CLI there.
2. Right-click the information icon in the Windows notification area. Check hidden icons if needed.
3. Under Appearance, choose Used or Remaining, select one or more corners and enable Hide near pointer to clear the area under your mouse.

Press **Ctrl+Alt+U** or run the executable again to open settings. The HUD hides providers without current limits. If no provider is active, the tray menu stays available.

Bars always show remaining quota. Green means more than 40% left, amber means over 20% through 40%, and red means 20% or less.

The backdrop slider adjusts Windows blur, acrylic and tint. Zero disables native blur. The percentage is a visual strength setting.

Drag **Font size** to resize the card live. Reset restores size 11. Preferences persist between sessions.

## Customize the overlay

Press **Ctrl+Alt+U** to open this menu at the pointer. Open **Appearance** and drag the sliders to preview changes, or choose **Corners** to show the HUD in one or more locations.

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

### Google Antigravity

Install and sign in to the [official Google CLI](https://antigravity.google/docs/getting-started/). Verify that `agy usage --json` returns quota information. Place a trusted copy of agy.exe beside the overlay in its dedicated folder. The Google executable is not distributed in this release. The overlay calls it every five minutes when enabled and Antigravity is open. The CLI can contact Google. Use Refresh for an immediate check.

AG Gemini and AG C/GPT show separate Gemini and Claude/GPT model groups. Missing windows show a dash. A disabled or count-only bucket cannot supply a percentage. For CLI-only use, turn off Open apps only if your CLI is in the overlay folder.

### Local files

The overlay checks local data every minute. Preferences live in %LOCALAPPDATA%/AIUsageTrackerOverlay.json. Claude and Antigravity quota caches are ~/.quotaview-claude.json and ~/.ai-overlay-antigravity.json. To uninstall, remove the Claude hook, exit and remove these files and the overlay executable.

## Build

Run **cargo build --release --locked** with stable Rust on Windows. Launch target/release/AIUsageTrackerOverlay.exe. The executable embeds a WPF interface hosted by Windows PowerShell 5.1 with Add-Type.


## Windows executable SHA-256

8921C39028FA42FDBB1EC4181DE76073E5296CA21E5C6534943C4D5B064DCC0E

## Community

[Report a bug](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/issues/new?template=bug_report.md) · [Request a feature](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/issues/new?template=feature_request.md) · [Contribute a change](CONTRIBUTING.md)

Please remove personal information from screenshots. Never post raw session logs or credentials.

## License

[MIT](LICENSE) © 2026 ryanit-sys