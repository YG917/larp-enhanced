[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$LarpRoot,
    [switch]$KeepControls,
    [switch]$KeepOptions
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$destinationRoot = [IO.Path]::GetFullPath($LarpRoot).TrimEnd('\', '/')
if (-not (Test-Path -LiteralPath (Join-Path $destinationRoot 'bin\launch.ps1') -PathType Leaf) -or
    -not (Test-Path -LiteralPath (Join-Path $destinationRoot 'bin\larp.exe') -PathType Leaf)) {
    throw 'Select an existing Larp folder containing bin\launch.ps1 and bin\larp.exe.'
}

function Target-File([string]$Relative) {
    $result = [IO.Path]::GetFullPath((Join-Path $destinationRoot $Relative))
    if (-not $result.StartsWith(($destinationRoot + '\'), [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The installation path is outside the selected Larp folder.'
    }
    if (Test-Path -LiteralPath $result) {
        $item = Get-Item -LiteralPath $result -Force
        if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Expected a regular file: $Relative"
        }
    }
    return $result
}

function Hash-Bytes([byte[]]$Bytes) {
    $algorithm = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($algorithm.ComputeHash($Bytes))).Replace('-', '') }
    finally { $algorithm.Dispose() }
}

$utf8 = New-Object Text.UTF8Encoding($true)
$plan = New-Object 'Collections.Generic.List[object]'
function Add-File([string]$Relative, [byte[]]$Bytes) {
    $path = Target-File $Relative
    $exists = Test-Path -LiteralPath $path -PathType Leaf
    $oldBytes = if ($exists) { [IO.File]::ReadAllBytes($path) } else { $null }
    if ($exists -and (Hash-Bytes $oldBytes) -eq (Hash-Bytes $Bytes)) { return }
    $plan.Add([pscustomobject]@{
        relative = $Relative; path = $path; existed = $exists
        before = $oldBytes; after = $Bytes
    })
}

# Preserve the user's script; only append or replace our marked include.
$userPath = Target-File 'user.ps1'
$oldUser = if (Test-Path -LiteralPath $userPath) { [IO.File]::ReadAllText($userPath) } else { '' }
$start = '# BEGIN larp-enhanced'
$finish = '# END larp-enhanced'
$include = $start + "`r`n" + '. (Join-Path $PSScriptRoot ''larp-enhanced.ps1'')' + "`r`n" + $finish + "`r`n"
$startCount = [regex]::Matches($oldUser, '(?m)^# BEGIN larp-enhanced\r?$').Count
$finishCount = [regex]::Matches($oldUser, '(?m)^# END larp-enhanced\r?$').Count
if ($startCount -eq 0 -and $finishCount -eq 0) {
    $newUser = $oldUser + $(if ($oldUser -and -not $oldUser.EndsWith("`n")) { "`r`n" }) + $include
} elseif ($startCount -eq 1 -and $finishCount -eq 1) {
    $block = '(?ms)^# BEGIN larp-enhanced\r?\n.*?^# END larp-enhanced(?:\r?\n|$)'
    if (-not [regex]::IsMatch($oldUser, $block)) { throw 'The existing larp-enhanced include is malformed.' }
    $newUser = [regex]::Replace($oldUser, $block, [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $include })
} else { throw 'The existing larp-enhanced include is ambiguous; no files were changed.' }
$parseTokens = $null
$parseErrors = $null
$null = [System.Management.Automation.Language.Parser]::ParseInput($newUser, [ref]$parseTokens, [ref]$parseErrors)
if ($parseErrors.Count) { throw 'user.ps1 has syntax errors; fix the existing script before installing.' }

Add-File 'larp-enhanced.ps1' ([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'config\user.ps1')))
Add-File 'GTA6.cmd' ([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'launch\GTA6.cmd')))
Add-File 'GTA6助手.cmd' ([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'launch\GTA6助手.cmd')))
if (-not $KeepControls) { Add-File 'controls.ini' ([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'config\controls.ini'))) }
if (-not $KeepOptions) { Add-File 'options.ini' ([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'config\options.ini'))) }
Add-File 'user.ps1' ($utf8.GetPreamble() + $utf8.GetBytes($newUser))

if ($plan.Count -eq 0) {
    Write-Output 'Already installed; all selected files are unchanged.'
    return
}

# Complete the backups before replacing any configuration file.
$backupRoot = [IO.Path]::GetFullPath((Join-Path $destinationRoot 'enhancement-backups'))
if (Test-Path -LiteralPath $backupRoot) {
    $backupItem = Get-Item -LiteralPath $backupRoot -Force
    if (-not $backupItem.PSIsContainer -or ($backupItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'enhancement-backups must be a regular folder inside the selected Larp folder.'
    }
}
$backupPath = Join-Path $backupRoot ([DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffZ') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $backupPath | Out-Null
$manifest = @($plan | ForEach-Object {
    if ($_.existed) { [IO.File]::WriteAllBytes((Join-Path $backupPath $_.relative), $_.before) }
    [pscustomobject]@{
        path = $_.relative; existed = $_.existed
        before_sha256 = $(if ($_.existed) { Hash-Bytes $_.before } else { $null })
        installed_sha256 = Hash-Bytes $_.after
    }
})
[IO.File]::WriteAllText((Join-Path $backupPath 'manifest.json'), ($manifest | ConvertTo-Json -Depth 3), $utf8)
foreach ($change in $plan) {
    $existsNow = Test-Path -LiteralPath $change.path -PathType Leaf
    if ($existsNow -ne $change.existed -or
        ($existsNow -and (Hash-Bytes ([IO.File]::ReadAllBytes($change.path))) -ne (Hash-Bytes $change.before))) {
        throw 'A target file changed while preparing the installation. Backups were preserved; installation stopped.'
    }
}
foreach ($change in $plan) { [IO.File]::WriteAllBytes($change.path, $change.after) }
Write-Output "Installed $($plan.Count) files into $destinationRoot"
Write-Output "Previous files: $backupPath"
Write-Output 'Normal: GTA6.cmd. Assistant: GTA6助手.cmd (requires the separate assistant package).'
