#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
param(
    [ValidateSet('Check','Move','Launch','Verify')]
    [string]$Action = 'Check'
)
$ErrorActionPreference = 'Stop'
$family = 'OpenAI.Codex_2p2nqsd0c76g0'
$systemRoot = [IO.Path]::GetPathRoot($env:SystemRoot)

function Get-SkydiveInstall {
    $apps = @(Get-AppxPackage -Name OpenAI.Codex | Where-Object PackageFamilyName -eq $family)
    if ($apps.Count -ne 1 -or $apps[0].Status -ne 'Ok') {
        throw 'Expected one healthy OpenAI.Codex package for the current user.'
    }
    $app = $apps[0]
    $folder = Get-Item -LiteralPath $app.InstallLocation -Force
    $exe = Join-Path $folder.FullName 'app\resources\skydive\Skydive.exe'
    if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Skydive.exe not found in this build.' }
    $onSystem = @(Get-AppxPackage -Name OpenAI.Codex -Volume $systemRoot |
        Where-Object PackageFullName -eq $app.PackageFullName).Count -eq 1
    $linked = [bool]($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)
    $source = [IO.Path]::GetPathRoot($folder.FullName)
    $state = 'UnknownLayout'
    if ($onSystem -and !$linked -and $source -eq $systemRoot) {
        $state = 'SystemVolume'
    } elseif (!$onSystem -and $linked -and $folder.LinkType -eq 'Junction' -and
              $source -eq $systemRoot -and @($folder.Target).Count -eq 1) {
        $target = [string]@($folder.Target)[0]
        if ($target -match '^[a-zA-Z]:\\' -and (Split-Path $target -Leaf) -eq $app.PackageFullName) {
            $source = [IO.Path]::GetPathRoot($target)
            if ($source -ne $systemRoot -and @(Get-AppxPackage -Name OpenAI.Codex -Volume $source |
                Where-Object PackageFullName -eq $app.PackageFullName).Count -eq 1) {
                $state = 'CrossVolumeJunction'
            }
        }
    }
    [pscustomobject]@{
        Package = $app.PackageFullName
        Layout = $state
        PackageDrive = $source
        SystemDrive = $systemRoot
        FreeGiB = [math]::Round((Get-PSDrive -Name $systemRoot.Substring(0,1)).Free / 1GB, 2)
        Executable = $exe
    }
}

function Test-SkydiveWindow([string]$ExpectedPath) {
    $deadline = (Get-Date).AddSeconds(60)
    do {
        # A UIAccess process can have an empty Path even with a visible window.
        $window = Get-Process -Name Skydive -ErrorAction SilentlyContinue | Where-Object {
            $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -eq 'Skydive' -and
            (!$_.Path -or $_.Path -eq $ExpectedPath)
        } | Select-Object -First 1
        if ($window) {
            Start-Sleep -Seconds 10
            $window.Refresh()
            if (!$window.HasExited -and $window.MainWindowHandle -ne 0 -and $window.Responding) {
                Write-Output "Responsive Skydive window after 10 seconds (PID $($window.Id))."
                return
            }
        }
        Start-Sleep -Seconds 1
    } until ((Get-Date) -ge $deadline)
    throw 'Could not verify a responsive Skydive window. Check the visible message.'
}

$install = Get-SkydiveInstall
$install
switch ($Action) {
    'Check' { return }
    'Move' {
        if ($install.Layout -eq 'SystemVolume') { Write-Output 'Already on system drive. No change.'; return }
        if ($install.Layout -ne 'CrossVolumeJunction') { throw 'Unconfirmed cross-volume junction. Move refused.' }
        if ($PSCmdlet.ShouldProcess($install.Package, "Move ChatGPT, Skydive and app data to $systemRoot and interrupt active tasks")) {
            Move-AppxPackage -Package $install.Package -Volume $systemRoot -Confirm:$false -ErrorAction Stop
            $after = Get-SkydiveInstall
            $after
            if ($after.Layout -ne 'SystemVolume' -or $after.Package -ne $install.Package) {
                throw 'Windows has not confirmed the new installation.'
            }
        }
    }
    'Launch' {
        if ($PSCmdlet.ShouldProcess('Skydive', 'Open from Start and check window')) {
            Start-Process explorer.exe -ArgumentList "shell:AppsFolder\$family!Skydive"
            Test-SkydiveWindow $install.Executable
        }
    }
    'Verify' { Test-SkydiveWindow $install.Executable }
}
