#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""
Builds self-contained, single-file Deep-Sapphire Graphical Setup Wizards for:
  1. Linux: dist/M4++-Linux-Installer.run
     (Graphical GTK3/Tkinter Setup Wizard + Uninstaller + native .deb / .rpm builder)
  2. macOS: dist/M4++-macOS-Installer.command
     (Finder double-clickable Graphical Setup Wizard + Uninstaller + .app / .pkg / .dmg builder)
"""

import base64
import io
import os
import tarfile
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DIST_DIR = REPO_ROOT / "dist"

TOP_FILES = [
    "M4++.desktop.in",
    "devcpp.exe.manifest",
    "LICENSE",
    "COPYING.txt",
    "NEWS.txt",
    "README.md",
]

SUB_DIRS = [
    "Source",
    "Themes",
    "data",
    "Help",
    "pixmaps",
    "Lang",
    "Templates",
    "macos",
    "installer/linux",
    "installer/macos",
]

TEXT_EXTS = {
    ".pas",
    ".dfm",
    ".dpr",
    ".dproj",
    ".inc",
    ".rc",
    ".c",
    ".h",
    ".cpp",
    ".hpp",
    ".sh",
    ".py",
    ".in",
    ".xml",
    ".syntax",
    ".lng",
    ".htm",
    ".html",
    ".md",
    ".txt",
    ".svg",
    ".manifest",
    ".template",
}

TEXT_NAMES = {
    "LICENSE",
    "COPYING.txt",
    "NEWS.txt",
    "README.md",
}

EXEC_EXTS = {".sh", ".py"}


def is_text_file(path: Path) -> bool:
    return path.suffix.lower() in TEXT_EXTS or path.name in TEXT_NAMES


def add_normalized_file(tf: tarfile.TarFile, full_path: Path, arc_rel: str) -> None:
    raw = full_path.read_bytes()
    if is_text_file(full_path):
        # Strip UTF-8 BOM if present and normalize CRLF -> LF for Linux/macOS tools
        if raw.startswith(b"\xef\xbb\xbf"):
            raw = raw[3:]
        raw = raw.replace(b"\r\n", b"\n").replace(b"\r", b"\n")

    ti = tarfile.TarInfo(name=arc_rel)
    ti.size = len(raw)
    ti.mtime = int(time.time())
    ti.uid = 0
    ti.gid = 0
    ti.uname = "root"
    ti.gname = "root"
    ti.mode = 0o755 if full_path.suffix.lower() in EXEC_EXTS else 0o644
    tf.addfile(ti, io.BytesIO(raw))


def build_payload_tar_gz() -> bytes:
    buf = io.BytesIO()
    prefix = "m4pp-6.4.0"
    with tarfile.open(fileobj=buf, mode="w:gz", compresslevel=9) as tf:
        for fname in TOP_FILES:
            fpath = REPO_ROOT / fname
            if not fpath.is_file():
                raise FileNotFoundError(f"Missing required top-level file: {fpath}")
            add_normalized_file(tf, fpath, f"{prefix}/{fname}")

        for sdir in SUB_DIRS:
            dpath = REPO_ROOT / sdir
            if not dpath.is_dir():
                raise FileNotFoundError(f"Missing required directory: {dpath}")
            for root, dirs, files in os.walk(dpath):
                # Skip Python caches and Windows-only Delphi VCL archives/test corpora
                dirs[:] = sorted(d for d in dirs if d not in {"__pycache__", "VCL"})
                for f in sorted(files):
                    if f.endswith((".pyc", ".obj", ".o", ".exe", ".dll")):
                        continue
                    fp = Path(root) / f
                    rel = fp.relative_to(REPO_ROOT).as_posix()
                    add_normalized_file(tf, fp, f"{prefix}/{rel}")
    return buf.getvalue()


LINUX_HEADER = """#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# ============================================================================
# M4++ v6.4.0 — Self-Extracting Linux Graphical Setup Wizard (.run)
# Usage:
#   chmod +x M4++-Linux-Installer.run
#   ./M4++-Linux-Installer.run                  # Deep-Sapphire GUI Setup Wizard
#   ./M4++-Linux-Installer.run --build-packages # Emit native .deb & .rpm packages
#   ./M4++-Linux-Installer.run --silent         # Headless install to ~/.local
# ============================================================================
set -euo pipefail

if [ "$(uname -s)" != "Linux" ]; then
  echo "Notice: This installer targets Linux desktops. For macOS use M4++-macOS-Installer.command, and for Windows use M4++-Installer.exe." >&2
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "Error: python3 is required to run the M4++ Setup Wizard." >&2
  exit 1
fi

CALLER_DIR="$(pwd)"
SELF_PATH="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
TMP_WORK="$(mktemp -d "${TMPDIR:-/tmp}/m4pp-linux-setup.XXXXXX")"
cleanup() { rm -rf "$TMP_WORK"; }
trap cleanup EXIT INT TERM

python3 - "$SELF_PATH" "$TMP_WORK" <<'__PY_EXTRACT__'
import base64, io, sys, tarfile
self_path, out_dir = sys.argv[1], sys.argv[2]
marker = b"__M4++_PAYLOAD_BELOW__\\n"
raw = open(self_path, "rb").read()
idx = raw.find(marker)
if idx < 0:
    sys.exit("Corrupt installer archive: payload marker missing.")
b64_data = raw[idx + len(marker):]
tar_bytes = base64.b64decode(b64_data)
with tarfile.open(fileobj=io.BytesIO(tar_bytes), mode="r:gz") as tf:
    tf.extractall(out_dir)
__PY_EXTRACT__

SRC_ROOT="$TMP_WORK/m4pp-6.4.0"
EXTRA_ARGS=()
for arg in "$@"; do
  case "$arg" in
    --deb|--rpm) EXTRA_ARGS+=("--build-packages") ;;
    *) EXTRA_ARGS+=("$arg") ;;
  esac
done

exec python3 "$SRC_ROOT/installer/linux/linux_wizard.py" --src "$SRC_ROOT" --caller-dir "$CALLER_DIR" "${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"}"
exit 0
__M4++_PAYLOAD_BELOW__
"""


MACOS_HEADER = """#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# ============================================================================
# M4++ v6.4.0 — Self-Extracting macOS Graphical Setup Wizard (.command)
# Double-click in macOS Finder or run from Terminal:
#   chmod +x M4++-macOS-Installer.command
#   ./M4++-macOS-Installer.command                # Deep-Sapphire GUI Setup Wizard
#   ./M4++-macOS-Installer.command --build-pkg-dmg # Build .app, .pkg Wizard & .dmg
#   ./M4++-macOS-Installer.command --silent       # Headless install to /Applications
# ============================================================================
set -euo pipefail

if [ "$(uname -s)" != "Darwin" ]; then
  echo "Notice: This installer targets macOS (Apple Silicon & Intel). For Linux use M4++-Linux-Installer.run, and for Windows use M4++-Installer.exe." >&2
  exit 1
fi

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

if ! command -v python3 >/dev/null 2>&1; then
  osascript -e 'display alert "Python 3 Required" message "Please install Xcode Command Line Tools (xcode-select --install) or Homebrew Python 3 to run M4++ Setup."' >/dev/null 2>&1 || true
  echo "Error: python3 not found. Run: xcode-select --install" >&2
  exit 1
fi

SELF_DIR="$(cd "$(dirname "$0")" && pwd)"
SELF_PATH="$SELF_DIR/$(basename "$0")"
CALLER_DIR="$SELF_DIR"
TMP_WORK="$(mktemp -d "${TMPDIR:-/tmp}/m4pp-macos-setup.XXXXXX")"
cleanup() { rm -rf "$TMP_WORK"; }
trap cleanup EXIT INT TERM

python3 - "$SELF_PATH" "$TMP_WORK" <<'__PY_EXTRACT__'
import base64, io, sys, tarfile
self_path, out_dir = sys.argv[1], sys.argv[2]
marker = b"__M4++_PAYLOAD_BELOW__\\n"
raw = open(self_path, "rb").read()
idx = raw.find(marker)
if idx < 0:
    sys.exit("Corrupt installer archive: payload marker missing.")
b64_data = raw[idx + len(marker):]
tar_bytes = base64.b64decode(b64_data)
with tarfile.open(fileobj=io.BytesIO(tar_bytes), mode="r:gz") as tf:
    tf.extractall(out_dir)
__PY_EXTRACT__

SRC_ROOT="$TMP_WORK/m4pp-6.4.0"
python3 "$SRC_ROOT/installer/macos/macos_wizard.py" --src "$SRC_ROOT" --caller-dir "$CALLER_DIR" "$@"
exit 0
__M4++_PAYLOAD_BELOW__
"""


def write_self_extractor(dest: Path, header: str, b64_payload: bytes) -> None:
    header_bytes = header.replace("\r\n", "\n").replace("\r", "\n").encode("utf-8")
    with open(dest, "wb") as f:
        f.write(header_bytes)
        # Wrap base64 at 76 chars with Unix LF
        for i in range(0, len(b64_payload), 76):
            f.write(b64_payload[i : i + 76])
            f.write(b"\n")


def verify_self_extractor(dest: Path) -> int:
    raw = dest.read_bytes()
    if b"\r" in raw:
        raise RuntimeError(f"CR byte detected in {dest}")
    marker = b"__M4++_PAYLOAD_BELOW__\n"
    idx = raw.find(marker)
    if idx < 0:
        raise RuntimeError(f"Missing payload marker in {dest}")
    tar_bytes = base64.b64decode(raw[idx + len(marker) :])
    with tarfile.open(fileobj=io.BytesIO(tar_bytes), mode="r:gz") as tf:
        names = set(tf.getnames())
    required = {
        "m4pp-6.4.0/M4++.desktop.in",
        "m4pp-6.4.0/LICENSE",
        "m4pp-6.4.0/README.md",
        "m4pp-6.4.0/Source/M4Paths.pas",
        "m4pp-6.4.0/Source/M4Theme.pas",
        "m4pp-6.4.0/Source/M4Keybinds.pas",
        "m4pp-6.4.0/Themes/M4++.syntax",
        "m4pp-6.4.0/Themes/One Dark Pro.syntax",
        "m4pp-6.4.0/Themes/Dracula.syntax",
        "m4pp-6.4.0/Themes/Tokyo Night.syntax",
        "m4pp-6.4.0/Themes/Catppuccin.syntax",
        "m4pp-6.4.0/Themes/GitHub Theme.syntax",
        "m4pp-6.4.0/Themes/Gruvbox.syntax",
        "m4pp-6.4.0/Themes/Nord.syntax",
        "m4pp-6.4.0/Themes/Monokai Pro.syntax",
        "m4pp-6.4.0/Themes/Solarized.syntax",
        "m4pp-6.4.0/Themes/Night Owl.syntax",
        "m4pp-6.4.0/data/styles/m4-sapphire.xml",
        "m4pp-6.4.0/data/styles/m4-contrast.xml",
        "m4pp-6.4.0/Help/userguide.htm",
        "m4pp-6.4.0/pixmaps/m4pp.svg",
        "m4pp-6.4.0/pixmaps/m4pp.icns",
        "m4pp-6.4.0/installer/linux/build-linux-packages.sh",
        "m4pp-6.4.0/installer/linux/linux_wizard.py",
        "m4pp-6.4.0/installer/macos/build-macos-packages.sh",
        "m4pp-6.4.0/installer/macos/macos_wizard.py",
    }
    missing = required - names
    if missing:
        raise RuntimeError(f"Missing payload members in {dest}: {missing}")
    return len(names)


def main() -> None:
    DIST_DIR.mkdir(parents=True, exist_ok=True)
    print("==> Packing unified cross-platform source & assets (.tar.gz)...")
    tar_gz = build_payload_tar_gz()
    b64 = base64.b64encode(tar_gz)

    linux_out = DIST_DIR / "M4++-Linux-Installer.run"
    macos_out = DIST_DIR / "M4++-macOS-Installer.command"

    write_self_extractor(linux_out, LINUX_HEADER, b64)
    write_self_extractor(macos_out, MACOS_HEADER, b64)

    n_linux = verify_self_extractor(linux_out)
    n_macos = verify_self_extractor(macos_out)

    print(
        f"==> Created Linux Installer: {linux_out} "
        f"({linux_out.stat().st_size:,} bytes, {n_linux} embedded files, 0 CR bytes)"
    )
    print(
        f"==> Created macOS Installer: {macos_out} "
        f"({macos_out.stat().st_size:,} bytes, {n_macos} embedded files, 0 CR bytes)"
    )


if __name__ == "__main__":
    main()
