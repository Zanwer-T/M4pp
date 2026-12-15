# SPDX-License-Identifier: GPL-2.0-or-later
# Reproducible Windows x64 Deep-Sapphire Installer Builder for M4++
# Uses only built-in Windows tools (makecab.exe + .NET Framework 64-bit csc.exe).

param(
    [string]$BundleDir = '',
    [string]$OutputExe = ''
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot

if ([string]::IsNullOrWhiteSpace($BundleDir)) {
    $BundleDir = Join-Path $RepoRoot 'build\m4pp-windows'
}
if ([string]::IsNullOrWhiteSpace($OutputExe)) {
    $OutputExe = Join-Path $RepoRoot 'dist\M4++-Installer.exe'
}

$BundleDir = [System.IO.Path]::GetFullPath($BundleDir)
$OutputExe = [System.IO.Path]::GetFullPath($OutputExe)
$OutputDir = Split-Path -Parent $OutputExe

$AppExe   = Join-Path $BundleDir 'M4++.exe'
if (-not (Test-Path -LiteralPath $AppExe)) {
    $AltExe = Join-Path $BundleDir 'devcpp.exe'
    if (Test-Path -LiteralPath $AltExe) {
        Copy-Item -LiteralPath $AltExe -Destination $AppExe -Force
    }
}

$IconIco  = Join-Path $RepoRoot  'pixmaps\m4pp.ico'
$IconPng  = Join-Path $RepoRoot  'pixmaps\m4pp.png'
$IconSvg  = Join-Path $RepoRoot  'pixmaps\m4pp.svg'
$Copying  = Join-Path $RepoRoot  'LICENSE'
$SetupCs  = Join-Path $PSScriptRoot 'Setup.cs'
$UninstCs = Join-Path $PSScriptRoot 'Uninstaller.cs'
$CscExe   = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$MakeCab  = 'C:\Windows\System32\makecab.exe'

foreach ($req in @($AppExe, $IconIco, $IconPng, $Copying, $SetupCs, $UninstCs, $CscExe, $MakeCab)) {
    if (-not (Test-Path -LiteralPath $req)) {
        throw "Required build input or tool not found: $req"
    }
}

Write-Host '==> Syncing M4++ icons, 25 themes, and offline HTML User Guide into bundle...'
New-Item -ItemType Directory -Force -Path (Join-Path $BundleDir 'pixmaps') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $BundleDir 'Themes') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $BundleDir 'Help') | Out-Null

Copy-Item -LiteralPath $IconSvg -Destination (Join-Path $BundleDir 'pixmaps\m4pp.svg') -Force
Copy-Item -LiteralPath $IconIco -Destination (Join-Path $BundleDir 'pixmaps\m4pp.ico') -Force
Copy-Item -LiteralPath $IconPng -Destination (Join-Path $BundleDir 'pixmaps\m4pp.png') -Force
Copy-Item -Path (Join-Path $RepoRoot 'Themes\*.syntax') -Destination (Join-Path $BundleDir 'Themes') -Force -ErrorAction SilentlyContinue
$AStyleSrc = Join-Path $RepoRoot 'AStyle\AStyle.exe'
if (Test-Path -LiteralPath $AStyleSrc) {
    Copy-Item -LiteralPath $AStyleSrc -Destination (Join-Path $BundleDir 'astyle.exe') -Force
}
$MakeBinSrc = Join-Path $RepoRoot 'Make\bin'
if (Test-Path -LiteralPath $MakeBinSrc) {
    $MakeBinDst = Join-Path $BundleDir 'make\bin'
    New-Item -ItemType Directory -Force -Path $MakeBinDst | Out-Null
    Copy-Item -Path (Join-Path $MakeBinSrc '*') -Destination $MakeBinDst -Force
}

$GuideScript = Join-Path $PSScriptRoot 'build-userguide.ps1'
if (Test-Path -LiteralPath $GuideScript) {
    & $GuideScript -RepoRoot $RepoRoot -HelpDest (Join-Path $BundleDir 'Help')
}

$WorkDir = Join-Path $RepoRoot 'build\installer-work'
if (Test-Path -LiteralPath $WorkDir) {
    Remove-Item -LiteralPath $WorkDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

try {
    $Files = @(Get-ChildItem -LiteralPath $BundleDir -Recurse -File | Where-Object { $_.Name -notlike '*.dll.a' })
    $TotalBytes = ($Files | Measure-Object -Property Length -Sum).Sum
    Write-Host ("==> Compressing {0} files ({1:N2} MB) into solid LZX:21 cabinet..." -f $Files.Count, ($TotalBytes / 1MB))

    $DdfPath = Join-Path $WorkDir 'payload.ddf'
    $CabPath = Join-Path $WorkDir 'payload.cab'
    $DdfLines = New-Object System.Collections.Generic.List[string]
    $DdfLines.Add('.OPTION EXPLICIT')
    $DdfLines.Add('.Set CabinetNameTemplate=payload.cab')
    $DdfLines.Add(".Set DiskDirectoryTemplate=$WorkDir")
    $DdfLines.Add('.Set InfFileName=NUL')
    $DdfLines.Add('.Set RptFileName=NUL')
    $DdfLines.Add('.Set MaxDiskSize=0')
    $DdfLines.Add('.Set CabinetFileCountThreshold=0')
    $DdfLines.Add('.Set FolderFileCountThreshold=0')
    $DdfLines.Add('.Set FolderSizeThreshold=0')
    $DdfLines.Add('.Set UniqueFiles=OFF')
    $DdfLines.Add('.Set Cabinet=ON')
    $DdfLines.Add('.Set Compress=ON')
    $DdfLines.Add('.Set CompressionType=LZX')
    $DdfLines.Add('.Set CompressionMemory=21')

    $Grouped = $Files | Group-Object DirectoryName
    foreach ($grp in $Grouped) {
        $relDir = if ($grp.Name.Length -gt $BundleDir.Length) { $grp.Name.Substring($BundleDir.Length + 1) } else { '' }
        $DdfLines.Add(".Set DestinationDir=`"$relDir`"")
        foreach ($f in $grp.Group) {
            $DdfLines.Add("`"$($f.FullName)`" `"$($f.Name)`"")
        }
    }
    [System.IO.File]::WriteAllLines($DdfPath, $DdfLines, [System.Text.Encoding]::Default)

    & $MakeCab /V1 /F $DdfPath | Out-Null
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $CabPath)) {
        throw "makecab.exe failed with exit code $LASTEXITCODE"
    }
    Write-Host ("    Cabinet created: {0:N2} MB" -f ((Get-Item -LiteralPath $CabPath).Length / 1MB))

    $WpfDir = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\WPF'
    $WpfRefs = @(
        '/r:System.dll',
        '/r:System.Core.dll',
        '/r:System.Xaml.dll',
        '/r:System.Windows.Forms.dll',
        "/r:$WpfDir\WindowsBase.dll",
        "/r:$WpfDir\PresentationCore.dll",
        "/r:$WpfDir\PresentationFramework.dll"
    )

    Write-Host '==> Compiling Deep-Sapphire Glassy WPF Uninstall-M4++.exe (x64)...'
    $UninstExe = Join-Path $WorkDir 'Uninstall-M4++.exe'
    & $CscExe /nologo /target:winexe /platform:x64 /optimize+ `
        "/win32icon:$IconIco" `
        "/resource:$IconPng,M4PP.Logo.png" `
        "/resource:$IconIco,M4PP.AppIcon.ico" `
        @WpfRefs `
        "/out:$UninstExe" $UninstCs
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $UninstExe)) {
        throw "Failed to compile Uninstall-M4++.exe (exit code $LASTEXITCODE)"
    }

    $ExactTotalBytes = [int64]$TotalBytes + (Get-Item -LiteralPath $UninstExe).Length
    $ExactTotalFiles = $Files.Count + 1
    $MetaPath = Join-Path $WorkDir 'payload-meta.txt'
    [System.IO.File]::WriteAllText($MetaPath, "$ExactTotalFiles|$ExactTotalBytes", [System.Text.Encoding]::UTF8)

    Write-Host '==> Compiling single-file Deep-Sapphire WPF M4++-Installer.exe (x64)...'
    & $CscExe /nologo /target:winexe /platform:x64 /optimize+ `
        "/win32icon:$IconIco" `
        "/resource:$CabPath,M4PP.Payload.cab" `
        "/resource:$MetaPath,M4PP.PayloadMeta.txt" `
        "/resource:$UninstExe,M4PP.Uninstall.exe" `
        "/resource:$Copying,M4PP.COPYING" `
        "/resource:$IconPng,M4PP.Logo.png" `
        "/resource:$IconIco,M4PP.AppIcon.ico" `
        @WpfRefs `
        "/out:$OutputExe" $SetupCs
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $OutputExe)) {
        throw "Failed to compile M4++-Installer.exe (exit code $LASTEXITCODE)"
    }

    $OutInfo = Get-Item -LiteralPath $OutputExe
    $Sha256  = (Get-FileHash -LiteralPath $OutputExe -Algorithm SHA256).Hash
    Write-Host ''
    Write-Host '==> Build Succeeded!'
    Write-Host ("    Installer : {0}" -f $OutInfo.FullName)
    Write-Host ("    Size      : {0:N2} MB ({1:N0} bytes)" -f ($OutInfo.Length / 1MB), $OutInfo.Length)
    Write-Host ("    Version   : {0}" -f $OutInfo.VersionInfo.FileVersion)
    Write-Host ("    SHA-256   : {0}" -f $Sha256)
} finally {
    if (Test-Path -LiteralPath $WorkDir) {
        Remove-Item -LiteralPath $WorkDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
