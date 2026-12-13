# SPDX-License-Identifier: GPL-2.0-or-later
# Builds self-contained Deep-Sapphire Linux (.run) & macOS (.command) Graphical Setup Wizards for M4++

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$Script   = Join-Path $PSScriptRoot 'pack_cross_installers.py'

$PyCandidates = @(
    $(if ($env:PYTHON_EXE) { $env:PYTHON_EXE }),
    $(if ($env:MSYS2_ROOT) { Join-Path $env:MSYS2_ROOT 'ucrt64\bin\python.exe' }),
    (Get-Command python.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
    (Get-Command python3.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
    'C:\msys64\ucrt64\bin\python.exe'
)

$PyExe = $PyCandidates | Where-Object { $_ -and ($_.EndsWith('.exe', [StringComparison]::OrdinalIgnoreCase)) -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
if (-not $PyExe) {
    throw 'A native Windows python.exe was not found.'
}

& $PyExe $Script
if ($LASTEXITCODE -ne 0) {
    throw "pack_cross_installers.py failed with exit code $LASTEXITCODE"
}
