# Larp configuration preset for i7-14700KF / RTX 5070 Ti / 1440p.
# Loaded by the upstream launcher through user.ps1 after it clears LARP_*.
$env:LARP_LANGUAGE = 'zh-CN'
$env:LARP_STREAMLINE_DIR = Join-Path $PSScriptRoot 'bin\streamline'
$env:LARP_FG_BACKEND = 'streamline'
$env:LARP_PIPELINE_WAIT_MS = '8'
$env:LARP_DSTORAGE_STAGING_MB = '128'

if ($env:GTA6_WITH_ASSISTANT -eq '1') {
    $env:LARP_NO_MODS = '0'
    Write-Host 'mode: assistant enabled (uses the upstream Larp mod loader)'
} else {
    $env:LARP_NO_MODS = '1'
    Write-Host 'mode: normal (Larp mods disabled)'
}
