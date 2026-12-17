# AI Usage Tracker Overlay

A click-through Windows 11 HUD for Codex, Claude Code and Google Antigravity. Track both five-hour and seven-day limits without switching windows.

[Website & setup guide](https://ryanit-sys.github.io/AI-Usage-Tracker-Overlay/) · [Download v0.3.14 for Windows x64](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases/download/v0.3.14/AIUsageTrackerOverlay-Windows-x64.zip) · [All releases](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases)

**Optional Windows test build** — [v0.3.15-test.1](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/releases/tag/v0.3.15-test.1) fixes a blank HUD when the experimental build looks for Codex on .NET Framework. Extract both files to a separate permanent folder. Disable startup in the old copy, exit it, then launch the new OverlayUI.exe and re-enable startup if desired. Both builds share settings.

The preview uses the experimental v0.3.14 binaries. Its original experimental source is unavailable here. [Fix-TestHud.ps1](tools/Fix-TestHud.ps1) reproduces the UI fix from the original test executable with Mono.Cecil 0.11.6. Building main produces the stable code line.

## Try the interactive Quota Glow preview

[![Click the HUD preview to open the interactive Quota Glow demo](docs/images/hud-v0.3.14.png)](https://ryanit-sys.github.io/AI-Usage-Tracker-Overlay/#demo)

This screenshot uses sample data. Open the [interactive website preview](https://ryanit-sys.github.io/AI-Usage-Tracker-Overlay/#demo) to start or pause the glow, select green, amber or red thresholds, and switch between remaining and used values. The README uses a static screenshot; no video or GIF is embedded.

The HUD shows reset countdowns for both the five-hour and seven-day limits.

**New in v0.3.14** — Faster Codex account refresh, a compiled Windows UI, smooth glow, reset countdowns and optional startup.

**Settings → Start when an AI app opens** is off by default. When enabled, a per-user Startup shortcut launches a background watcher at Windows sign-in. It waits for a supported desktop app or CLI. Exit closes the HUD and leaves a watcher waiting for the next detected app opening. Disable this option before exiting to stop completely. To create a desktop shortcut or pin the HUD to your taskbar, use OverlayUI.exe.

**Appearance → Reset on HUD** lets you select countdown, local time or off.

The animated border follows the lowest remaining quota on the HUD. It glows green above 40%, amber above 20% through 40%, and red at 20% or less. Open Appearance → Quota glow to turn it on or off. Preview glow cycles through all three colors in 20 seconds.

Open apps only is enabled by default. The HUD checks for running apps every three seconds. Choose **AI visibility** to exclude individual providers. Turn off **Open apps only** to see available data even after closing an app.

The app also supports Vietnamese. Press **Ctrl+Alt+U**, then choose **Settings → Language → Tiếng Việt**.

## Getting started

1. Exit any older instance from its tray menu. Extract the unsigned ZIP into a dedicated folder. Keep both executables together and run **OverlayUI.exe**. The overlay can launch a neighboring agy.exe automatically. Only place an authentic Google CLI there.
2. Right-click the information icon in the Windows notification area. Check hidden icons if needed.
3. Under Appearance, choose Used or Remaining, select one or more corners and enable Hide near pointer to clear the area under your mouse.

Press **Ctrl+Alt+U** or run the executable again to open settings. The HUD hides providers without current limits. If no provider is active, the tray menu stays available.

Bars always show remaining quota. Green means more than 40% left, amber means over 20% through 40%, and red means 20% or less.

The backdrop slider adjusts Windows blur, acrylic and tint. Zero disables native blur. The percentage is a visual strength setting.

Drag **Font size** to resize the card live. Reset restores size 11. Preferences persist between sessions.

## Customize the overlay

Press **Ctrl+Alt+U** to open this menu at the pointer. Open **Appearance** and drag the sliders to preview changes, or choose **Corners** to show the HUD in one or more locations.

<img src="docs/images/settings.png" width="255" alt="English tray menu with backdrop blur, font size, corner and pointer controls">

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


## Windows executable SHA-256

AIUsageTrackerOverlay.exe — D1B376558020BF3FA0D629F6E18E73DF7B5300DA4DD8E4BE16EAAE57A8B4AE4E

OverlayUI.exe — AC6CDFC3B1EE08C1C497D687B0AAC808E09AD64831E8732E373792F02F2DBAAC

## Community

[Report a bug](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/issues/new?template=bug_report.md) · [Request a feature](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/issues/new?template=feature_request.md) · [Contribute a change](CONTRIBUTING.md)

Please remove personal information from screenshots. Never post raw session logs or credentials.

## License

[MIT](LICENSE) © 2026 ryanit-sys
