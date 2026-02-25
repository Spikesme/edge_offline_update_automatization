# =========================
# Edge Update Script (NO install)
# - If Edge NOT installed: exit (do nothing)
# - If Edge installed: compare version -> update via cached MSI
# - Caches script is handled by Task Action (copy + run local)
# - This script caches MSI + version.txt locally for reliable execution
# =========================

$ShareDir = "\\server\freigabe"
$ShareMsi = Join-Path $ShareDir "MicrosoftEdgeEnterpriseX64.msi"
$ShareVer = Join-Path $ShareDir "version.txt"

$CacheDir = "C:\ProgramData\EdgeUpdate\Cache"
$LocalMsi = Join-Path $CacheDir "MicrosoftEdgeEnterpriseX64.msi"
$LocalVer = Join-Path $CacheDir "version.txt"

$LogDir = "C:\ProgramData\EdgeUpdate"
$Log = Join-Path $LogDir "EdgeUpdate.log"

function Write-Log {
    param([string]$Message)
    try {
        if (!(Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
        $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        Add-Content -Path $Log -Value "$ts | $Message"
    } catch {
        # If logging fails, we still don't want to break patching
    }
}

function Get-EdgeExePath {
    $candidates = @(
        "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        "C:\Program Files\Microsoft\Edge\Application\msedge.exe"
    )
    foreach ($p in $candidates) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Copy-IfNewer {
    param(
        [Parameter(Mandatory=$true)][string]$Source,
        [Parameter(Mandatory=$true)][string]$Destination
    )

    if (!(Test-Path $Source)) { return $false }

    $destDir = Split-Path $Destination -Parent
    if (!(Test-Path $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }

    if (!(Test-Path $Destination)) {
        Copy-Item $Source $Destination -Force
        return $true
    }

    $srcInfo = Get-Item $Source
    $dstInfo = Get-Item $Destination

    # "newer" = later LastWriteTime or different length
    if ($srcInfo.LastWriteTimeUtc -gt $dstInfo.LastWriteTimeUtc -or $srcInfo.Length -ne $dstInfo.Length) {
        Copy-Item $Source $Destination -Force
        return $true
    }

    return $false
}

Write-Log "=== Start ==="

# 1) Only update if Edge is installed
$EdgeExe = Get-EdgeExePath
if (-not $EdgeExe) {
    Write-Log "Edge not installed -> abort"
    Write-Log "=== End ==="
    exit 0
}

# 2) Refresh local cache (best effort)
try {
    $updatedVer = Copy-IfNewer -Source $ShareVer -Destination $LocalVer
    $updatedMsi = Copy-IfNewer -Source $ShareMsi -Destination $LocalMsi

    if ($updatedVer) { Write-Log "Cached version.txt updated" }
    if ($updatedMsi) { Write-Log "Cached MSI updated" }

} catch {
    Write-Log "WARN: Cache refresh failed: $($_.Exception.Message)"
}

# 3) Validate local cache
if (!(Test-Path $LocalVer)) {
    Write-Log "ERROR: Local version.txt missing ($LocalVer) and/or share not reachable"
    exit 2
}
if (!(Test-Path $LocalMsi)) {
    Write-Log "ERROR: Local MSI missing ($LocalMsi) and/or share not reachable"
    exit 3
}

# 4) Compare versions
try {
    $TargetVersion = (Get-Content $LocalVer -ErrorAction Stop).Trim()
    $InstalledVersion = (Get-Item $EdgeExe -ErrorAction Stop).VersionInfo.ProductVersion
} catch {
    Write-Log "ERROR: Version read failed: $($_.Exception.Message)"
    exit 4
}

Write-Log "EdgeExe: $EdgeExe"
Write-Log "Installed: $InstalledVersion | Target: $TargetVersion"

if ([string]::IsNullOrWhiteSpace($TargetVersion)) {
    Write-Log "ERROR: TargetVersion is empty"
    exit 5
}

# 5) Update if mismatch
if ($InstalledVersion -ne $TargetVersion) {
    Write-Log "Version mismatch -> starting update from cached MSI: $LocalMsi"

    try {
        $p = Start-Process "msiexec.exe" `
            -ArgumentList "/i `"$LocalMsi`" /quiet /norestart" `
            -Wait -PassThru -NoNewWindow

        Write-Log "msiexec finished with ExitCode $($p.ExitCode)"
        if ($p.ExitCode -ne 0) { exit 10 }

    } catch {
        Write-Log "ERROR: msiexec start failed: $($_.Exception.Message)"
        exit 11
    }
} else {
    Write-Log "Version OK -> no action"
}

Write-Log "=== End ==="
exit 0
