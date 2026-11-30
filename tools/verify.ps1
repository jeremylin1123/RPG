param([string]$Godot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe')
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$previousEditor = $env:ENABLE_LEVEL_EDITOR
function Invoke-Checked([string[]]$GodotArguments) {
    & $Godot @GodotArguments
    if ($LASTEXITCODE -ne 0) { throw "Godot failed with exit code $LASTEXITCODE" }
}
try {
    Invoke-Checked @('--headless', '--editor', '--path', $projectRoot, '--import')
    $env:ENABLE_LEVEL_EDITOR = 'false'
    Invoke-Checked @('--headless', '--path', $projectRoot, '--quit')
    Invoke-Checked @('--headless', '--path', $projectRoot, '--script', 'res://tests/verify.gd')
    Invoke-Checked @('--headless', '--path', $projectRoot, '--script', 'res://tests/verify_slime_attack.gd')
    Invoke-Checked @('--headless', '--path', $projectRoot, '--script', 'res://tests/verify_combat.gd')
    $env:ENABLE_LEVEL_EDITOR = 'true'
    Invoke-Checked @('--headless', '--path', $projectRoot, '--script', 'res://tests/verify.gd')
} finally {
    $env:ENABLE_LEVEL_EDITOR = $previousEditor
}
