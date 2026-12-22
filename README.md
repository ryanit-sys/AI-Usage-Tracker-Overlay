# AI Usage Tracker Overlay

A click-through Windows 11 HUD for Codex, Claude Code and Google Antigravity. Track both five-hour and seven-day limits without switching windows.

[Website & setup guide](https://ryanit-sys.github.io/AI-Usage-Tracker-Overlay/) · [Download v0.3.19 for Windows x64](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases/download/v0.3.19/AIUsageTrackerOverlay-Windows-x64.zip) · [All releases](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases)

## Try the interactive Quota Glow preview

[![Click the HUD preview to open the interactive Quota Glow demo](docs/images/hud-v0.3.14.png)](https://ryanit-sys.github.io/AI-Usage-Tracker-Overlay/#demo)

This screenshot uses sample data. Open the [interactive website preview](https://ryanit-sys.github.io/AI-Usage-Tracker-Overlay/#demo) to start or pause the glow, select green, amber or red thresholds, and switch between remaining and used values. The README uses a static screenshot; no video or GIF is embedded.

The HUD shows reset countdowns for both the five-hour and seven-day limits.

**New in v0.3.19** — The HUD now has a transparent background option and rounded edges without a static outline. Mouse clicks pass through to the window underneath. To upgrade from an older release, disable startup, exit from the tray, replace both executables together and reopen OverlayUI.exe. Re-enable startup if desired.

**Automatic exit** — The HUD exits about 6–9 seconds after the last supported AI app closes. An open settings menu delays exit until you dismiss it. This applies even when **Open apps only** is off.

**Settings → Start when an AI app opens** is off by default. Enabling it registers a per-user Windows scheduled task. While you are signed in, Windows checks once a minute and starts the HUD if a supported AI app is running. When idle, the check exits immediately. The old Startup shortcut migrates on launch from the same folder. Disable this option before moving or uninstalling the app.

**Exit** pauses automatic relaunch for currently detected providers until a check sees them close or a different provider opens. Run OverlayUI.exe to reopen immediately.

**Appearance → Reset on HUD** lets you select countdown, local time or off.

The animated border follows the lowest remaining quota on the HUD. It glows green above 40%, amber above 20% through 40%, and red at 20% or less. Open Appearance → Quota glow to turn it on or off. Preview glow cycles through all three colors in 20 seconds.

Open apps only is enabled by default. The HUD checks for running apps every three seconds. Choose **AI visibility** to exclude individual providers. Turn off **Open apps only** to see available data after closing one app while another supported app remains open.

The app also supports Vietnamese. Press **Ctrl+Alt+U**, then choose **Settings → Language → Tiếng Việt**.

## Getting started

1. Exit any older instance from its tray menu. Extract the unsigned ZIP into a dedicated folder. Keep both executables together and run **OverlayUI.exe**. The overlay can launch a neighboring agy.exe automatically. Only place an authentic Google CLI there.
2. Click the overlay icon in the Windows notification area. Check hidden icons if needed.
3. Choose **Monitor** and **HUD position**. Under **Appearance**, select Used or Remaining. Enable **Settings → Hide near pointer** to clear the area under your mouse.

Press **Ctrl+Alt+U** or run the executable again to open settings. The HUD hides providers without current limits. If no provider is active, the tray menu stays available.

Bars always show remaining quota. Green means more than 40% left, amber means over 20% through 40%, and red means 20% or less.

Turn on **Appearance → Transparent background** to hide the panel and blur while keeping text, quota bars and optional Glow visible. Turn off **Settings → Hide near pointer** if you want the HUD to stay visible while you click through it. Try the **Transparent background** checkbox in the [web demo](https://ryanit-sys.github.io/AI-Usage-Tracker-Overlay/#demo).

Moving **Backdrop blur** restores the panel. The backdrop slider adjusts Windows blur, acrylic and tint. Zero disables native blur. The percentage is a visual strength setting.

Drag **Font size** to resize the card live. Reset restores size 11. Preferences persist between sessions.

## Customize the overlay

Click the tray icon or press **Ctrl+Alt+U**. Click outside the menu, press **Esc**, or click the icon again to close it without changing a setting.

| Menu | What it does |
| --- | --- |
| Monitor → Follow ChatGPT / Codex | Follows the desktop window by default. |
| Monitor → Display 1, Display 2, … | Pins the HUD to one display. If disconnected, the primary display takes over. |
| HUD position | Moves the same HUD to the selected corner. Older settings with multiple corners keep the last valid entry. |
| Appearance | Controls background transparency, blur, font size, quota mode, glow and reset times. |

## Setup and privacy

Codex uses the signed-in CLI through account/rateLimits/read every minute and on Refresh. The HUD checks the auth.json modification time once a second and discards pending results after changes. The CLI can contact OpenAI. Without the CLI, the HUD can use recent session logs newer than the sign-in file. Accounts sharing logs cannot always be distinguished.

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

The overlay checks local data every minute. Preferences live in %LOCALAPPDATA%/AIUsageTrackerOverlay.json. Claude and Antigravity quota caches are ~/.quotaview-claude.json and ~/.ai-overlay-antigravity.json. To uninstall, disable automatic startup, remove the Claude hook, exit and remove the caches, shortcuts and both executables.

## Build

Run **.\\build.ps1** from PowerShell with Rust and the .NET Framework 4.x compiler on Windows. Keep both executables in target/release together.


OverlayUI.exe is compiled from src/Overlay.cs. The release reuses the verified AIUsageTrackerOverlay.exe helper from v0.3.16. Its original preview source was unavailable, so rebuilding the Rust helper locally can produce a different binary.

## Windows executable SHA-256

AIUsageTrackerOverlay.exe — 3C4790D4A4E0A8C6EE92DC09F0B18B4E09E05FF38D8227BE394546EC82047A69

OverlayUI.exe — 3DEEAA5B1F5C9FB5B5CBBD0F08F871DD272CB31D8473670335B592AE1D8681D1

## Community

[Report a bug](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/issues/new?template=bug_report.md) · [Request a feature](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/issues/new?template=feature_request.md) · [Contribute a change](CONTRIBUTING.md)

Please remove personal information from screenshots. Never post raw session logs or credentials.

## License

[MIT](LICENSE) © 2026 ryanit-sys
