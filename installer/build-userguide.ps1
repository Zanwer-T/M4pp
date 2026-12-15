# SPDX-License-Identifier: GPL-2.0-or-later
# Generates the Modern Deep-Sapphire Blue Glassmorphism Offline HTML User Guide & Interactive 7-Stop Options Tour for M4++

param(
    [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$HelpDest = ''
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($HelpDest)) {
    $HelpDest = Join-Path $RepoRoot 'Help'
}
$DocsDest = Join-Path $RepoRoot 'docs'

New-Item -ItemType Directory -Force -Path $HelpDest | Out-Null
New-Item -ItemType Directory -Force -Path $DocsDest | Out-Null

$SvgPath = Join-Path $RepoRoot 'pixmaps\m4pp.svg'
$InlineSvg = ''
if (Test-Path -LiteralPath $SvgPath) {
    $rawSvg = Get-Content -LiteralPath $SvgPath -Raw -Encoding UTF8
    $rawSvg = $rawSvg -replace '<\?xml[^?]*\?>\s*', ''
    $rawSvg = $rawSvg -replace '<!--[\s\S]*?-->\s*', ''
    $rawSvg = $rawSvg -replace 'width="512"\s+height="512"', 'class="brand-svg"'
    $InlineSvg = $rawSvg.Trim()
}

$html = @'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <meta name="color-scheme" content="dark" />
  <meta name="darkreader-lock" />
  <title>M4++ — Interactive User Guide, Tips &amp; Options Tour</title>
  <style>
    :root {
      color-scheme: dark;
      --bg-deep: #030916;
      --bg-surface: rgba(8, 22, 48, 0.56);
      --glass-card: linear-gradient(135deg, rgba(255,255,255,0.085) 0%, rgba(255,255,255,0.025) 50%, rgba(37,99,235,0.11) 100%);
      --glass-card-hover: linear-gradient(135deg, rgba(255,255,255,0.125) 0%, rgba(255,255,255,0.04) 50%, rgba(56,189,248,0.18) 100%);
      --glass-border: rgba(147, 197, 253, 0.22);
      --glass-border-bright: rgba(125, 211, 252, 0.52);
      --blue-core: #2563eb;
      --blue-bright: #38bdf8;
      --blue-ice: #bae6fd;
      --blue-dark: #1d4ed8;
      --text-main: #eff6ff;
      --text-muted: rgba(219, 234, 254, 0.78);
      --text-dim: rgba(147, 197, 253, 0.56);
      --radius-xl: 22px;
      --radius-lg: 16px;
      --radius-md: 12px;
      --shadow-glass: 0 20px 50px rgba(0, 0, 0, 0.58), inset 0 1px 0 rgba(255, 255, 255, 0.20);
    }

    * { box-sizing: border-box; margin: 0; padding: 0; }
    html { scroll-behavior: smooth; }

    body {
      font-family: "Segoe UI Variable Display", "Segoe UI", system-ui, -apple-system, sans-serif;
      background-color: var(--bg-deep);
      color: var(--text-main);
      line-height: 1.62;
      min-height: 100vh;
      overflow-x: hidden;
    }

    ::selection { background: #1d4ed8; color: #ffffff; }

    .ambient-stage {
      position: fixed;
      inset: 0;
      z-index: -2;
      pointer-events: none;
      background:
        radial-gradient(circle at 15% 12%, rgba(37, 99, 235, 0.24), transparent 42%),
        radial-gradient(circle at 85% 24%, rgba(56, 189, 248, 0.18), transparent 40%),
        radial-gradient(circle at 52% 88%, rgba(29, 78, 216, 0.26), transparent 48%),
        #030916;
    }

    .aurora-orb {
      position: absolute;
      border-radius: 50%;
      filter: blur(85px);
      opacity: 0.55;
      animation: drift 16s ease-in-out infinite alternate;
    }
    .orb-1 { width: 480px; height: 480px; background: rgba(37, 99, 235, 0.34); top: -140px; left: -100px; }
    .orb-2 { width: 420px; height: 420px; background: rgba(56, 189, 248, 0.24); top: 28%; right: -120px; animation-duration: 21s; }
    .orb-3 { width: 360px; height: 360px; background: rgba(96, 165, 250, 0.18); bottom: -90px; left: 22%; animation-duration: 18s; }

    .silicon-grid {
      position: fixed;
      inset: 0;
      z-index: -1;
      pointer-events: none;
      background-image:
        linear-gradient(rgba(125, 211, 252, 0.04) 1px, transparent 1px),
        linear-gradient(90deg, rgba(125, 211, 252, 0.04) 1px, transparent 1px);
      background-size: 44px 44px;
      mask-image: radial-gradient(ellipse at center, black 45%, transparent 95%);
    }

    @keyframes drift {
      0%   { transform: translate(0, 0) scale(1); }
      100% { transform: translate(45px, 35px) scale(1.12); }
    }

    .shell { max-width: 1180px; margin: 0 auto; padding: 24px 22px 84px; }

    .topbar {
      position: sticky;
      top: 14px;
      z-index: 60;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 16px;
      padding: 12px 20px;
      border-radius: 18px;
      background: rgba(6, 19, 42, 0.84);
      backdrop-filter: blur(20px);
      -webkit-backdrop-filter: blur(20px);
      border: 1px solid var(--glass-border);
      box-shadow: var(--shadow-glass);
      margin-bottom: 28px;
    }

    .brand { display: flex; align-items: center; gap: 12px; font-weight: 800; font-size: 1.08rem; }
    .brand-svg { width: 36px; height: 36px; filter: drop-shadow(0 0 12px rgba(56, 189, 248, 0.45)); }
    .nav-links { display: flex; flex-wrap: wrap; gap: 10px; }
    .nav-links a {
      color: var(--blue-ice);
      text-decoration: none;
      font-size: 0.9rem;
      font-weight: 600;
      padding: 6px 12px;
      border-radius: 10px;
      transition: background 0.18s ease, color 0.18s ease;
    }
    .nav-links a:hover { background: rgba(37, 99, 235, 0.30); color: #ffffff; }

    .hero {
      display: grid;
      grid-template-columns: auto 1fr;
      gap: 28px;
      align-items: center;
      padding: 36px;
      border-radius: var(--radius-xl);
      background: var(--glass-card);
      border: 1px solid var(--glass-border);
      box-shadow: var(--shadow-glass);
      margin-bottom: 30px;
    }
    .hero .brand-svg { width: 116px; height: 116px; }
    .badge-row { display: flex; flex-wrap: wrap; gap: 8px; margin-bottom: 12px; }
    .pill {
      display: inline-flex;
      align-items: center;
      gap: 6px;
      padding: 4px 12px;
      border-radius: 999px;
      font-size: 0.78rem;
      font-weight: 700;
      color: var(--blue-ice);
      background: rgba(37, 99, 235, 0.24);
      border: 1px solid rgba(56, 189, 248, 0.36);
    }
    h1 { font-size: clamp(1.8rem, 3vw, 2.6rem); line-height: 1.15; margin-bottom: 10px; }
    .hero p { color: var(--text-muted); max-width: 72ch; margin-bottom: 18px; }
    .cta-row { display: flex; flex-wrap: wrap; gap: 12px; }
    .btn {
      cursor: pointer;
      border: 1px solid var(--glass-border-bright);
      background: linear-gradient(135deg, #2563eb, #1d4ed8);
      color: #ffffff;
      font-weight: 700;
      font-size: 0.94rem;
      padding: 10px 20px;
      border-radius: 12px;
      text-decoration: none;
      transition: transform 0.15s ease, box-shadow 0.15s ease;
    }
    .btn:hover { transform: translateY(-1px); box-shadow: 0 8px 24px rgba(37, 99, 235, 0.45); }
    .btn-ghost { background: rgba(12, 34, 72, 0.65); color: var(--blue-ice); }

    section { margin-top: 34px; }
    h2 {
      font-size: 1.45rem;
      margin-bottom: 14px;
      color: #ffffff;
      display: flex;
      align-items: center;
      gap: 10px;
    }
    h2::before {
      content: "";
      width: 6px;
      height: 22px;
      border-radius: 4px;
      background: linear-gradient(180deg, #38bdf8, #1d4ed8);
    }

    .glass-box {
      padding: 24px;
      border-radius: var(--radius-lg);
      background: var(--glass-card);
      border: 1px solid var(--glass-border);
      box-shadow: var(--shadow-glass);
    }

    /* Interactive 7-Stop Options Tour */
    .tour-header { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 12px; margin-bottom: 18px; }
    .tour-dots { display: flex; flex-wrap: wrap; gap: 8px; }
    .tour-dot {
      cursor: pointer;
      border: 1px solid var(--glass-border);
      background: rgba(8, 24, 54, 0.72);
      color: var(--blue-ice);
      padding: 6px 12px;
      border-radius: 10px;
      font-size: 0.84rem;
      font-weight: 700;
    }
    .tour-dot.active {
      background: linear-gradient(135deg, #2563eb, #0284c7);
      border-color: #7dd3fc;
      color: #ffffff;
    }
    .tour-stage {
      display: grid;
      grid-template-columns: 1.15fr 0.85fr;
      gap: 20px;
      align-items: stretch;
    }
    .tour-card {
      padding: 20px;
      border-radius: var(--radius-md);
      background: rgba(4, 13, 30, 0.72);
      border: 1px solid rgba(56, 189, 248, 0.28);
    }
    .tour-card h3 { color: var(--blue-bright); margin-bottom: 8px; font-size: 1.18rem; }
    .tour-card p { color: var(--text-muted); margin-bottom: 12px; }
    .tour-path {
      display: inline-block;
      font-family: Consolas, monospace;
      font-size: 0.86rem;
      color: #ffffff;
      background: rgba(29, 78, 216, 0.38);
      border: 1px solid rgba(96, 165, 250, 0.45);
      padding: 5px 10px;
      border-radius: 8px;
      margin-bottom: 12px;
    }
    .tour-code {
      font-family: Consolas, monospace;
      font-size: 0.86rem;
      line-height: 1.55;
      color: #dbeafe;
      background: #040b18;
      border: 1px solid rgba(29, 78, 216, 0.55);
      border-radius: 10px;
      padding: 14px;
      white-space: pre-wrap;
    }
    .tour-controls { display: flex; justify-content: space-between; margin-top: 16px; }

    /* Filterable Pro Tips */
    .filter-bar { display: flex; flex-wrap: wrap; gap: 10px; margin-bottom: 16px; }
    .search-input {
      flex: 1 1 260px;
      background: rgba(4, 11, 24, 0.88);
      color: #eff6ff;
      border: 1px solid var(--glass-border);
      border-radius: 10px;
      padding: 10px 14px;
      font-size: 0.94rem;
      outline: none;
    }
    .search-input:focus { border-color: var(--blue-bright); }
    .tag-btn {
      cursor: pointer;
      padding: 8px 14px;
      border-radius: 10px;
      border: 1px solid var(--glass-border);
      background: rgba(9, 25, 56, 0.72);
      color: var(--blue-ice);
      font-weight: 600;
      font-size: 0.84rem;
    }
    .tag-btn.active { background: #1d4ed8; border-color: #7dd3fc; color: #ffffff; }

    .grid-3 { display: grid; grid-template-columns: repeat(auto-fit, minmax(290px, 1fr)); gap: 16px; }
    .tip-card {
      padding: 18px;
      border-radius: var(--radius-md);
      background: rgba(5, 16, 36, 0.74);
      border: 1px solid var(--glass-border);
      transition: border-color 0.18s ease, transform 0.18s ease;
    }
    .tip-card:hover { border-color: var(--glass-border-bright); transform: translateY(-2px); }
    .tip-cat { font-size: 0.74rem; font-weight: 800; text-transform: uppercase; letter-spacing: 0.08em; color: var(--blue-bright); margin-bottom: 6px; }
    .tip-card h3 { font-size: 1.04rem; margin-bottom: 6px; }
    .tip-card p { font-size: 0.9rem; color: var(--text-muted); }

    /* Tables */
    table { width: 100%; border-collapse: collapse; font-size: 0.92rem; }
    th, td { text-align: left; padding: 11px 14px; border-bottom: 1px solid rgba(147, 197, 253, 0.16); }
    th { color: var(--blue-bright); font-weight: 700; background: rgba(10, 30, 68, 0.55); }
    kbd {
      display: inline-block;
      padding: 2px 8px;
      font-family: Consolas, monospace;
      font-size: 0.84rem;
      color: #ffffff;
      background: rgba(29, 78, 216, 0.45);
      border: 1px solid rgba(125, 211, 252, 0.45);
      border-radius: 6px;
    }
    .swatch { display: inline-block; width: 14px; height: 14px; border-radius: 4px; vertical-align: middle; margin-right: 6px; border: 1px solid rgba(255,255,255,0.35); }

    footer { margin-top: 48px; text-align: center; color: var(--text-dim); font-size: 0.86rem; }

    @media (max-width: 820px) {
      .hero, .tour-stage { grid-template-columns: 1fr; }
    }
  </style>
</head>
<body>
  <div class="ambient-stage">
    <div class="aurora-orb orb-1"></div>
    <div class="aurora-orb orb-2"></div>
    <div class="aurora-orb orb-3"></div>
  </div>
  <div class="silicon-grid"></div>

  <div class="shell">
    <header class="topbar">
      <div class="brand">__INLINE_SVG__<span>M4++ Interactive User Guide</span></div>
      <nav class="nav-links">
        <a href="#tour">7-Stop Tour</a>
        <a href="#tips">Pro Tips</a>
        <a href="#themes">25 Themes</a>
        <a href="#shortcuts">Shortcuts</a>
        <a href="#reference">C/C++ &amp; GDB</a>
      </nav>
    </header>

    <section class="hero">
      <div>__INLINE_SVG__</div>
      <div>
        <div class="badge-row">
          <span class="pill">M4++ v6.4.2</span>
          <span class="pill">Toggleable Vim Mode</span>
          <span class="pill">25 Built-In Themes</span>
          <span class="pill">Top 10 Famous Themes</span>
          <span class="pill">DWM Titlebar Sync</span>
        </div>
        <h1>Master M4++ Deep Sapphire Studio</h1>
        <p>
          Welcome to the offline interactive handbook for <strong>M4++</strong> — a fast, native C/C++ IDE
          re-engineered with the majority-blue <strong>M4</strong> crystal glass identity, pure <code>#000000</code>
          electric-blue <strong>High Contrast</strong> mode, live mutated CPU register diff tracking,
          persistent font zoom, and cross-platform blue-glass setup wizards.
        </p>
        <div class="cta-row">
          <a class="btn" href="#tour">Start 7-Stop Options Tour</a>
          <a class="btn btn-ghost" href="#shortcuts">Keyboard Shortcuts</a>
        </div>
      </div>
    </section>

    <section id="tour">
      <h2>Interactive 7-Stop App Options Tour</h2>
      <div class="glass-box">
        <div class="tour-header">
          <div class="tour-dots" id="tourDots"></div>
          <span class="pill" id="tourCounter">Stop 1 of 7</span>
        </div>
        <div class="tour-stage">
          <div class="tour-card">
            <div class="tour-path" id="tourPath">View → Theme → M4</div>
            <h3 id="tourTitle">1. Signature M4 Deep Sapphire Theme</h3>
            <p id="tourBody"></p>
            <div class="tour-controls">
              <button class="btn btn-ghost" id="tourPrev" type="button">← Previous</button>
              <button class="btn" id="tourNext" type="button">Next Stop →</button>
            </div>
          </div>
          <div class="tour-card">
            <div class="tip-cat">Live Setting &amp; Workflow Preview</div>
            <pre class="tour-code" id="tourSnippet"></pre>
          </div>
        </div>
      </div>
    </section>

    <section id="tips">
      <h2>Filterable M4++ Pro Tips</h2>
      <div class="glass-box">
        <div class="filter-bar">
          <input id="tipSearch" class="search-input" type="search" placeholder="Filter tips by keyword (e.g. GDB, C++20, zoom, theme, DWM, AStyle)..." />
          <button class="tag-btn active" data-cat="all" type="button">All</button>
          <button class="tag-btn" data-cat="themes" type="button">Themes</button>
          <button class="tag-btn" data-cat="editor" type="button">Editor</button>
          <button class="tag-btn" data-cat="build" type="button">Compiler</button>
          <button class="tag-btn" data-cat="debug" type="button">GDB Debug</button>
        </div>
        <div class="grid-3" id="tipsGrid"></div>
      </div>
    </section>

    <section id="themes">
      <h2>25 Built-In Themes in Settings &amp; Quick Switcher in View → Theme</h2>
      <div class="glass-box">
        <table>
          <thead>
            <tr><th>Group</th><th>Theme Name</th><th>Quick Menu (<code>View → Theme</code>)</th><th>Settings (<code>Tools → Environment Options</code>)</th></tr>
          </thead>
          <tbody>
            <tr><td>Signature &amp; Core</td><td><span class="swatch" style="background:#040b18"></span><span class="swatch" style="background:#38bdf8"></span><strong>M4++</strong>, <strong>Light</strong>, <strong>Dark</strong></td><td>Yes (Direct Quick Change)</td><td>Yes</td></tr>
            <tr><td>Top 10 Famous</td><td><span class="swatch" style="background:#282c34"></span><span class="swatch" style="background:#bd93f9"></span><strong>One Dark Pro</strong>, <strong>Dracula</strong>, <strong>Tokyo Night</strong>, <strong>Catppuccin</strong>, <strong>GitHub Theme</strong>, <strong>Gruvbox</strong>, <strong>Nord</strong>, <strong>Monokai Pro</strong>, <strong>Solarized</strong>, <strong>Night Owl</strong></td><td>Yes (Direct Quick Change)</td><td>Yes</td></tr>
            <tr><td>System &amp; Accessibility</td><td><span class="swatch" style="background:#000000"></span><span class="swatch" style="background:#38d9ff"></span><strong>System</strong> (OS Adaptive), <strong>High Contrast</strong> (Pure <code>#000000</code> Electric Blue)</td><td>Via <em>All Themes in Settings...</em></td><td>Yes</td></tr>
            <tr><td>10 Studio Presets</td><td>Midnight Blue, Amber Terminal, Solarized Light, Forest, Plum, Rosewood, Arctic, Coffee, Phosphor Green, Paper Sepia</td><td>Via <em>All Themes in Settings...</em></td><td>Yes</td></tr>
          </tbody>
        </table>
      </div>
    </section>

    <section id="shortcuts">
      <h2>Essential Keyboard Shortcuts</h2>
      <div class="glass-box">
        <table>
          <thead>
            <tr><th>Action</th><th>Shortcut</th><th>Action</th><th>Shortcut</th></tr>
          </thead>
          <tbody>
            <tr><td>Compile Current File / Project</td><td><kbd>F9</kbd></td><td>Toggle Breakpoint</td><td><kbd>Ctrl + F5</kbd></td></tr>
            <tr><td>Run Executable</td><td><kbd>F10</kbd></td><td>Start GDB Debugger</td><td><kbd>F5</kbd></td></tr>
            <tr><td>Compile &amp; Run</td><td><kbd>F11</kbd></td><td>Step Next Line / Step Into</td><td><kbd>F7</kbd> / <kbd>F8</kbd></td></tr>
            <tr><td>Rebuild All (Parallel Make)</td><td><kbd>F12</kbd></td><td>Zoom Editor Font Size</td><td><kbd>Ctrl + Scroll</kbd> / <kbd>Ctrl + +</kbd> / <kbd>Ctrl + -</kbd></td></tr>
            <tr><td>Reset Editor Font Size</td><td><kbd>Ctrl + 0</kbd></td><td>Toggle Vim Mode (ON / OFF)</td><td><kbd>Ctrl + Alt + V</kbd></td></tr>
            <tr><td>Toggle Explorer / Messages</td><td><kbd>Ctrl + Alt + E</kbd> / <kbd>M</kbd></td><td>Open Interactive User Guide</td><td><kbd>F1</kbd></td></tr>
          </tbody>
        </table>
      </div>
    </section>

    <section id="reference">
      <h2>C/C++ Compiler &amp; GDB Quick Reference</h2>
      <div class="grid-3">
        <div class="tip-card">
          <div class="tip-cat">Compiler Flags</div>
          <h3>Recommended C++20 Build Flags</h3>
          <p><code>-std=c++20 -Wall -Wextra -Wpedantic -O2</code> for release builds, and <code>-g3 -O0</code> for crisp GDB debugging symbols.</p>
        </div>
        <div class="tip-card">
          <div class="tip-cat">GDB Debugger</div>
          <h3>Live CPU Register Diff</h3>
          <p>Open <strong>Debug → View CPU Window</strong> to inspect live x86/x64 disassembly, backtrace frames, and blue-highlighted <code>*</code> mutated registers on every step.</p>
        </div>
        <div class="tip-card">
          <div class="tip-cat">Portable Config</div>
          <h3>Preferences &amp; Themes Storage</h3>
          <p>Theme and font zoom preferences persist automatically in <code>%APPDATA%\M4++\preferences.ini</code> (or <code>config\preferences.ini</code> when launched with <code>-portable</code>).</p>
        </div>
      </div>
    </section>

    <footer>
      M4++ Deep Sapphire Edition • Built on Dev-C++ Heritage • Free Software under GPL-2.0-or-later
    </footer>
  </div>

  <script>
    const tourStops = [
      {
        label: "1. M4++ & Top 10",
        path: "View → Theme (Quick Switch) • Tools → Environment Options → Appearance (All 25)",
        title: "1. Quick-Change Themes & Full Settings Theme Picker",
        body: "Use View → Theme to instantly switch between M4++, Light, Dark, and all 10 most famous themes (One Dark Pro, Dracula, Tokyo Night, Catppuccin, GitHub Theme, Gruvbox, Nord, Monokai Pro, Solarized, Night Owl). Open Tools → Environment Options (General or Appearance tab) to browse all 25 built-in themes including System, High Contrast, and 10 Studio Presets.",
        code: "[Appearance]\nTheme=m4\n\n// Quick Change: M4++, Light, Dark + Top 10 Famous Themes\n// Settings: All 25 unified themes with live DWM titlebar sync."
      },
      {
        label: "2. High Contrast",
        path: "View → Theme → High Contrast",
        title: "2. Pure #000000 Pitch-Black Electric Blue",
        body: "Designed for OLED monitors and maximum visual separation: pure #000000 background across canvas, gutter, and native DWM titlebar paired with razor-sharp electric cyan-blue (#5ce1ff / #00c8ff) tokens and inverted high-contrast selections.",
        code: "Canvas:     #000000 (Pure Black)\nForeground: #5ce1ff (Electric Sky)\nSelection:  #00c8ff bg / #000000 fg\nDWM Border: #0099ff"
      },
      {
        label: "3. Font & Zoom",
        path: "View → Zoom In / Out / Reset Zoom",
        title: "3. Persistent Ctrl+Scroll & Ctrl+± Zoom",
        body: "Zoom code and gutter fonts smoothly with Ctrl+Scroll, Ctrl++, Ctrl+-, or Ctrl+0. Unlike stock Dev-C++, M4++ saves your exact font family and point size (6–72 pt) into preferences.ini so every restart restores your exact comfort level.",
        code: "[Editor]\nFontName=Consolas\nFontSize=12\n\n// Synced across all open editor tabs & gutter."
      },
      {
        label: "4. Parallel Build",
        path: "Tools → Compiler Options → Settings",
        title: "4. Multi-Core Parallel C++17 / C++20 Builds",
        body: "M4++ drives MinGW-w64 / TDM-GCC with parallel MAKE jobs enabled by default, drastically reducing compile times for multi-file C++ projects while keeping full warning diagnostics clickable in the bottom Compile Log.",
        code: "g++.exe -std=c++20 -O2 -Wall -Wextra main.cpp -o app.exe\nmingw32-make.exe -f Makefile.win -j8"
      },
      {
        label: "5. GDB CPU Diff",
        path: "Debug → View CPU Window",
        title: "5. Live Mutated CPU Register Diff Highlighting",
        body: "While stepping through code with GDB (F7 / F8), M4++ tracks previous CPU register snapshots and marks every mutated register with an asterisk (*) and a live sapphire accent highlight for instant hardware-style register diff feedback.",
        code: "RAX*  0x00003E7F  (mutated on last step)\nRCX*  0x0000007F  (mutated on last step)\nRIP*  0x004015B4  => xor eax, [rbp-0x8]"
      },
      {
        label: "6. Keybindings",
        path: "View → Keybindings... (or Tools → Configure Shortcuts)",
        title: "6. Full Custom Keyboard Shortcuts",
        body: "Open the Keybindings configurator directly from the View menu to remap any compile, debug, formatting, or navigation shortcut. All changes persist cleanly in your M4++ config directory.",
        code: "F9        Compile\nF10       Run\nF11       Compile & Run\nF5 / F7   Debug / Step Over\nCtrl+B    Class Browser / Breakpoint"
      },
      {
        label: "7. Format & Portable",
        path: "AStyle / Clang-Format & -portable Mode",
        title: "7. Built-In Formatting & Relocatable Portable Mode",
        body: "Format C/C++ code in one click with bundled AStyle or Clang-Format, and carry M4++ on a USB drive using the -portable switch — M4Paths automatically resolves Help, Themes, and config relative to the executable.",
        code: "M4++.exe -portable\n-> Config: <root>\\config\\preferences.ini\n-> Themes: <root>\\Themes\\*.syntax\n-> Guide:  <root>\\Help\\userguide.htm"
      }
    ];

    const tips = [
      { cat: "themes", title: "Instant View → Theme Switching", text: "No restart required: every open tab, syntax scheme, SVG toolbar icon tint, and native Win32 DWM titlebar updates immediately." },
      { cat: "themes", title: "Export Custom .syntax Palettes", text: "Save your customized syntax palette in Tools → Editor Options → Colors; M4++ scans both your config folder and Themes/." },
      { cat: "editor", title: "Toggleable Native Vim Mode", text: "Click the bottom-right VIM pill, press Ctrl+Alt+V, or use View → Vim Mode to toggle Vim modal editing ON/OFF anytime (Normal, Insert, Visual, Replace, :w/:q, /search, text objects like ciw and di\")." },
      { cat: "editor", title: "Ctrl+Scroll Zoom Syncs All Tabs", text: "Hold Ctrl and scroll to resize both code and line-number gutter fonts across all open documents and persist to preferences.ini." },
      { cat: "editor", title: "Header / Source Quick Swap", text: "Press Shift+Ctrl+H (View → Swap Header/Source) to jump immediately between .h/.hpp and .c/.cpp pairs." },
      { cat: "editor", title: "One-Click AStyle Formatting", text: "Configure indentation, pointer alignment, and brace style under AStyle → Formatting Options for consistent C++ code." },
      { cat: "build", title: "Compile & Run in One Key", text: "Press F11 to compile modified units in parallel and launch your program immediately inside a paused console window." },
      { cat: "build", title: "Check Syntax Without Linking", text: "Use Execute → Syntax Check (-fsyntax-only) for ultra-fast feedback on template and header errors." },
      { cat: "debug", title: "Watch Expressions & Hover Eval", text: "Hover over any variable while paused at a breakpoint to inspect live values directly from GDB." },
      { cat: "debug", title: "Blue Register Diffs in CPU Window", text: "Open Debug → View CPU Window to watch mutated CPU registers light up with * and sapphire highlighting on every single step." }
    ];

    let currentStop = 0;
    const dotsEl = document.getElementById("tourDots");
    function renderTour() {
      const s = tourStops[currentStop];
      document.getElementById("tourPath").textContent = s.path;
      document.getElementById("tourTitle").textContent = s.title;
      document.getElementById("tourBody").textContent = s.body;
      document.getElementById("tourSnippet").textContent = s.code;
      document.getElementById("tourCounter").textContent = `Stop ${currentStop + 1} of ${tourStops.length}`;
      dotsEl.innerHTML = "";
      tourStops.forEach((st, idx) => {
        const b = document.createElement("button");
        b.type = "button";
        b.className = "tour-dot" + (idx === currentStop ? " active" : "");
        b.textContent = st.label;
        b.onclick = () => { currentStop = idx; renderTour(); };
        dotsEl.appendChild(b);
      });
    }
    document.getElementById("tourPrev").onclick = () => { currentStop = (currentStop + tourStops.length - 1) % tourStops.length; renderTour(); };
    document.getElementById("tourNext").onclick = () => { currentStop = (currentStop + 1) % tourStops.length; renderTour(); };
    renderTour();

    let activeCat = "all";
    const tipsGrid = document.getElementById("tipsGrid");
    const tipSearch = document.getElementById("tipSearch");
    function renderTips() {
      const q = tipSearch.value.trim().toLowerCase();
      tipsGrid.innerHTML = "";
      tips.filter(t => (activeCat === "all" || t.cat === activeCat) && (!q || (t.title + " " + t.text + " " + t.cat).toLowerCase().includes(q)))
        .forEach(t => {
          const card = document.createElement("div");
          card.className = "tip-card";
          card.innerHTML = `<div class="tip-cat">${t.cat}</div><h3>${t.title}</h3><p>${t.text}</p>`;
          tipsGrid.appendChild(card);
        });
    }
    tipSearch.addEventListener("input", renderTips);
    document.querySelectorAll(".tag-btn").forEach(btn => {
      btn.onclick = () => {
        document.querySelectorAll(".tag-btn").forEach(b => b.classList.remove("active"));
        btn.classList.add("active");
        activeCat = btn.dataset.cat;
        renderTips();
      };
    });
    renderTips();
  </script>
</body>
</html>
'@

$finalHtml = $html.Replace('__INLINE_SVG__', $InlineSvg)
$HelpOut = Join-Path $HelpDest 'userguide.htm'
$DocsOut = Join-Path $DocsDest 'userguide.htm'
[System.IO.File]::WriteAllText($HelpOut, $finalHtml, [System.Text.UTF8Encoding]::new($false))
[System.IO.File]::WriteAllText($DocsOut, $finalHtml, [System.Text.UTF8Encoding]::new($false))
Write-Host "==> Generated offline interactive HTML User Guide:"
Write-Host "    $HelpOut"
Write-Host "    $DocsOut"
