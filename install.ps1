<#
.SYNOPSIS
    Installs the Proton Restore theme into a Firefox profile.

.DESCRIPTION
    Copies the theme into <profile>\chrome and turns on
    toolkit.legacyUserProfileCustomizations.stylesheets, the pref Firefox needs
    before it reads userChrome.css. An existing chrome folder is moved aside,
    never deleted.

    If the theme files are not next to this script (for example when it is run
    with "irm ... | iex"), it downloads the repo from GitHub first.

.EXAMPLE
    .\install.ps1

.EXAMPLE
    .\install.ps1 -Yes -Profile "$env:APPDATA\Mozilla\Firefox\Profiles\xxxx.default-release"

.EXAMPLE
    .\install.ps1 -DryRun
#>
[CmdletBinding()]
param(
    [switch]$Yes,
    [switch]$DryRun,
    [switch]$NoRestart,
    [string]$Profile
)

$ErrorActionPreference = 'Stop'

$Repo     = 'caudurodev/firefox-proton-restore'
$Branch   = 'main'
$Pref     = 'toolkit.legacyUserProfileCustomizations.stylesheets'
$PrefLine = 'user_pref("' + $Pref + '", true);'

function Stop-With([string]$Message) {
    Write-Host ''
    Write-Host "error: $Message" -ForegroundColor Red
    exit 1
}

function Write-Step([string]$Message) {
    Write-Host $Message
}

# ---------------------------------------------------------------- the files --
$here = $PSScriptRoot
if (-not $here) { $here = (Get-Location).Path }

$chromeDir = Join-Path $here 'chrome'
$tempRoot = $null

function Test-Theme([string]$folder) {
    $inner = Join-Path $folder 'chrome'
    return (Test-Path -LiteralPath (Join-Path $inner 'userChrome.css'))
}

if (-not (Test-Theme $here)) {
    Write-Step 'Downloading Proton Restore...'
    $tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('proton-restore-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
    $zip = Join-Path $tempRoot 'theme.zip'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -Uri "https://codeload.github.com/$Repo/zip/refs/heads/$Branch" -OutFile $zip
    }
    catch {
        Stop-With "the download failed ($($_.Exception.Message)). Clone the repo and run install.ps1 from inside it instead."
    }
    try {
        Expand-Archive -LiteralPath $zip -DestinationPath $tempRoot -Force
    }
    catch {
        Stop-With "the download could not be unpacked ($($_.Exception.Message))."
    }
    $found = Get-ChildItem -LiteralPath $tempRoot -Directory |
        Where-Object { Test-Theme $_.FullName } |
        Select-Object -First 1
    if (-not $found) { Stop-With 'the download did not contain the theme.' }
    $here = $found.FullName
    $chromeDir = Join-Path $here 'chrome'
}

# ---------------------------------------------------------------- profiles ---
# Every channel (release, developer edition, nightly) shares one data folder.
function Get-ProfileRoots {
    if ($env:APPDATA) { return @((Join-Path $env:APPDATA 'Mozilla\Firefox')) }
    return @()
}

function Read-IniProfiles([string]$root, [string]$ini) {
    $list = New-Object System.Collections.ArrayList
    $installDefault = $null
    $section = ''
    $cur = $null

    foreach ($line in Get-Content -LiteralPath $ini) {
        $t = $line.Trim()
        if ($t.StartsWith('[')) {
            if ($cur -and $cur.Path) { [void]$list.Add($cur) }
            if ($t -match '^\[Install') {
                $section = 'install'; $cur = $null
            }
            elseif ($t -match '^\[Profile') {
                $section = 'profile'
                $cur = [pscustomobject]@{ Name = ''; Path = ''; IsRelative = $true; IsDefault = $false }
            }
            else {
                $section = 'other'; $cur = $null
            }
            continue
        }
        $eq = $t.IndexOf('=')
        if ($eq -lt 1) { continue }
        $key = $t.Substring(0, $eq)
        $val = $t.Substring($eq + 1)

        if ($section -eq 'install' -and $key -eq 'Default') {
            $installDefault = $val
        }
        elseif ($section -eq 'profile' -and $cur) {
            switch ($key) {
                'Name'       { $cur.Name = $val }
                'Path'       { $cur.Path = $val }
                'IsRelative' { $cur.IsRelative = ($val -ne '0') }
                'Default'    { $cur.IsDefault = ($val -eq '1') }
            }
        }
    }
    if ($cur -and $cur.Path) { [void]$list.Add($cur) }

    # Resolve to absolute paths and label how authoritative each entry is.
    $out = New-Object System.Collections.ArrayList
    $resolved = @{}
    foreach ($p in $list) {
        $full = $p.Path
        if ($p.IsRelative) { $full = Join-Path $root $p.Path }
        if (-not (Test-Path -LiteralPath $full)) { continue }
        $kind = 'plain'
        if ($installDefault) {
            $instAbs = Join-Path $root $installDefault
            if ($full -eq $instAbs) { $kind = 'install' }
        }
        elseif ($p.IsDefault) { $kind = 'default' }

        $label = $p.Name
        if (-not $label) { $label = Split-Path -Leaf $full }
        [void]$out.Add([pscustomobject]@{ Name = $label; Path = $full; Kind = $kind })
        $resolved[$full] = $true
    }

    # A profiles.ini can point at a profile it does not list as a [Profile]
    # section; that is still the one Firefox opens.
    if ($installDefault) {
        $instAbs = Join-Path $root $installDefault
        if ((Test-Path -LiteralPath $instAbs) -and -not $resolved.ContainsKey($instAbs)) {
            [void]$out.Add([pscustomobject]@{ Name = (Split-Path -Leaf $instAbs); Path = $instAbs; Kind = 'install' })
        }
    }
    return $out
}

function Get-AllProfiles {
    $all = New-Object System.Collections.ArrayList
    foreach ($root in Get-ProfileRoots) {
        if (-not (Test-Path -LiteralPath $root)) { continue }
        $ini = Join-Path $root 'profiles.ini'
        if (-not (Test-Path -LiteralPath $ini)) { continue }
        foreach ($p in Read-IniProfiles $root $ini) {
            if (-not ($all | Where-Object { $_.Path -eq $p.Path })) { [void]$all.Add($p) }
        }
    }
    return $all
}

if (-not $Profile) {
    $all = @(Get-AllProfiles)
    if ($all.Count -eq 0) {
        Stop-With 'no Firefox profile found. Start Firefox once, then run this again, or pass -Profile "<profile folder>" (about:support -> Profile Folder).'
    }
    $chosen = @()
    foreach ($kind in @('install', 'default', 'plain')) {
        $chosen = @($all | Where-Object { $_.Kind -eq $kind })
        if ($chosen.Count -gt 0) { break }
    }
    if ($chosen.Count -gt 1) {
        if ($Yes) {
            Write-Host 'Several Firefox profiles found:'
            $i = 0
            foreach ($p in $chosen) { $i++; Write-Host ("  {0}) {1}`n     {2}" -f $i, $p.Name, $p.Path) }
            Stop-With 'pass -Profile "<path>" to pick one.'
        }
        Write-Host 'Several Firefox profiles found:'
        $i = 0
        foreach ($p in $chosen) { $i++; Write-Host ("  {0}) {1}`n     {2}" -f $i, $p.Name, $p.Path) }
        do {
            $answer = Read-Host "Which one? [1-$($chosen.Count)]"
            $n = 0
            $ok = [int]::TryParse($answer, [ref]$n) -and $n -ge 1 -and $n -le $chosen.Count
            if (-not $ok) { Write-Host 'Please type one of the numbers.' }
        } while (-not $ok)
        $Profile = $chosen[$n - 1].Path
    }
    else {
        $Profile = $chosen[0].Path
    }
}

if (-not (Test-Path -LiteralPath $Profile)) {
    Stop-With "that profile folder does not exist: $Profile"
}
$Profile = $Profile.TrimEnd('\', '/')

Write-Step "Profile: $Profile"

$targetChrome = Join-Path $Profile 'chrome'
$userJs = Join-Path $Profile 'user.js'

if ($DryRun) {
    Write-Host "Would copy:      $chromeDir"
    Write-Host "             ->  $targetChrome"
    Write-Host "Would add pref:  $Pref = true   (in $userJs)"
    exit 0
}

if (-not $Yes) {
    $answer = Read-Host "Install the Proton look into this profile? [y/N]"
    if ($answer -notmatch '^[Yy]') { Write-Host 'Cancelled.'; exit 0 }
}

# -------------------------------------------------------------- copy theme ---
if (Test-Path -LiteralPath $targetChrome) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backup = "$targetChrome.backup-$stamp"
    Move-Item -LiteralPath $targetChrome -Destination $backup
    Write-Step "Existing chrome folder moved to: $backup"
}
Copy-Item -LiteralPath $chromeDir -Destination $targetChrome -Recurse -Force
Write-Step "Theme copied to: $targetChrome"

# ------------------------------------------------------------ enable pref ----
$lines = @()
if (Test-Path -LiteralPath $userJs) {
    $lines = @(Get-Content -LiteralPath $userJs | Where-Object { $_ -notmatch [regex]::Escape($Pref) })
}
$lines += $PrefLine
[System.IO.File]::WriteAllLines($userJs, [string[]]$lines)

if (Test-Path -LiteralPath $userJs) {
    Write-Step 'Enabled custom stylesheets in user.js'
}

# -------------------------------------------------------------- restart ------
$running = @(Get-Process -Name firefox -ErrorAction SilentlyContinue)
if ($running.Count -eq 0) {
    Write-Step 'Done. Start Firefox — the old Proton look is back.'
    exit 0
}

if ($NoRestart -or $Yes) {
    Write-Step 'Firefox is running: quit it completely and start it again to see the theme.'
    exit 0
}

$answer = Read-Host 'Firefox has to restart before the theme appears. Quit it now? Open tabs come back. [y/N]'
if ($answer -notmatch '^[Yy]') {
    Write-Step 'Quit Firefox completely and start it again to see the theme.'
    exit 0
}

$exe = $null
$appPath = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\firefox.exe',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\firefox.exe',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\firefox.exe'
)
foreach ($key in $appPath) {
    try {
        $candidate = (Get-ItemProperty -LiteralPath $key -ErrorAction Stop).'(default)'
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { $exe = $candidate; break }
    }
    catch { }
}

$running | Stop-Process -Force
Start-Sleep -Seconds 2
$still = @(Get-Process -Name firefox -ErrorAction SilentlyContinue)
if ($still.Count -gt 0) {
    Write-Step 'Firefox did not quit — it may be showing a save prompt. Quit it yourself, then start it again.'
    exit 0
}

if ($exe) { Start-Process -FilePath $exe }
else { Start-Process 'firefox.exe' }
Write-Step 'Firefox restarted.'