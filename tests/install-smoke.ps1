$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$repositoryRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$fixture = Join-Path $repositoryRoot ('build\install smoke 中文-' + [guid]::NewGuid().ToString('N'))
$utf8 = New-Object Text.UTF8Encoding($true)
New-Item -ItemType Directory -Path (Join-Path $fixture 'bin'), (Join-Path $fixture 'mods') -Force | Out-Null
[IO.File]::WriteAllBytes((Join-Path $fixture 'bin\larp.exe'), [byte[]]@())
[IO.File]::WriteAllBytes((Join-Path $fixture 'mods\GTA6Assistant.dll'), [byte[]]@())
$checks = New-Object 'Collections.Generic.List[string]'
function Assert-Check([bool]$Condition, [string]$Name) {
    if (-not $Condition) { throw "FAIL: $Name" }
    $checks.Add($Name)
}

# A minimal launcher reproduces the upstream ordering without starting a game.
$fakeLauncher = @'
param([switch]$Intro, [switch]$SeriesS)
$ErrorActionPreference = 'Stop'
$bin = $PSScriptRoot
$here = Split-Path -Parent $bin
Get-ChildItem env:LARP_* | ForEach-Object { Remove-Item -LiteralPath ('env:' + $_.Name) }
. (Join-Path $here 'user.ps1')
[pscustomobject]@{
    no_mods = $env:LARP_NO_MODS
    assistant = $env:GTA6_WITH_ASSISTANT
    language = $env:LARP_LANGUAGE
    preserved = $env:FIXTURE_PRESERVED
    streamline = $env:LARP_STREAMLINE_DIR
    intro = [bool]$Intro
    series_s = [bool]$SeriesS
} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $here 'fixture-state.json') -Encoding UTF8
exit 0
'@
[IO.File]::WriteAllText((Join-Path $fixture 'bin\launch.ps1'), $fakeLauncher, $utf8)
$assistantMode = 'if ($env:GTA6_WITH_ASSISTANT -eq ''1'') { $env:LARP_NO_MODS = ''0'' } else { $env:LARP_NO_MODS = ''1'' }'
[IO.File]::WriteAllText((Join-Path $fixture 'assistant-mode.ps1'), $assistantMode, $utf8)
$originalUser = '# My existing configuration' + "`r`n" + '$env:FIXTURE_PRESERVED = ''kept''' + "`r`n" + '. (Join-Path $PSScriptRoot ''assistant-mode.ps1'')' + "`r`n"
[IO.File]::WriteAllText((Join-Path $fixture 'user.ps1'), $originalUser, $utf8)
[IO.File]::WriteAllText((Join-Path $fixture 'controls.ini'), 'original controls', $utf8)
[IO.File]::WriteAllText((Join-Path $fixture 'options.ini'), 'frame_rate = 60', $utf8)
$originalUserHash = (Get-FileHash -LiteralPath (Join-Path $fixture 'user.ps1')).Hash

function Install-Fixture([string[]]$Extra = @()) {
    $output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repositoryRoot 'install.ps1') -LarpRoot $fixture @Extra 2>&1
    if ($LASTEXITCODE -ne 0) { throw ($output -join "`n") }
    return ($output -join "`n")
}
$null = Install-Fixture
$backups = @(Get-ChildItem -LiteralPath (Join-Path $fixture 'enhancement-backups') -Directory)
Assert-Check ($backups.Count -eq 1) 'first installation creates one backup'
Assert-Check ((Get-FileHash -LiteralPath (Join-Path $backups[0].FullName 'user.ps1')).Hash -eq $originalUserHash) 'backup preserves exact original user script bytes'
$installedUser = [IO.File]::ReadAllText((Join-Path $fixture 'user.ps1'))
Assert-Check ($installedUser.StartsWith($originalUser)) 'existing user script is retained'
Assert-Check ($installedUser.Contains('assistant-mode.ps1')) 'existing assistant include is retained'
Assert-Check ((Get-FileHash -LiteralPath (Join-Path $fixture 'controls.ini')).Hash -eq (Get-FileHash -LiteralPath (Join-Path $repositoryRoot 'config\controls.ini')).Hash) 'selected keyboard preset is installed'
$manifest = Get-Content -LiteralPath (Join-Path $backups[0].FullName 'manifest.json') -Raw | ConvertFrom-Json
Assert-Check (@($manifest | Where-Object { $_.path -eq 'GTA6.cmd' -and -not $_.existed }).Count -eq 1) 'backup manifest distinguishes newly created files'
$repeat = Install-Fixture
Assert-Check ($repeat -match 'unchanged') 'second installation is a no-op'
Assert-Check (@(Get-ChildItem -LiteralPath (Join-Path $fixture 'enhancement-backups') -Directory).Count -eq 1) 'second installation does not create redundant backups'
Assert-Check ([regex]::Matches([IO.File]::ReadAllText((Join-Path $fixture 'user.ps1')), '(?m)^# BEGIN larp-enhanced\r?$').Count -eq 1) 'managed include is present once'

function Run-Entry([string]$Name, [string]$Arguments = '') {
    $command = '"' + (Join-Path $fixture $Name) + '" ' + $Arguments
    $output = & cmd.exe /d /c $command 2>&1
    if ($LASTEXITCODE -ne 0) { throw ($output -join "`n") }
    return Get-Content -LiteralPath (Join-Path $fixture 'fixture-state.json') -Raw | ConvertFrom-Json
}
$previousAssistant = $env:GTA6_WITH_ASSISTANT
$previousMods = $env:LARP_NO_MODS
try {
    $env:GTA6_WITH_ASSISTANT = '1'
    $env:LARP_NO_MODS = '0'
    $normal = Run-Entry 'GTA6.cmd' '-Intro -SeriesS'
    Assert-Check ($normal.no_mods -eq '1' -and -not $normal.assistant) 'normal entry clears inherited assistant mode and disables mods'
    Assert-Check ($normal.intro -and $normal.series_s) 'entry forwards supported upstream switches'
    Assert-Check ($normal.preserved -eq 'kept' -and $normal.language -eq 'zh-CN') 'existing settings and preset both execute'
    Assert-Check ($normal.streamline -eq (Join-Path $fixture 'bin\streamline')) 'graphics path follows the selected Larp installation'
    Assert-Check ($env:GTA6_WITH_ASSISTANT -eq '1') 'normal entry does not modify its caller environment'
    $env:LARP_NO_MODS = '1'
    $enabled = Run-Entry 'GTA6助手.cmd'
    Assert-Check ($enabled.no_mods -eq '0' -and $enabled.assistant -eq '1') 'assistant entry enables mods after upstream environment reset'
    $normalAgain = Run-Entry 'GTA6.cmd'
    Assert-Check ($normalAgain.no_mods -eq '1') 'returning to normal mode disables mods again'
    # Simulate the assistant installer being run after this package.
    [IO.File]::AppendAllText((Join-Path $fixture 'user.ps1'), ". (Join-Path `$PSScriptRoot 'assistant-mode.ps1')`r`n", $utf8)
    $normalAfter = Run-Entry 'GTA6.cmd'
    $enabledAfter = Run-Entry 'GTA6助手.cmd'
    Assert-Check ($normalAfter.no_mods -eq '1' -and $enabledAfter.no_mods -eq '0') 'assistant include works before or after the preset include'
} finally {
    $env:GTA6_WITH_ASSISTANT = $previousAssistant
    $env:LARP_NO_MODS = $previousMods
}

[IO.File]::WriteAllText((Join-Path $fixture 'controls.ini'), 'my later controls', $utf8)
[IO.File]::WriteAllText((Join-Path $fixture 'options.ini'), 'frame_rate = 40', $utf8)
$null = Install-Fixture -Extra @('-KeepControls', '-KeepOptions')
Assert-Check ([IO.File]::ReadAllText((Join-Path $fixture 'controls.ini')) -eq 'my later controls') 'KeepControls retains user changes'
Assert-Check ([IO.File]::ReadAllText((Join-Path $fixture 'options.ini')) -eq 'frame_rate = 40') 'KeepOptions retains user changes'
Assert-Check ([IO.File]::ReadAllText((Join-Path $fixture 'bin\launch.ps1')) -eq $fakeLauncher) 'upstream launcher is not modified'

$report = [pscustomobject]@{
    passed = $checks.Count
    checks = @($checks)
    powershell = $PSVersionTable.PSVersion.ToString()
    game_started = $false
}
[IO.File]::WriteAllText((Join-Path $repositoryRoot 'build\install-smoke-result.json'), ($report | ConvertTo-Json -Depth 3), $utf8)
Write-Output "PASS: $($checks.Count) installation and launch checks. No game was started."
