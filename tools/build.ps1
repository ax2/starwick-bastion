param(
    [Parameter(Mandatory=$true)] [string] $Godot,
    [Parameter(Mandatory=$true)] [ValidatePattern('^[a-zA-Z0-9._-]+$')] [string] $Stage,
    [switch] $Android
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$game = Join-Path $root 'game'
$build = Join-Path $root "builds/$Stage"
function Invoke-StarwickEngine {
    $hasError = $false
    $verified = $false
    $isTest = ($args -contains '--script') -and !($args -contains '--check-only')
    # A failed script may stop its coroutine before the SceneTree can quit.
    if ($isTest) { $args += @('--quit-after', '3600') }
    & $Godot --headless --path $game @args 2>&1 | ForEach-Object {
        $line = [string] $_
        if ($line -match 'ERROR:|Parse Error:|Compile Error:') { $hasError = $true }
        if ($line -match '^[A-Z]+ [1-9][0-9]* checks, 0 failures$') { $verified = $true }
        Write-Output $line
    }
    if ($LASTEXITCODE -ne 0 -or $hasError) { throw "Godot reported an error (exit $LASTEXITCODE)" }
    if ($isTest -and !$verified) { throw "A test suite did not report a successful result" }
}
if ($Stage -in '.', '..') { throw 'Expected a stage name' }
$version = (Select-String -LiteralPath "$game/project.godot" -Pattern '^config/version="([^"]+)"$').Matches.Groups[1].Value
$apkVersion = (Select-String -LiteralPath "$game/export_presets.cfg" -Pattern '^version/name="([^"]+)"$').Matches.Groups[1].Value
$apkCode = (Select-String -LiteralPath "$game/export_presets.cfg" -Pattern '^version/code=(\d+)$').Matches.Groups[1].Value
if (!$version -or $version -ne $apkVersion -or ($version -match '^0\.(\d+)\.0$' -and $Matches[1] -ne $apkCode)) {
    throw "Android version $apkVersion ($apkCode) differs from project $version"
}
Invoke-StarwickEngine --import
Invoke-StarwickEngine --check-only --script res://main.gd
Invoke-StarwickEngine --script res://tests/rules.gd
Invoke-StarwickEngine --script res://tests/controls.gd
Invoke-StarwickEngine --script res://tests/storage.gd
Invoke-StarwickEngine --script res://tests/trials.gd
Invoke-StarwickEngine --script res://tests/checkpoint.gd
Invoke-StarwickEngine --script res://tests/voyage.gd
Invoke-StarwickEngine --script res://tests/stars.gd
Invoke-StarwickEngine --script res://tests/sunspire.gd
Invoke-StarwickEngine --script res://tests/lineup.gd
Invoke-StarwickEngine --script res://tests/defense.gd
Invoke-StarwickEngine --script res://tests/oaths.gd
Invoke-StarwickEngine --script res://tests/engravings.gd
Invoke-StarwickEngine --script res://tests/links.gd
Invoke-StarwickEngine --script res://tests/gallery.gd
Invoke-StarwickEngine --script res://tests/rampart.gd
Invoke-StarwickEngine --script res://tests/presentation.gd
Invoke-StarwickEngine --script res://tests/ambush.gd
Invoke-StarwickEngine --script res://tests/deployment.gd
Invoke-StarwickEngine --script res://tests/dispatch.gd
Invoke-StarwickEngine --script res://tests/construction.gd
Invoke-StarwickEngine --script res://tests/stretch.gd
Invoke-StarwickEngine --script res://tests/opening.gd
Invoke-StarwickEngine --script res://tests/relief.gd
Invoke-StarwickEngine --script res://tests/sight.gd
Invoke-StarwickEngine --script res://tests/viewport.gd
Invoke-StarwickEngine --script res://tests/tray.gd
Invoke-StarwickEngine --script res://tests/drill.gd
Invoke-StarwickEngine --script res://tests/stroke.gd
Invoke-StarwickEngine --script res://tests/plans.gd
$win = Join-Path $build 'Windows'
New-Item -Path $win -ItemType Directory -Force | Out-Null
Invoke-StarwickEngine --export-release Windows "$win/StarwickBastion.exe"
$metadata = [Diagnostics.FileVersionInfo]::GetVersionInfo("$win/StarwickBastion.exe")
if (!$version -or $metadata.ProductVersion -ne "$version.0" -or $metadata.FileVersion -ne "$version.0" -or $metadata.ProductName -ne 'Starwick Bastion') {
    throw "Windows application metadata does not match project $version"
}
Copy-Item -LiteralPath "$root/LICENSE" -Destination "$win/LICENSE.txt"
Copy-Item -Path "$game/credits/*.txt" -Destination $win
if ($Android) {
    New-Item -Path "$build/Android" -ItemType Directory -Force | Out-Null
    Invoke-StarwickEngine --export-debug Android "$build/Android/StarwickBastion.apk"
}
Get-ChildItem -LiteralPath $build -Recurse -File | Select-Object Name,Length
