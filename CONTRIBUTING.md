# Contributing to AI Usage Tracker Overlay

[Open an issue](https://github.com/ryanit-sys/AI-Usage-Tracker-Overlay/issues/new/choose) to report a bug or propose a feature. Search existing issues first. Add examples to an existing discussion when possible.

Please use synthetic percentages and redact screenshots. Never share credentials, local paths, conversation text or raw Codex and Claude logs.

## Pull requests

1. Fork the project and create a branch from main.
2. Make a focused change in src/main.rs or src/ui.ps1. Update the README if controls or setup change.
3. Run `cargo build --release --locked` on Windows 11. Exit the previous instance before launching `target/release/AIUsageTrackerOverlay.exe`.
4. Check the affected behavior. For HUD changes, try both display modes, font sizes 9 and 18, pointer avoidance and all four corners. Confirm Ctrl+Alt+U still opens settings.
5. Open a pull request against main. Describe what changed, link related issues and list what you tested. Leave compiled binaries and personal settings out of the pull request.

Contributions are accepted under the project's MIT license.
