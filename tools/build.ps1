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
    $isTest = $args -contains '--script'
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
Invoke-StarwickEngine --import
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
$win = Join-Path $build 'Windows'
New-Item -Path $win -ItemType Directory -Force | Out-Null
Invoke-StarwickEngine --export-release Windows "$win/StarwickBastion.exe"
Copy-Item -LiteralPath "$root/LICENSE" -Destination "$win/LICENSE.txt"
Copy-Item -Path "$game/credits/*.txt" -Destination $win
if ($Android) {
    New-Item -Path "$build/Android" -ItemType Directory -Force | Out-Null
    Invoke-StarwickEngine --export-debug Android "$build/Android/StarwickBastion.apk"
}
Get-ChildItem -LiteralPath $build -Recurse -File | Select-Object Name,Length
