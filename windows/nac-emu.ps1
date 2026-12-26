# SPDX-License-Identifier: GPL-3.0-or-later
# The emulator on Windows 11, in a WSL 2 distribution of its own. Guide: windows/README.md
# ASCII only: Windows PowerShell 5.1 reads a file without a BOM in the system's code page.
$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'
$Distro = if ($env:NAC_WSL_DISTRO) { $env:NAC_WSL_DISTRO } else { 'nac-emu' }
$Upstream = 'https://github.com/nutski/psa-nac-emulator'
$Repo = '/home/nac/psa-nac-emulator'
$Source = Split-Path -Parent $PSScriptRoot

function Stop-WithMessage([string]$Text) { [Console]::Error.WriteLine("nac-emu: $Text"); exit 1 }

function Show-Usage {
    @'
usage: nac-emu COMMAND [ARGS]

  install [FOLDER]   make the WSL distribution (its disk goes in FOLDER), its packages and the emulator in it
  setup DUMP         build the emulator's data from the dump of your NAC (a Windows path is fine)
  shortcut           put "NAC cockpit" on the desktop
  update             bring the emulator in WSL up to the commit of the clone it was installed from
  linux              a shell in the distribution, in the emulator's folder

Any other command goes to the emulator as it is: cockpit, hmi, system, test...
  nac-emu cockpit --no-phone            the window
  nac-emu cockpit --no-hmi --no-phone   the window without a dump: simulated car, cluster and bus only
Environment: NAC_WSL_DISTRO, name of the distribution (nac-emu).
'@
}

function Test-Distro { @(wsl.exe --list --quiet) -contains $Distro }

# Runs a command in the distribution, as its user, and ends the script if it fails
function Invoke-Linux([string[]]$Command, [string]$Failure) {
    wsl.exe -d $Distro --cd / --exec @Command
    if ($LASTEXITCODE) { Stop-WithMessage $Failure }
}

function ConvertTo-LinuxPath([string]$Path) {
    $full = (Resolve-Path -LiteralPath $Path).ProviderPath
    if ($full.Length -gt 3) { $full = $full.TrimEnd('\') }
    $linux = wsl.exe -d $Distro --cd / --exec wslpath -a $full.Replace('\', '/')
    wsl.exe -d $Distro --cd / --exec test -e $linux
    if ($LASTEXITCODE) { Stop-WithMessage "WSL cannot see $full (a USB stick or a network drive?): copy it to a disk of this PC" }
    $linux
}

function Install-Emulator([string]$Folder) {
    wsl.exe --version | Out-Null
    if ($LASTEXITCODE) { Stop-WithMessage 'WSL 2 is missing or too old. In an administrator PowerShell: wsl --install --no-distribution (or wsl --update), restart, run this again' }
    if (Test-Distro) { Write-Host "== $Distro exists, kept" }
    else {
        if (-not $Folder) { $Folder = Join-Path $env:LOCALAPPDATA "WSL\$Distro" }
        $Folder = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Folder)
        $root = [IO.Path]::GetPathRoot($Folder)
        if ($root -match '^[A-Za-z]:') {
            $free = [math]::Floor(([IO.DriveInfo]$root).AvailableFreeSpace / 1GB)
            if ($free -lt 20) { Stop-WithMessage "only $free GB free on $root, 20 are needed: give a folder of another disk, nac-emu install E:\WSL\nac-emu" }
        }
        Write-Host "== Arch Linux as $Distro in $Folder"
        wsl.exe --install archlinux --name $Distro --location $Folder --no-launch
        if ($LASTEXITCODE -or -not (Test-Distro)) { Stop-WithMessage 'the distribution was not installed' }
    }
    Write-Host '== packages (a few minutes, about 3 GB)'
    $script = ConvertTo-LinuxPath (Join-Path $PSScriptRoot 'provision.sh')
    wsl.exe -d $Distro -u root --cd / --exec bash $script
    if ($LASTEXITCODE) { Stop-WithMessage 'the packages were not installed' }
    # the default user is read when the distribution starts
    if ((wsl.exe -d $Distro --cd / --exec id -un) -ne 'nac') { wsl.exe --terminate $Distro | Out-Null }

    wsl.exe -d $Distro --cd / --exec test -d "$Repo/.git"
    if ($LASTEXITCODE) {
        # this clone if it is one: what was committed in it, without a second download
        $from = if (Test-Path -LiteralPath (Join-Path $Source '.git') -PathType Container) { ConvertTo-LinuxPath $Source } else { $Upstream }
        Write-Host "== $Repo from $from"
        Invoke-Linux @('git', 'clone', '-q', $from, $Repo) 'the emulator was not copied into the distribution'
    }
    Invoke-Linux @("$Repo/nac-emu", 'setup', '--tools') 'the compilers and the window were not set up'
    Write-Host "== installed. Next: nac-emu setup X:\path\to\nac-dump"
    Write-Host '   without a dump: nac-emu cockpit --no-hmi --no-phone'
}

function New-Shortcut {
    $link = Join-Path ([Environment]::GetFolderPath('Desktop')) 'NAC cockpit.lnk'
    $shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
    $shortcut.TargetPath = $env:ComSpec
    # the console stays open only if the cockpit fails, to show why
    $shortcut.Arguments = '/c ""{0}" cockpit --no-phone || pause"' -f (Join-Path $PSScriptRoot 'nac-emu.cmd')
    $shortcut.WorkingDirectory = $PSScriptRoot
    $shortcut.WindowStyle = 7
    $shortcut.Save()
    Write-Host "== $link"
}

$command, $rest = $args
$rest = @($rest | Where-Object { $null -ne $_ })
if (-not $command -or $command -in '-h', '--help', 'help') { Show-Usage; exit 2 }
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) { Stop-WithMessage 'wsl.exe is missing: Windows 11 with WSL 2 is needed' }
if ($command -eq 'install') { Install-Emulator ($rest | Select-Object -First 1); exit 0 }
if ($command -eq 'shortcut') { New-Shortcut; exit 0 }
if (-not (Test-Distro)) { Stop-WithMessage "there is no WSL distribution $Distro here: run nac-emu install" }
switch ($command) {
    'update' { wsl.exe -d $Distro --cd $Repo --exec git pull --ff-only }
    'linux' { wsl.exe -d $Distro --cd $Repo }
    default {
        $rest = @(foreach ($a in $rest) {
            if ($a -match '^[A-Za-z]:[\\/]') {
                $a = $a.TrimEnd('"')     # 'E:\my dump\', as the Tab key writes it, arrives with a quote at its end
                if (-not (Test-Path -LiteralPath $a)) { Stop-WithMessage "$a does not exist" }
                ConvertTo-LinuxPath $a
            } else { $a }
        })
        wsl.exe -d $Distro --cd $Repo --exec ./nac-emu $command @rest
    }
}
exit $LASTEXITCODE
