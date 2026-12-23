# Run in a separate Windows PowerShell session. No Appx operations reach Windows.
$ErrorActionPreference = 'Stop'
$tool = Join-Path $PSScriptRoot '..\skills\skydive-windows-fix\scripts\Repair-Skydive.ps1'
$root = [IO.Path]::GetPathRoot($env:SystemRoot)
$other = if ($root -eq 'D:\') { 'E:\' } else { 'D:\' }
$package = 'OpenAI.Codex_1.0.0.0_x64__2p2nqsd0c76g0'
$fixture = @{ moves = 0; layout = "Linked"; launches = 0 }

function Get-AppxPackage($Name, $Volume) {
    if ($fixture.layout -eq 'Missing') { return }
    $drive = if ($fixture.layout -eq 'System') { $root } else { $other }
    if ($Volume -and $Volume -ne $drive) { return }
    [pscustomobject]@{
        Status = 'Ok'
        PackageFamilyName = 'OpenAI.Codex_2p2nqsd0c76g0'
        PackageFullName = $package
        InstallLocation = $root + "WindowsApps\$package"
    }
}
function Get-Item($LiteralPath,[switch]$Force) {
    $linked = $fixture.layout -ne 'System'
    $leaf = if ($fixture.layout -eq 'Mismatch') { 'different' } else { $package }
    [pscustomobject]@{
        FullName = $LiteralPath
        Attributes = if ($linked) { [IO.FileAttributes]::ReparsePoint } else { [IO.FileAttributes]::Directory }
        Target = $other + "WindowsApps\$leaf"
        LinkType = 'Junction'
    }
}
function Test-Path($LiteralPath,$PathType) { return $true }
function Move-AppxPackage($Package,$Volume,$Confirm,$ErrorAction) {
    if ($Volume -ne $root -or $Package -ne 'OpenAI.Codex_1.0.0.0_x64__2p2nqsd0c76g0') { throw "Wrong move target $Package $Volume ($root)" }
    $fixture.moves++
    $fixture.layout = 'System'
}
function Start-Process($FilePath,$ArgumentList) { $fixture.launches++ }
function Start-Sleep($Seconds) {}
function Get-Process($Name, $ErrorAction) {
    $p = [pscustomobject]@{ MainWindowHandle=11; MainWindowTitle='Skydive'; Path=$null; Responding=$true; HasExited=$false; Id=22 }
    Add-Member -InputObject $p -MemberType ScriptMethod -Name Refresh -Value {}
    $p
}
function Assert-Case($ok,$message) { if (!$ok) { throw $message }; Write-Output "PASS $message" }
$fixture.layout = 'Linked'
Assert-Case ((& $tool).Layout -eq 'CrossVolumeJunction' -and !$fixture.moves) 'Read-only diagnosis'
& $tool -Action Move -WhatIf | Out-Null
Assert-Case (!$fixture.moves) 'Preview leaves package untouched'
foreach ($case in 'Mismatch','Missing') {
    $fixture.layout = $case
    $refused = $false
    try { & $tool -Action Move -Confirm:$false | Out-Null } catch { $refused = $true }
    Assert-Case ($refused -and !$fixture.moves) "Reject $case"
}
$fixture.layout = 'Linked'
& $tool -Action Move -Confirm:$false | Out-Null
& $tool -Action Move -Confirm:$false | Out-Null
Assert-Case ($fixture.moves -eq 1 -and (& $tool).Layout -eq 'SystemVolume') 'Only one move and verify destination'
& $tool -Action Verify | Out-Null
Assert-Case (!$fixture.launches) 'Verify without Path or launcher'
& $tool -Action Launch -Confirm:$false | Out-Null
Assert-Case ($fixture.launches -eq 1) 'Launch only when requested'
