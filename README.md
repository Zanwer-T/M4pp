<div align="center">

<img src="docs/logo.png" alt="M4++ Logo" width="136" height="136" />

# M4++

**Modern Native C & C++ Studio, Parallel GCC Compiler & Live GDB Debugger**

[![Version](https://img.shields.io/badge/version-6.4.2-2563eb?style=for-the-badge)](https://github.com/Zanwer-T/M4pp/releases/latest)
[![Platforms](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20macOS-1d4ed8?style=for-the-badge)](#cross-platform-installers)
[![Themes](https://img.shields.io/badge/themes-25%20Built--In-0284c7?style=for-the-badge)](#25-built-in-themes-settings--quick-change)
[![License](https://img.shields.io/badge/license-GPL--2.0%2B-1e3a8a?style=for-the-badge)](LICENSE)

[**⬇ Download Installers**](https://github.com/Zanwer-T/M4pp/releases/latest) · [**🌐 Live Website & Theme Studio**](https://zanwer-t.github.io/M4pp/) · [**📘 Interactive User Guide**](https://zanwer-t.github.io/M4pp/userguide.htm) · [**🎨 Theme Matrix**](#25-built-in-themes-settings--quick-change) · [**⌨️ Keyboard Shortcuts**](#keyboard-shortcuts) · [**🛠 Build from Source**](#building-from-source)

</div>

---

## Overview

**M4++** is a fast, native desktop C & C++ Integrated Development Environment built upon the official **Embarcadero Dev-C++** codebase and re-engineered with a **deep-sapphire blue crystal visual identity**. Carrying every architectural upgrade introduced in the ZT47 studio lineage into a majority-blue C/C++ workbench, M4++ delivers:

- **Toggleable Native Vim Mode (`Ctrl+Alt+V` / 1-Click Status Pill / `View → Vim Mode`)**: Turn Vim modal editing ON or OFF instantaneously with zero interference when off. Supports **Normal** (block caret), **Insert**, **Visual (`v`) / Visual-Line (`V`)**, **Replace (`R`)**, counts (`5j`, `2dd`, `3yy`), text objects (`ciw`, `di"`, `yi(`), linewise/charwise clipboard `p`/`P`, `/search`, `u`/`Ctrl+R`, and Ex commands (`:w`, `:wa`, `:q`, `:wq`, `:<line>`, `:vim off`).
- **JetBrains-Style New UI & Signature Royal-Blue Identity** featuring a slim Run-Widget toolbar (compact tiered borderless buttons + auto-hiding idle debug steppers), upright centered icon-only left Tool Window Stripe with dynamic panel titles, flat accent-underlined tabs, ultra-slim borderless status bar, vector tab close `×` buttons, and hideable Explorer & Messages dock panels (`Ctrl+Alt+E` / `Ctrl+Alt+M`).
- **Ultra-Lightweight Native Memory Footprint (~10–30 MB Resident RAM)** via immediate C++ parser buffer release, string-interned AST nodes, lazy file-tree root loading, bounded pixmap/icon/log caches, and idle OS heap compaction — with zero functionality removed.
- **25 Built-In Themes with Instant Cached Switching (~150 ms)** in Settings (`Tools → Options → Environment → Appearance`) & Quick Change Menu (`View → Theme`): **System**, **Light**, **Dark**, **High Contrast**, **M4++**, all **Top 10 Famous Themes** (*One Dark Pro*, *Dracula*, *Tokyo Night*, *Catppuccin*, *GitHub Theme*, *Gruvbox*, *Nord*, *Monokai Pro*, *Solarized*, *Night Owl*), and 10 Studio Presets.
- **Native Theme-Synced Window Titlebars** via Windows 10/11 Win32 DWM (`DWMWA_USE_IMMERSIVE_DARK_MODE`, `DWMWA_CAPTION_COLOR`, `DWMWA_TEXT_COLOR`, `DWMWA_BORDER_COLOR`) plus Windows 11 Taskbar `SHGetPropertyStoreForWindow` icon & `AppUserModelID` binding.
- **Live GDB Register Diff & Disassembly Inspector** highlighting mutated CPU registers (`*`) in sapphire blue on every single-step inside the CPU window.
- **Persistent Editor Zoom (`Ctrl+Scroll` / `Ctrl++` / `Ctrl+-` / `Ctrl+0`)**, relocatable portable mode (`M4Paths.pas`), customizable keyboard shortcuts (`View → Keybindings...`), and parallel C++17 / C++20 MinGW/TDM-GCC builds.
- **Offline Blue-Glass Interactive HTML User Guide (`F1`)** featuring filterable C/C++ pro tips, GCC/GDB reference cards, and an interactive **7-Stop App Options Tour**.

---

## Cross-Platform Installers (v6.4.2)

Every platform ships with the latest **v6.4.2** JetBrains-style workbench (toggleable native Vim Mode, upright icon stripe & ultra-lightweight RAM engine), matching **deep-sapphire blue 4-step Graphical Setup Wizard**, and dedicated **Uninstaller**:

| Operating System | Installer Package | Architecture & Package Formats | Direct Download |
| :--- | :--- | :--- | :--- |
| **Windows 10 / 11** | `M4++-Installer.exe` | `x64` standalone blue-glass WPF Acrylic Setup Wizard + `Uninstall-M4++.exe` (zero missing DLLs, Current User or All Users scope, `.c/.cpp/.h/.hpp/.dev` associations, PATH, silent CLI) | [**⬇ Download `.exe` (32.1 MB)**](https://github.com/Zanwer-T/M4pp/releases/latest/download/M4++-Installer.exe) |
| **Linux** | `M4++-Linux-Installer.run` | Deep-sapphire GTK3 GUI Setup Wizard supporting rootless `~/.local` install **or** automatic native **`.deb`** (Ubuntu/Debian) & **`.rpm`** (Fedora/RHEL/openSUSE) package build & install | [**⬇ Download `.run` (9.0 MB)**](https://github.com/Zanwer-T/M4pp/releases/latest/download/M4++-Linux-Installer.run) |
| **macOS** | `M4++-macOS-Installer.command` | Finder double-clickable blue-glass Setup Wizard for **Apple Silicon (`arm64`)** & **Intel (`x86_64`)** — installs `M4++.app` with Retina `m4pp.icns`, or exports native **`.pkg`** & **`.dmg`** | [**⬇ Download `.command` (9.0 MB)**](https://github.com/Zanwer-T/M4pp/releases/latest/download/M4++-macOS-Installer.command) |

### Quick Install Commands

<details>
<summary><strong>Windows (GUI or Silent CLI)</strong></summary>

Double-click `M4++-Installer.exe` to launch the deep-sapphire graphical wizard, or run silently from PowerShell / CMD:

```powershell
# Default per-user silent install (%LOCALAPPDATA%\Programs\M4++)
.\M4++-Installer.exe /SILENT

# System-wide install with .c/.cpp/.h/.dev associations and PATH registration
.\M4++-Installer.exe /SILENT /ALLUSERS /ASSOC /ADDPATH
```
</details>

<details>
<summary><strong>Linux (GUI Setup Wizard, .deb, or .rpm)</strong></summary>

```bash
chmod +x M4++-Linux-Installer.run

# Launch the deep-sapphire GTK3 Graphical Setup Wizard
./M4++-Linux-Installer.run

# Or build standalone native .deb (Debian/Ubuntu) & .rpm (Fedora/RHEL/openSUSE) packages
./M4++-Linux-Installer.run --build-packages
```
</details>

<details>
<summary><strong>macOS (Finder GUI Wizard, .app, .pkg, or .dmg)</strong></summary>

Double-click `M4++-macOS-Installer.command` in **Finder**, or run from Terminal:

```bash
chmod +x M4++-macOS-Installer.command

# Launch the deep-sapphire macOS Setup Wizard (/Applications or ~/Applications)
./M4++-macOS-Installer.command

# Or export standalone M4++.pkg Wizard & M4++.dmg Disk Image
./M4++-macOS-Installer.command --build-pkg-dmg
```
</details>

---

## Workbench Highlights

| Dark Mode — JetBrains-Style UI & Vim Normal | Light Mode — JetBrains-Style Workbench |
| :---: | :---: |
| ![M4++ Dark Mode Workbench](docs/showcase_dark.png) | ![M4++ Light Mode Workbench](docs/showcase_light.png) |
| **Signature M4++ Deep Sapphire & Vim Visual** | **Cross-Platform Deep-Sapphire Setup Wizard (v6.4.2)** |
| ![M4++ Deep Sapphire Workbench](docs/showcase_m4.png) | ![Cross-Platform Setup Wizard](docs/showcase_installer.png) |

---

## 25 Built-In Themes (Settings & Quick Change)

- **Quick Change (`View → Theme`)**: Switch live between **System**, **Light**, **Dark**, **High Contrast**, **M4++**, and all **10 Famous Themes**, plus a direct **All Themes in Settings...** shortcut.
- **Full Theme Picker (`Tools → Options → Environment → Appearance → Theme`)**: Access all **25 built-in themes** in clean order (**System**, **Light**, **Dark**, **High Contrast**, **M4++**, the **10 Famous Themes**, and all **10 Studio Presets**) with rounded UI controls, clearly visible button borders, and live native OS titlebar sync.

| Group | Theme Names | Quick Menu (`View → Theme`) | Settings (`Options → Appearance`) |
| :--- | :--- | :---: | :---: |
| **Core Themes (1–5)** | **System**, **Light**, **Dark**, **High Contrast** (`#000000` + Electric Blue), **M4++** (Deep Sapphire `#071630` / `#3b82f6`) | Yes | Yes |
| **Top 10 Famous Themes (6–15)** | **One Dark Pro**, **Dracula**, **Tokyo Night**, **Catppuccin**, **GitHub Theme**, **Gruvbox**, **Nord**, **Monokai Pro**, **Solarized**, **Night Owl** | Yes | Yes |
| **10 Studio Presets (16–25)** | *Midnight Blue*, *Amber Terminal*, *Solarized Light*, *Forest*, *Plum*, *Rosewood*, *Arctic*, *Coffee*, *Phosphor Green*, *Paper Sepia* | Via *All Themes in Settings...* | Yes |

---

## Keyboard Shortcuts

| Action | Shortcut | Action | Shortcut |
| :--- | :--- | :--- | :--- |
| **Compile** | `F9` | **Toggle Breakpoint** | `Ctrl + F5` |
| **Run** | `F10` | **Start Debugger (GDB)** | `F5` |
| **Compile & Run** | `F11` | **Step Over / Step Into** | `F7` / `F8` |
| **Rebuild All** | `F12` | **Zoom Editor Font Size** | `Ctrl + Scroll` / `Ctrl + +` / `Ctrl + -` |
| **Toggle Vim Mode (ON / OFF)** | `Ctrl + Alt + V` | **Toggle Explorer / Messages** | `Ctrl + Alt + E` / `M` |
| **Reset Zoom** | `Ctrl + 0` | **Interactive User Guide & Tour** | `F1` |

---

## Building from Source

### 1. Compiling the Native Delphi Executable (`M4++.exe`)
M4++ is built on the Embarcadero Dev-C++ VCL codebase (`Source\devcpp.dpr` / `Source\devcpp.dproj`):
1. Open `Source\devcpp.dproj` in **Embarcadero Delphi 10.4+ / RAD Studio** (or build via RAD Studio MSBuild `rsvars.bat` + `msbuild Source\devcpp.dproj /p:Config=Release /p:Platform=Win32`).
2. Run `Source\CompileResources.bat` if you modify `DefaultFiles.rc`, `Icons.rc`, or `m4pp.rc`.

### 2. Rebuilding Assets, User Guide & Cross-Platform Installers
- **Regenerate SVG → PNG / ICO / ICNS & 25 Theme Files**:
  ```powershell
  python .\installer\generate-icons.py
  python .\installer\generate-themes.py
  powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\generate-showcase-images.ps1
  powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\build-userguide.ps1
  ```
- **Windows (`.exe` + cross-platform `.run` & `.command` wizards)**:
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\build-installer.ps1
  powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\build-cross-installers.ps1
  ```
- **Linux Native `.deb` & `.rpm` Packages**:
  ```bash
  ./installer/linux/build-linux-packages.sh
  ```
- **macOS Native `.app`, `.pkg` Wizard & `.dmg` Disk Image**:
  ```bash
  ./installer/macos/build-macos-packages.sh
  ```
- **GitHub Actions Multi-OS CI**: [`.github/workflows/build-all-installers.yml`](.github/workflows/build-all-installers.yml) builds Windows, Linux, and macOS packages automatically on tag push or manual dispatch.

---

## Repository Structure

```text
├── Source/               # Delphi IDE source, M4Theme.pas (25 themes + DWM), M4Keybinds.pas, M4Paths.pas & RC assets
├── Themes/               # 25 ready-to-load M4++ .syntax color schemes (M4 sapphire, Top 10 famous & 10 studio presets)
├── data/styles/          # Companion XML color scheme definitions & AppStream metadata
├── pixmaps/              # Blue M4++ vector (.svg), desktop (.png), Windows (.ico) & macOS (.icns) icons
├── Help/                 # Offline Deep-Sapphire Interactive HTML User Guide & 7-Stop App Options Tour (userguide.htm)
├── docs/                 # Deep-Sapphire glassmorphism GitHub Pages showcase & generated showcase visuals
├── macos/                # macOS .app bundle Info.plist template & launcher script
└── installer/            # Blue-glass Windows WPF Setup/Uninstaller (.cs), Linux (.deb/.rpm/.run) & macOS (.pkg/.dmg/.command)
```

---

## License

**M4++** is free software distributed under the terms of the **[GNU General Public License v2.0 or later (GPL-2.0-or-later)](LICENSE)**.  
Original IDE heritage: Bloodshed Dev-C++, Orwell Dev-C++, and [Embarcadero Dev-C++](https://www.dev-cpp.com/).
