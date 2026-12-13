# M4++ Cross-Platform Installers (Windows, Linux & macOS)

Deep-sapphire blue glassy Setup Wizards, native OS package builders, and graphical uninstallers for **M4++ v6.4**.

## Generated Installers (`dist/`)

- **Windows (x64)**: `dist/M4++-Installer.exe`
  - Standalone 64-bit deep-sapphire WPF Acrylic Setup Wizard & `Uninstall-M4++.exe` with 17 editor themes (signature `M4` deep sapphire, pitch-black electric-blue `High Contrast`, Dark/Light with royal-blue highlights, and 12 Studio Presets), blue M4++ logo, `.c/.cpp/.cxx/.h/.hpp/.dev` file associations, and offline interactive HTML User Guide & 7-Stop Options Tour.
- **Linux (Graphical Wizard + `.deb` / `.rpm`)**: `dist/M4++-Linux-Installer.run`
  - Self-extracting deep-sapphire GTK 3 Graphical Setup Wizard (with Tkinter & headless CLI fallbacks) and `m4pp-uninstall` graphical uninstaller.
  - Supports **Current User (`~/.local`)** installation without root or **System-Wide Native Package (`.deb` / `.rpm`)** build & installation.
- **macOS (Apple Silicon & Intel Graphical Wizard + `.app` / `.pkg` / `.dmg`)**: `dist/M4++-macOS-Installer.command`
  - Double-clickable macOS Finder deep-sapphire Graphical Setup Wizard (with native Cocoa `osascript` fallback) and `Uninstall M4++.command`.
  - Bundles `M4++.app` with Retina `m4pp.icns`, 17 themes, and offline HTML guide into `/Applications` or `~/Applications`, and can export native `.pkg` and `.dmg` packages.

---

## Building the Installers

### 1. From Windows
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\build-installer.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\build-cross-installers.ps1
```

### 2. Native Linux `.deb` & `.rpm` Binary Packages
```bash
chmod +x installer/linux/build-linux-packages.sh
./installer/linux/build-linux-packages.sh
```

### 3. Native macOS `.app`, `.pkg` Setup Wizard & `.dmg` Disk Image
```bash
chmod +x installer/macos/build-macos-packages.sh
./installer/macos/build-macos-packages.sh
```

### 4. Automated Multi-OS CI Builds (GitHub Actions)
`.github/workflows/build-all-installers.yml` builds and validates Windows, Linux, and macOS packaging artifacts automatically on tag push or manual dispatch.
