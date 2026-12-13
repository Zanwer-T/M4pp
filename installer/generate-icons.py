#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
# Generates all M4++ raster icon, Windows multi-resolution .ico, and macOS Retina .icns assets from pixmaps/m4pp.svg

import os
import shutil
import struct
import subprocess
import sys
import tempfile

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SVG_PATH = os.path.join(REPO_ROOT, "pixmaps", "m4pp.svg")
PIXMAPS_DIR = os.path.join(REPO_ROOT, "pixmaps")

RSVG_CANDIDATES = [
    shutil.which("rsvg-convert"),
    os.path.join(os.environ.get("MSYS2_ROOT", ""), "ucrt64", "bin", "rsvg-convert.exe") if os.environ.get("MSYS2_ROOT") else None,
    r"C:\msys64\ucrt64\bin\rsvg-convert.exe",
    r"C:\msys64\mingw64\bin\rsvg-convert.exe",
]


def find_rsvg():
    for cand in RSVG_CANDIDATES:
        if cand and os.path.isfile(cand):
            return cand
    raise FileNotFoundError("rsvg-convert not found in PATH or MSYS2")


def render_png(rsvg_exe, size, out_path):
    subprocess.run(
        [rsvg_exe, "-w", str(size), "-h", str(size), SVG_PATH, "-o", out_path],
        check=True,
    )


def write_ico(png_map, out_path):
    sizes = sorted(png_map.keys())
    count = len(sizes)
    header = struct.pack("<HHH", 0, 1, count)
    entries = bytearray()
    payload = bytearray()
    offset = 6 + 16 * count
    for sz in sizes:
        data = png_map[sz]
        w_byte = 0 if sz >= 256 else sz
        h_byte = 0 if sz >= 256 else sz
        entries += struct.pack("<BBBBHHII", w_byte, h_byte, 0, 0, 1, 32, len(data), offset)
        payload += data
        offset += len(data)
    with open(out_path, "wb") as f:
        f.write(header)
        f.write(entries)
        f.write(payload)


def write_icns(png_map, out_path):
    # Standard macOS PNG-based ICNS chunk types
    chunks = [
        (b"icp4", 16),
        (b"icp5", 32),
        (b"icp6", 64),
        (b"ic07", 128),
        (b"ic08", 256),
        (b"ic09", 512),
        (b"ic10", 1024),
    ]
    body = bytearray()
    for tag, sz in chunks:
        if sz in png_map:
            data = png_map[sz]
            body += tag + struct.pack(">I", 8 + len(data)) + data
    total_len = 8 + len(body)
    with open(out_path, "wb") as f:
        f.write(b"icns" + struct.pack(">I", total_len) + body)


def main():
    rsvg = find_rsvg()
    png_map = {}
    with tempfile.TemporaryDirectory() as tmp:
        for sz in (16, 24, 32, 48, 64, 128, 140, 256, 512, 1024):
            p = os.path.join(tmp, f"icon_{sz}.png")
            render_png(rsvg, sz, p)
            with open(p, "rb") as f:
                png_map[sz] = f.read()

    # Primary pixmaps outputs
    os.makedirs(PIXMAPS_DIR, exist_ok=True)
    with open(os.path.join(PIXMAPS_DIR, "m4pp.png"), "wb") as f:
        f.write(png_map[512])

    ico_path = os.path.join(PIXMAPS_DIR, "m4pp.ico")
    write_ico({sz: png_map[sz] for sz in (16, 24, 32, 48, 64, 128, 256)}, ico_path)

    icns_path = os.path.join(PIXMAPS_DIR, "m4pp.icns")
    write_icns(png_map, icns_path)

    # Sync across Dev-C++, M4++ Qt Studio, associations, and docs/
    qt_root = os.path.join(REPO_ROOT, "qt-studio-src")
    assoc_names = [
        "c.ico", "cpp.ico", "dev.ico", "devpackage.ico", "devpak.ico",
        "h.ico", "hpp.ico", "ide.ico", "IDE2.ico", "o.ico", "obj.ico",
        "rc.ico", "template.ico",
    ]
    ico_targets = [
        os.path.join(REPO_ROOT, "devcpp.ico"),
        os.path.join(REPO_ROOT, "Source", "devcpp.ico"),
        os.path.join(REPO_ROOT, "Source", "devcpp_Icon.ico"),
        os.path.join(REPO_ROOT, "Source", "Images", "New images", "DEV C++  32x 32.ico"),
        os.path.join(REPO_ROOT, "Icons", "mainicon.ico"),
        os.path.join(qt_root, "RedPandaIDE", "images", "devcpp.ico"),
        os.path.join(qt_root, "RedPandaIDE", "resources", "templates", "empty.ico"),
        os.path.join(qt_root, "tools", "redpanda-win-git-askpass", "redpanda-git-askpass.ico"),
    ]
    for name in assoc_names:
        ico_targets.append(os.path.join(REPO_ROOT, "Source", "Images", "associations", name))
        ico_targets.append(os.path.join(qt_root, "RedPandaIDE", "images", "associations", name))

    for dst in ico_targets:
        if os.path.isdir(os.path.dirname(dst)) or dst.startswith(os.path.join(REPO_ROOT, "Source")) or dst.startswith(os.path.join(REPO_ROOT, "Icons")) or dst == os.path.join(REPO_ROOT, "devcpp.ico"):
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copyfile(ico_path, dst)

    svg_targets = [
        os.path.join(REPO_ROOT, "docs", "logo.svg"),
        os.path.join(qt_root, "platform", "linux", "redpandaide.svg"),
        os.path.join(qt_root, "RedPandaIDE", "images", "devcpp.svg"),
        os.path.join(qt_root, "RedPandaIDE", "resources", "iconsets", "bluesky", "actions", "07Help-01About.svg"),
        os.path.join(qt_root, "RedPandaIDE", "resources", "iconsets", "contrast", "actions", "07Help-01About.svg"),
        os.path.join(qt_root, "RedPandaIDE", "resources", "iconsets", "newlook", "actions", "07Help-01About.svg"),
    ]
    for dst in svg_targets:
        if os.path.isdir(os.path.dirname(dst)) or dst.endswith(os.path.join("docs", "logo.svg")):
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copyfile(SVG_PATH, dst)

    qt_icns = os.path.join(qt_root, "platform", "macos", "RedPandaIDE.icns")
    if os.path.isdir(os.path.dirname(qt_icns)):
        shutil.copyfile(icns_path, qt_icns)

    png_targets = [
        (256, os.path.join(REPO_ROOT, "Source", "Images", "devcpplogo.png")),
        (32, os.path.join(REPO_ROOT, "Source", "Images", "logo32x32.png")),
        (48, os.path.join(REPO_ROOT, "Source", "Images", "New images", "DEV C++ 48x48.png")),
        (140, os.path.join(REPO_ROOT, "Source", "Images", "New images", "DEV C++ 140x140.png")),
        (256, os.path.join(REPO_ROOT, "Help", "logo.png")),
        (140, os.path.join(REPO_ROOT, "Help", "DEV140x140.png")),
        (512, os.path.join(REPO_ROOT, "docs", "logo.png")),
        (256, os.path.join(qt_root, "RedPandaIDE", "images", "devcpp.png")),
        (512, os.path.join(qt_root, "platform", "linux", "redpandaide.png")),
        (16, os.path.join(qt_root, "RedPandaIDE", "images", "newlook16", "001-about.png")),
        (24, os.path.join(qt_root, "RedPandaIDE", "images", "newlook24", "001-about.png")),
        (32, os.path.join(qt_root, "RedPandaIDE", "images", "newlook32", "001-about.png")),
        (48, os.path.join(qt_root, "RedPandaIDE", "images", "newlook48", "001-about.png")),
        (64, os.path.join(qt_root, "RedPandaIDE", "images", "newlook64", "001-about.png")),
    ]
    for sz, dst in png_targets:
        if os.path.isdir(os.path.dirname(dst)) or not dst.startswith(qt_root):
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            with open(dst, "wb") as f:
                f.write(png_map[sz])

    print("Generated and synced ALL M4++ PNG, ICO, SVG, and ICNS assets cleanly.")


if __name__ == "__main__":
    main()
