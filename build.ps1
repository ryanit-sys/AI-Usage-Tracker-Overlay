$ErrorActionPreference = "Stop"
cargo build --release --locked
if ($LASTEXITCODE) { throw "Cargo build failed" }
$target = if ($env:CARGO_TARGET_DIR) {$env:CARGO_TARGET_DIR} else {"target"}
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 /target:winexe /win32icon:src\hud.ico /nowarn:0649 /platform:x64 /optimize+ /r:System.Web.Extensions.dll "/out:$target\release\OverlayUI.exe" src\Overlay.cs
if ($LASTEXITCODE) { throw "UI build failed" }
