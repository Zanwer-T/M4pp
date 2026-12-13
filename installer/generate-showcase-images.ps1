# SPDX-License-Identifier: GPL-2.0-or-later
# Generates crisp Deep-Sapphire Blue showcase visuals for M4++ docs/ and README

Add-Type -AssemblyName System.Drawing

$RepoRoot = Split-Path -Parent $PSScriptRoot
$DocsDir  = Join-Path $RepoRoot "docs"
$LogoPng  = Join-Path $RepoRoot "pixmaps\m4pp.png"
New-Item -ItemType Directory -Force -Path $DocsDir | Out-Null

function New-RoundedPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
  $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $gp.AddArc($x, $y, $d, $d, 180, 90)
  $gp.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $gp.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
  $gp.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $gp.CloseFigure()
  return $gp
}

function Color-Hex([string]$hex, [int]$alpha = 255) {
  $c = [System.Drawing.ColorTranslator]::FromHtml($hex)
  return [System.Drawing.Color]::FromArgb($alpha, $c.R, $c.G, $c.B)
}

function Init-Canvas([int]$w = 1200, [int]$h = 740, [string]$bg1 = "#030916", [string]$bg2 = "#0a224d", [string]$gridHex = "#38bdf8", [int]$gridAlpha = 16) {
  $bmp = New-Object System.Drawing.Bitmap($w, $h)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
  $lg = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, (Color-Hex $bg1), (Color-Hex $bg2), 35.0)
  $g.FillRectangle($lg, $rect)
  $lg.Dispose()

  $gridPen = New-Object System.Drawing.Pen((Color-Hex $gridHex $gridAlpha), 1)
  for ($gx = 0; $gx -lt $w; $gx += 40) { $g.DrawLine($gridPen, $gx, 0, $gx, $h) }
  for ($gy = 0; $gy -lt $h; $gy += 40) { $g.DrawLine($gridPen, 0, $gy, $w, $gy) }
  $gridPen.Dispose()
  return @{ Bmp = $bmp; G = $g }
}

$logoImg   = [System.Drawing.Image]::FromFile($LogoPng)
$fontTitle = New-Object System.Drawing.Font("Segoe UI", 13, [System.Drawing.FontStyle]::Bold)
$fontSub   = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$fontSmall = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Regular)
$fontHero  = New-Object System.Drawing.Font("Segoe UI", 22, [System.Drawing.FontStyle]::Bold)
$fontCode  = New-Object System.Drawing.Font("Consolas", 11.5, [System.Drawing.FontStyle]::Regular)
$fontCodeB = New-Object System.Drawing.Font("Consolas", 11.5, [System.Drawing.FontStyle]::Bold)

# ==========================================================================
# 1. showcase_m4.png — M4 Deep Sapphire Workbench & Live Execution Trace
# ==========================================================================
$c1 = Init-Canvas 1200 740 "#030916" "#0a2454"
$g = $c1.G
$winPath = New-RoundedPath 44 38 1112 664 18
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#050f20"))), $winPath)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#1d4ed8"), 2)), $winPath)

# Titlebar (#061326)
$g.FillRectangle((New-Object System.Drawing.SolidBrush((Color-Hex "#061326"))), 45, 39, 1110, 48)
$g.DrawImage($logoImg, 62, 49, 28, 28)
$g.DrawString("M4++ 6.4 — matrix_solver.cpp  [Theme: M4]", $fontTitle, (New-Object System.Drawing.SolidBrush((Color-Hex "#eff6ff"))), 100, 51)
$g.DrawLine((New-Object System.Drawing.Pen((Color-Hex "#1d4ed8"), 1)), 45, 87, 1155, 87)

# Menu & Toolbar strip
$g.FillRectangle((New-Object System.Drawing.SolidBrush((Color-Hex "#081833"))), 45, 88, 1110, 38)
$g.DrawString("File    Edit    Search    View    Project    Execute    Tools    AStyle    Help", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#bae6fd"))), 64, 98)
$pillRun = New-RoundedPath 820 93 156 28 8
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#1d4ed8"))), $pillRun)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#60a5fa"), 1)), $pillRun)
$g.DrawString("Compile & Run (F11)", $fontSmall, [System.Drawing.Brushes]::White, 835, 98)
$pillDbg = New-RoundedPath 988 93 144 28 8
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#0c2552"))), $pillDbg)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#38bdf8"), 1)), $pillDbg)
$g.DrawString("Debug Step (F7)", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#eff6ff"))), 1008, 98)

# Editor Pane
$edPath = New-RoundedPath 64 142 668 536 12
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#040b18"))), $edPath)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#1d4ed8"), 1.5)), $edPath)
$g.FillRectangle((New-Object System.Drawing.SolidBrush((Color-Hex "#071429"))), 65, 143, 54, 534)

$lines = @(
  @("01", "// M4++ C++20 Parallel Matrix Checksum & Eigen Pivot", "#5b82b5", $false),
  @("02", "#include <iostream>", "#bae6fd", $false),
  @("03", "#include <vector>", "#bae6fd", $false),
  @("04", "#include <numeric>", "#bae6fd", $false),
  @("05", "", "#eff6ff", $false),
  @("06", "int main() {", "#38bdf8", $false),
  @("07", "    std::vector<int> bus = { 0x1A, 0x3E, 0x7F, 0xC4 };", "#eff6ff", $false),
  @("08", "    int acc = 0;", "#eff6ff", $false),
  @("09", "    for (int lane : bus) {", "#38bdf8", $false),
  @("10", "        acc = (acc * 31) ^ lane;  // <-- Active GDB Trace", "#eff6ff", $true),
  @("11", "    }", "#38bdf8", $false),
  @("12", '    std::cout << "Checksum: 0x" << std::hex << acc << "\n";', "#7dd3fc", $false),
  @("13", "    return 0;", "#38bdf8", $false)
)

$y = 160
foreach ($ln in $lines) {
  if ($ln[3]) {
    $tr = New-RoundedPath 122 ($y - 3) 598 31 6
    $g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#123b7a"))), $tr)
    $g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#38bdf8"), 1.2)), $tr)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush((Color-Hex "#38bdf8"))), 73, ($y + 5), 11, 11)
  }
  $g.DrawString($ln[0], $fontCode, (New-Object System.Drawing.SolidBrush((Color-Hex "#5b8fd4"))), 86, $y)
  $fnt = if ($ln[3]) { $fontCodeB } else { $fontCode }
  $g.DrawString($ln[1], $fnt, (New-Object System.Drawing.SolidBrush((Color-Hex $ln[2]))), 130, $y)
  $y += 38
}

# Right Inspector Pane
$inPath = New-RoundedPath 750 142 386 536 12
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#08162b"))), $inPath)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#1d4ed8"), 1.5)), $inPath)
$g.DrawString("LIVE GDB REGISTERS & WATCH", $fontSub, (New-Object System.Drawing.SolidBrush((Color-Hex "#7dd3fc"))), 772, 160)

$regs = @(
  @("RAX (acc)*", "0x00003E7F", $true),  @("RBX", "0x00000000", $false),
  @("RCX (lane)*", "0x0000007F", $true), @("RDX", "0x0000001F", $false),
  @("RSP", "0x005FFAA0", $false),        @("RBP", "0x005FFAF0", $false),
  @("RIP*", "0x004015B4", $true),        @("GCC Jobs", "8 Threads", $false)
)
for ($i = 0; $i -lt $regs.Count; $i++) {
  $col = $i % 2; $row = [math]::Floor($i / 2)
  $rx = 770 + ($col * 176); $ry = 196 + ($row * 62)
  $rp = New-RoundedPath $rx $ry 166 50 10
  $bgHex = if ($regs[$i][2]) { "#123b7a" } else { "#0b1f3d" }
  $bdHex = if ($regs[$i][2]) { "#38bdf8" } else { "#1e40af" }
  $g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex $bgHex))), $rp)
  $g.DrawPath((New-Object System.Drawing.Pen((Color-Hex $bdHex), 1.2)), $rp)
  $g.DrawString($regs[$i][0], $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#93c5fd"))), ($rx + 12), ($ry + 7))
  $g.DrawString($regs[$i][1], $fontCodeB, (New-Object System.Drawing.SolidBrush((Color-Hex "#eff6ff"))), ($rx + 12), ($ry + 24))
}

$g.DrawString("BUILD & TOOLCHAIN STATUS", $fontSub, (New-Object System.Drawing.SolidBrush((Color-Hex "#7dd3fc"))), 772, 460)
$stBox = New-RoundedPath 770 492 346 164 10
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#040b18"))), $stBox)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#1d4ed8"), 1)), $stBox)
$g.DrawString("Compiler: TDM-GCC / MinGW-w64 (C++20)", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#7dd3fc"))), 786, 510)
$g.DrawString("Status: 0 errors, 0 warnings (0.28s)", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#bae6fd"))), 786, 538)
$g.DrawString("Breakpoint hit at matrix_solver.cpp:10", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#93c5fd"))), 786, 566)
$g.DrawString("Win32 DWM sapphire titlebar & border synced", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#60a5fa"))), 786, 594)
$g.DrawString("Theme: M4 (Deep Sapphire Crystal Glass)", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#38bdf8"))), 786, 622)

$c1.Bmp.Save((Join-Path $DocsDir "showcase_m4.png"), [System.Drawing.Imaging.ImageFormat]::Png)
# Also update legacy 800x600 screenshot in Source/Images
$scaled = New-Object System.Drawing.Bitmap(800, 600)
$sg = [System.Drawing.Graphics]::FromImage($scaled)
$sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$sg.DrawImage($c1.Bmp, 0, 0, 800, 600)
$sg.Dispose()
$scaled.Save((Join-Path $RepoRoot "Source\Images\screenshot800x600.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$scaled.Dispose()
$c1.G.Dispose(); $c1.Bmp.Dispose()

# ==========================================================================
# 2. showcase_contrast.png — Pure #000000 Pitch-Black Electric Blue High Contrast
# ==========================================================================
$c2 = Init-Canvas 1200 740 "#000000" "#000000" "#0099ff" 22
$g = $c2.G
$winPath = New-RoundedPath 44 38 1112 664 18
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#000000"))), $winPath)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#00bfff"), 2.2)), $winPath)
$g.DrawImage($logoImg, 62, 49, 28, 28)
$g.DrawString("M4++ 6.4 — kernel_isr.cpp  [Theme: High Contrast • Pure #000000]", $fontTitle, (New-Object System.Drawing.SolidBrush((Color-Hex "#38d9ff"))), 100, 51)
$g.DrawLine((New-Object System.Drawing.Pen((Color-Hex "#00bfff"), 1.5)), 45, 87, 1155, 87)

$edPath = New-RoundedPath 64 110 680 568 12
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#000000"))), $edPath)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#0099ff"), 1.5)), $edPath)

$clines = @(
  @("01", "// Pure Pitch-Black #000000 + Razor-Sharp Electric Blue", "#1e90ff", $false),
  @("02", "#include <cstdint>", "#00bfff", $false),
  @("03", "", "#5ce1ff", $false),
  @("04", "constexpr uint32_t FLAG_MASK = 0x00FF00FFu;", "#99ecff", $false),
  @("05", "uint32_t step_bus(uint32_t state, uint32_t data) {", "#5ce1ff", $false),
  @("06", "    uint32_t next = (state << 3) ^ (data & FLAG_MASK);", "#5ce1ff", $false),
  @("07", "    return next | 0x80000000u;  // <-- Selected / Active Trace", "#000000", $true),
  @("08", "}", "#5ce1ff", $false),
  @("09", "", "#5ce1ff", $false),
  @("10", "int main() {", "#99ecff", $false),
  @("11", "    volatile uint32_t out = step_bus(0x47, 0x00A4);", "#5ce1ff", $false),
  @("12", "    return (out == 0) ? 1 : 0;", "#99ecff", $false),
  @("13", "}", "#5ce1ff", $false)
)
$y = 132
foreach ($ln in $clines) {
  if ($ln[3]) {
    $tr = New-RoundedPath 78 ($y - 4) 650 32 6
    $g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#00c8ff"))), $tr)
  }
  $numCol = if ($ln[3]) { "#000000" } else { "#00a8ff" }
  $g.DrawString($ln[0], $fontCodeB, (New-Object System.Drawing.SolidBrush((Color-Hex $numCol))), 88, $y)
  $g.DrawString($ln[1], $fontCodeB, (New-Object System.Drawing.SolidBrush((Color-Hex $ln[2]))), 130, $y)
  $y += 40
}

$inPath = New-RoundedPath 764 110 372 568 12
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#000000"))), $inPath)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#0099ff"), 1.5)), $inPath)
$g.DrawString("HIGH CONTRAST INSPECTOR", $fontSub, (New-Object System.Drawing.SolidBrush((Color-Hex "#00bfff"))), 784, 130)

$cregs = @(
  @("EAX", "0x8000029C", "[CHANGED]", $true),
  @("EBX", "0x00000047", "", $false),
  @("ECX", "0x000000A4", "[CHANGED]", $true),
  @("EDX", "0x00FF00FF", "", $false),
  @("ESP", "0x0061FE10", "", $false),
  @("EIP", "0x0040153A", "[ACTIVE]", $true),
  @("EFLAGS", "0x00000206", "[ZF=0 PF=1]", $false),
  @("WATCH", "0x8000029C", "[LIVE]", $true)
)
$ry = 172
foreach ($cr in $cregs) {
  $rp = New-RoundedPath 784 $ry 332 48 8
  $bg = if ($cr[3]) { "#00264d" } else { "#000000" }
  $bd = if ($cr[3]) { "#00c8ff" } else { "#0077cc" }
  $g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex $bg))), $rp)
  $g.DrawPath((New-Object System.Drawing.Pen((Color-Hex $bd), 1.4)), $rp)
  $g.DrawString($cr[0], $fontCodeB, (New-Object System.Drawing.SolidBrush((Color-Hex "#38d9ff"))), 798, ($ry + 14))
  $g.DrawString($cr[1], $fontCodeB, (New-Object System.Drawing.SolidBrush((Color-Hex "#a8ecff"))), 880, ($ry + 14))
  if ($cr[2] -ne "") {
    $g.DrawString($cr[2], $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#00c8ff"))), 1022, ($ry + 15))
  }
  $ry += 60
}
$c2.Bmp.Save((Join-Path $DocsDir "showcase_contrast.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$c2.G.Dispose(); $c2.Bmp.Dispose()

# ==========================================================================
# 3. showcase_debugger.png — GDB CPU Disassembly, Registers & Backtrace
# ==========================================================================
$c3 = Init-Canvas 1200 740 "#040b18" "#0b224a"
$g = $c3.G
$winPath = New-RoundedPath 44 38 1112 664 18
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#061124"))), $winPath)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#2563eb"), 2)), $winPath)
$g.DrawImage($logoImg, 62, 49, 28, 28)
$g.DrawString("M4++ CPU & GDB Disassembly Window — Live Mutated Register Diff", $fontTitle, (New-Object System.Drawing.SolidBrush((Color-Hex "#eff6ff"))), 100, 51)
$g.DrawLine((New-Object System.Drawing.Pen((Color-Hex "#1d4ed8"), 1)), 45, 87, 1155, 87)

# Left Disassembly Table
$dBox = New-RoundedPath 64 112 676 566 12
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#040b18"))), $dBox)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#1e40af"), 1.5)), $dBox)
$g.DrawString("DISASSEMBLY  —  main(int, char**)  [Intel Syntax]", $fontSub, (New-Object System.Drawing.SolidBrush((Color-Hex "#7dd3fc"))), 84, 130)

$asmLines = @(
  @("0x004015A0", "push   rbp", $false),
  @("0x004015A1", "mov    rbp, rsp", $false),
  @("0x004015A4", "sub    rsp, 0x30", $false),
  @("0x004015A8", "mov    DWORD PTR [rbp-0x4], 0x0", $false),
  @("0x004015AF", "imul   eax, DWORD PTR [rbp-0x4], 0x1F", $false),
  @("=> 0x004015B4", "xor    eax, DWORD PTR [rbp-0x8]    ; active PC", $true),
  @("0x004015B7", "mov    DWORD PTR [rbp-0x4], eax", $false),
  @("0x004015BA", "add    QWORD PTR [rbp-0x10], 0x4", $false),
  @("0x004015BF", "cmp    QWORD PTR [rbp-0x10], rdx", $false),
  @("0x004015C3", "jne    0x4015AF <main+15>", $false),
  @("0x004015C5", "leave", $false),
  @("0x004015C6", "ret", $false)
)
$ay = 172
foreach ($al in $asmLines) {
  if ($al[2]) {
    $tr = New-RoundedPath 78 ($ay - 4) 648 32 6
    $g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#123b7a"))), $tr)
    $g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#38bdf8"), 1.2)), $tr)
  }
  $g.DrawString($al[0], $fontCodeB, (New-Object System.Drawing.SolidBrush((Color-Hex ($(if ($al[2]) { "#7dd3fc" } else { "#5b8fd4" }))))), 88, $ay)
  $g.DrawString($al[1], $(if ($al[2]) { $fontCodeB } else { $fontCode }), (New-Object System.Drawing.SolidBrush((Color-Hex "#eff6ff"))), 248, $ay)
  $ay += 40
}

# Right Stack & Register Diff Panel
$rBox = New-RoundedPath 760 112 376 566 12
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#08162b"))), $rBox)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#1e40af"), 1.5)), $rBox)
$g.DrawString("MUTATED REGISTERS (* = CHANGED)", $fontSub, (New-Object System.Drawing.SolidBrush((Color-Hex "#7dd3fc"))), 780, 130)

$dregs = @(
  @("RAX*", "0x00003E7F", "15999", $true),
  @("RCX*", "0x0000007F", "127", $true),
  @("RDX",  "0x0000001F", "31", $false),
  @("RSP",  "0x005FFAA0", "6290080", $false),
  @("RIP*", "0x004015B4", "4199860", $true)
)
$dy = 168
foreach ($dr in $dregs) {
  $rp = New-RoundedPath 780 $dy 336 42 8
  $g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex ($(if ($dr[3]) { "#123b7a" } else { "#0b1f3d" }))))), $rp)
  $g.DrawPath((New-Object System.Drawing.Pen((Color-Hex ($(if ($dr[3]) { "#38bdf8" } else { "#1e40af" }))), 1.1)), $rp)
  $g.DrawString($dr[0], $fontCodeB, (New-Object System.Drawing.SolidBrush((Color-Hex "#7dd3fc"))), 794, ($dy + 11))
  $g.DrawString($dr[1], $fontCodeB, (New-Object System.Drawing.SolidBrush((Color-Hex "#eff6ff"))), 864, ($dy + 11))
  $g.DrawString($dr[2], $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#93c5fd"))), 1020, ($dy + 12))
  $dy += 52
}

$g.DrawString("CALL STACK BACKTRACE", $fontSub, (New-Object System.Drawing.SolidBrush((Color-Hex "#7dd3fc"))), 780, 444)
$btBox = New-RoundedPath 780 474 336 184 10
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#040b18"))), $btBox)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#1d4ed8"), 1)), $btBox)
$g.DrawString("#0  main()  matrix_solver.cpp:10", $fontCodeB, (New-Object System.Drawing.SolidBrush((Color-Hex "#38bdf8"))), 794, 494)
$g.DrawString("#1  __tmainCRTStartup()  crtexe.c:321", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#bae6fd"))), 794, 528)
$g.DrawString("#2  mainCRTStartup()  crtexe.c:196", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#93c5fd"))), 794, 558)
$g.DrawString("#3  BaseThreadInitThunk()  kernel32", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#60a5fa"))), 794, 588)
$g.DrawString("Double-click frame to jump to source", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#5b82b5"))), 794, 624)

$c3.Bmp.Save((Join-Path $DocsDir "showcase_debugger.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$c3.G.Dispose(); $c3.Bmp.Dispose()

# ==========================================================================
# 4. showcase_installer.png — Cross-Platform Deep-Sapphire Blue Setup Wizard
# ==========================================================================
$c4 = Init-Canvas 1200 740 "#030916" "#0b2452"
$g = $c4.G
$wPath = New-RoundedPath 110 68 980 604 20
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#061124"))), $wPath)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#38bdf8"), 2)), $wPath)

# Left Sidebar
$g.DrawLine((New-Object System.Drawing.Pen((Color-Hex "#1e3a8a"), 1.5)), 382, 68, 382, 672)
$g.DrawImage($logoImg, 138, 102, 54, 54)
$g.DrawString("M4++", $fontTitle, (New-Object System.Drawing.SolidBrush((Color-Hex "#eff6ff"))), 204, 108)
$g.DrawString("v6.4 Setup Wizard", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#93c5fd"))), 204, 132)

$steps = @("1. Welcome & License", "2. Install Options", "3. Installing", "4. Ready to Launch")
$sy = 198
for ($si = 0; $si -lt $steps.Count; $si++) {
  if ($si -eq 0) {
    $sp = New-RoundedPath 132 ($sy - 8) 228 42 10
    $g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#102d63"))), $sp)
    $g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#38bdf8"), 1.4)), $sp)
    $g.DrawString($steps[$si], $fontSub, [System.Drawing.Brushes]::White, 152, ($sy + 4))
  } else {
    $g.DrawString($steps[$si], $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#93c5fd"))), 152, ($sy + 4))
  }
  $sy += 62
}

# Right Hero Card
$heroCard = New-RoundedPath 414 104 646 168 14
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#081938"))), $heroCard)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#1d4ed8"), 1.3)), $heroCard)
$g.DrawImage($logoImg, 440, 134, 104, 104)
$g.DrawString("Welcome to M4++", $fontHero, [System.Drawing.Brushes]::White, 566, 136)
$g.DrawString("Native Deep-Sapphire Setup Wizards & Uninstallers for:", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#bae6fd"))), 568, 182)
$g.DrawString("Windows (.exe)  •  Linux (.run / .deb / .rpm)  •  macOS (.command / .pkg / .dmg)", $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#38bdf8"))), 568, 208)

# Features Card
$featCard = New-RoundedPath 414 294 646 276 14
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#081938"))), $featCard)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#1d4ed8"), 1.3)), $featCard)
$g.DrawString("Unified Cross-Platform C/C++ Studio Features", $fontTitle, (New-Object System.Drawing.SolidBrush((Color-Hex "#eff6ff"))), 442, 318)
$bullets = @(
  "✓  17 Built-In Themes (Signature M4 Sapphire, Pitch-Black Blue High Contrast, Dark & Light)",
  "✓  Live OS Titlebar Coloring (Windows 10/11 DWM, Linux Desktop & macOS Cocoa)",
  "✓  C++17 / C++20 Parallel Compilation, Integrated GDB Debugger & Live Register Diff",
  "✓  Offline Interactive Blue-Glass HTML User Guide & 7-Stop App Options Tour (F1)",
  "✓  Per-User or System-Wide Install with .c/.cpp/.h/.dev File Associations & Uninstaller"
)
$by = 362
foreach ($b in $bullets) {
  $g.DrawString($b, $fontSmall, (New-Object System.Drawing.SolidBrush((Color-Hex "#dbeafe"))), 442, $by)
  $by += 36
}

# Finish Button
$btn = New-RoundedPath 888 594 172 48 10
$g.FillPath((New-Object System.Drawing.SolidBrush((Color-Hex "#2563eb"))), $btn)
$g.DrawPath((New-Object System.Drawing.Pen((Color-Hex "#7dd3fc"), 1.4)), $btn)
$g.DrawString("Finish & Launch", $fontTitle, [System.Drawing.Brushes]::White, 908, 606)

$c4.Bmp.Save((Join-Path $DocsDir "showcase_installer.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$c4.G.Dispose(); $c4.Bmp.Dispose()

$logoImg.Dispose()
Write-Output "Generated all 4 M4++ showcase PNGs and updated Source\Images\screenshot800x600.png."
