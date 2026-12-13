#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
# Generates all 24 named M4++ .syntax files (Themes/), 24 XML style schemes (data/styles/),
# and updates Source/DefaultFiles.rc STRINGTABLE entries (25 total modes including System).

import os

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# (slug, display_name, editor_bg, editor_fg, gutter_bg, gutter_fg, curline, sel_bg, sel_fg,
#  comment, keyword, type_c, number, string, preproc, symbol, asm, bp_bg, exec_bg, err_bg)
THEMES = [
    # Core Modes (4 named + System = 5)
    ("m4-sapphire", "M4++", "#040b18", "#eff6ff", "#071429", "#5b8fd4", "#0c2040", "#1d4ed8", "#ffffff",
     "#5b82b5", "#38bdf8", "#60a5fa", "#93c5fd", "#7dd3fc", "#bae6fd", "#dbeafe", "#38bdf8", "#b91c1c", "#123b7a", "#5e1624"),
    ("m4-light", "M4 Light", "#f8fbff", "#0f172a", "#edf3fa", "#556987", "#e0edff", "#1d4ed8", "#ffffff",
     "#64748b", "#1d4ed8", "#0284c7", "#6d28d9", "#0f766e", "#1e40af", "#1e293b", "#2563eb", "#dc2626", "#bfdbfe", "#fecaca"),
    ("m4-dark", "M4 Dark", "#111620", "#e8f1ff", "#171e2b", "#7b8ea8", "#1a2436", "#1d4ed8", "#ffffff",
     "#7a8da6", "#60a5fa", "#38bdf8", "#c4b5fd", "#7dd3fc", "#93c5fd", "#cbd5e1", "#38bdf8", "#991b1b", "#173463", "#5c1a24"),
    ("m4-contrast", "M4 High Contrast", "#000000", "#5ce1ff", "#000000", "#00a8ff", "#001a33", "#00c8ff", "#000000",
     "#1e90ff", "#99ecff", "#00e5ff", "#b3e5ff", "#70e0ff", "#00bfff", "#e0f7ff", "#00e5ff", "#990000", "#004080", "#4d0000"),
    # Top 10 Most Used & Famous Themes
    ("m4-one-dark-pro", "One Dark Pro", "#282c34", "#abb2bf", "#21252b", "#636d83", "#2c313c", "#3e4451", "#ffffff",
     "#5c6370", "#c678dd", "#e5c07b", "#d19a66", "#98c379", "#e06c75", "#56b6c2", "#61afef", "#be5046", "#2c3a4f", "#4d242b"),
    ("m4-dracula", "Dracula", "#282a36", "#f8f8f2", "#21222c", "#6272a4", "#343746", "#44475a", "#f8f8f2",
     "#6272a4", "#ff79c6", "#8be9fd", "#bd93f9", "#f1fa8c", "#50fa7b", "#ff79c6", "#8be9fd", "#b91c1c", "#44475a", "#591e28"),
    ("m4-tokyo-night", "Tokyo Night", "#1a1b26", "#c0caf5", "#16161e", "#565f89", "#24283b", "#33467c", "#ffffff",
     "#565f89", "#bb9af7", "#2ac3de", "#ff9e64", "#9ece6a", "#7dcfff", "#89ddff", "#7aa2f7", "#db4b4b", "#283457", "#4e2030"),
    ("m4-catppuccin", "Catppuccin", "#1e1e2e", "#cdd6f4", "#181825", "#6c7086", "#2a2b3d", "#45475a", "#ffffff",
     "#6c7086", "#cba6f7", "#f9e2af", "#fab387", "#a6e3a1", "#f5c2e7", "#94e2d5", "#89b4fa", "#d20f39", "#313959", "#522236"),
    ("m4-github-theme", "GitHub Theme", "#0d1117", "#e6edf3", "#161b22", "#6e7681", "#161b22", "#1f6feb", "#ffffff",
     "#8b949e", "#ff7b72", "#ffa657", "#79c0ff", "#a5d6ff", "#d2a8ff", "#c9d1d9", "#58a6ff", "#da3633", "#15325b", "#49191c"),
    ("m4-gruvbox", "Gruvbox", "#282828", "#ebdbb2", "#1d2021", "#a89984", "#3c3836", "#504945", "#fbf1c7",
     "#928374", "#fb4934", "#fabd2f", "#d3869b", "#b8bb26", "#8ec07c", "#ebdbb2", "#83a598", "#cc241d", "#504945", "#5a1e1a"),
    ("m4-nord", "Nord", "#2e3440", "#eceff4", "#242933", "#7b88a1", "#3b4252", "#434c5e", "#ffffff",
     "#616e88", "#81a1c1", "#8fbcbb", "#b48ead", "#a3be8c", "#5e81ac", "#d8dee9", "#88c0d0", "#bf616a", "#334d66", "#4c262d"),
    ("m4-monokai-pro", "Monokai Pro", "#2d2a2e", "#fcfcfa", "#221f22", "#727072", "#383539", "#5b595c", "#ffffff",
     "#727072", "#ff6188", "#78dce8", "#ab9df2", "#ffd866", "#a9dc76", "#fc9867", "#78dce8", "#c92a4c", "#4b4435", "#591d2d"),
    ("m4-solarized", "Solarized", "#002b36", "#93a1a1", "#073642", "#586e75", "#073642", "#185d7b", "#fdf6e3",
     "#586e75", "#859900", "#b58900", "#d33682", "#2aa198", "#cb4b16", "#839496", "#268bd2", "#dc322f", "#0c4a5c", "#4c1a1c"),
    ("m4-night-owl", "Night Owl", "#011627", "#d6deeb", "#01111d", "#4b6479", "#0b2942", "#1d3b53", "#ffffff",
     "#637777", "#c792ea", "#addb67", "#f78c6c", "#ecc48d", "#7fdbca", "#82aaff", "#7fdbca", "#c62828", "#11314f", "#4d1924"),
    # Additional Built-In Studio Themes (10)
    ("m4-midnight", "Midnight Blue", "#121c2f", "#eaf1ff", "#1b2940", "#a9bcd7", "#1c2d47", "#255387", "#ffffff",
     "#7f99bd", "#9dd0ff", "#7cc4fa", "#ffd580", "#a5f3fc", "#bae6fd", "#dbeafe", "#60a5fa", "#991b1b", "#284d72", "#5c1a24"),
    ("m4-amber", "Amber Terminal", "#19160f", "#ffe1a0", "#2c2110", "#d0ad72", "#292012", "#674518", "#fff4d6",
     "#9c7e4c", "#ffd176", "#f5b041", "#fde68a", "#fcd34d", "#fbbf24", "#ffe8b6", "#f59e0b", "#7f1d1d", "#553815", "#4a1815"),
    ("m4-solarized-light", "Solarized Light", "#fdf6e3", "#324c56", "#eee8d5", "#4b666a", "#f3ecd8", "#185d7b", "#ffffff",
     "#7a8a85", "#268bd2", "#2aa198", "#d33682", "#2aa198", "#cb4b16", "#586e75", "#268bd2", "#dc322f", "#d5e7df", "#f9d7d5"),
    ("m4-forest", "Forest", "#141f18", "#e6f2e8", "#203027", "#a7beac", "#1c2d23", "#376246", "#ffffff",
     "#7c9a84", "#a8dea9", "#80cbc4", "#f5d76e", "#c5e1a5", "#b2dfdb", "#dcedc8", "#81c784", "#8b2635", "#3a5441", "#4a1c20"),
    ("m4-plum", "Plum", "#211829", "#f4eafa", "#31243d", "#beabd0", "#2d2038", "#645080", "#ffffff",
     "#9c85b3", "#e3baff", "#93c5fd", "#fbcfe8", "#c4b5fd", "#d8b4fe", "#ede9fe", "#a78bfa", "#9d174d", "#54345f", "#581c36"),
    ("m4-rosewood", "Rosewood", "#fff2ef", "#4a2e37", "#f3e0dc", "#73505b", "#f8e5e0", "#873d53", "#ffffff",
     "#8c6972", "#833449", "#5b4b8a", "#a34a28", "#6c5b7b", "#9d174d", "#4a2e37", "#873d53", "#b91c1c", "#ecd1cc", "#fbd5d5"),
    ("m4-arctic", "Arctic", "#f4fbff", "#1f3b52", "#dfedf5", "#486478", "#e3f2fa", "#266084", "#ffffff",
     "#607d94", "#18587d", "#0284c7", "#1d4ed8", "#0f766e", "#0369a1", "#1f3b52", "#2563eb", "#be123c", "#c4e1ee", "#fde2e4"),
    ("m4-coffee", "Coffee", "#241b1a", "#f7ede4", "#342725", "#c6aba1", "#302422", "#735044", "#fff5ee",
     "#a68a80", "#f3b99d", "#e6ccb2", "#ffd6a5", "#ddb892", "#f5cba7", "#ede0d4", "#e0a96d", "#991b1b", "#633f35", "#591c1c"),
    ("m4-phosphor", "Phosphor Green", "#0c1610", "#9ef7b2", "#132419", "#74c989", "#13261a", "#23693c", "#f2fff5",
     "#4d9462", "#6dff9e", "#5eead4", "#bef264", "#a7f3d0", "#86efac", "#d1fae5", "#34d399", "#991b1b", "#204a30", "#4c1a1a"),
    ("m4-sepia", "Paper Sepia", "#fbf7ef", "#2c241b", "#efe7d6", "#5f5140", "#f2e9d8", "#7d4620", "#ffffff",
     "#7d6b57", "#8a3b12", "#1d4ed8", "#9a3412", "#3f6212", "#7c2d12", "#443527", "#8a3b12", "#b91c1c", "#e8d6b9", "#f8d7d5"),
]


def rgb_to_delphi(hex_str):
    h = hex_str.lstrip("#")
    r, g, b = h[0:2], h[2:4], h[4:6]
    return f"$00{b}{g}{r}".upper()


def write_xml_schemes():
    out_dir = os.path.join(REPO_ROOT, "data", "styles")
    os.makedirs(out_dir, exist_ok=True)
    # Clean stale XMLs so renamed schemes don't leave duplicates
    for f in os.listdir(out_dir):
        if f.endswith(".xml"):
            os.remove(os.path.join(out_dir, f))
    for t in THEMES:
        (slug, name, bg, fg, gbg, gfg, cur, sbg, sfg,
         cmt, kw, typ, num, strc, pre, sym, asm, bp, exc, err) = t
        xml = f'''<?xml version="1.0" encoding="UTF-8"?>
<!-- SPDX-License-Identifier: GPL-2.0-or-later
     M4++ Theme: {name} -->
<style-scheme id="{slug}" name="{name}" version="1.0">
  <style name="text" foreground="{fg}" background="{bg}"/>
  <style name="selection" foreground="{sfg}" background="{sbg}"/>
  <style name="selection-unfocused" foreground="{fg}" background="{exc}"/>
  <style name="cursor" foreground="{kw}"/>
  <style name="line-numbers" foreground="{gfg}" background="{gbg}"/>
  <style name="current-line" background="{cur}"/>
  <style name="bracket-match" foreground="{sfg}" background="{sbg}" bold="true"/>
  <style name="def:comment" foreground="{cmt}" italic="true"/>
  <style name="def:keyword" foreground="{kw}" bold="true"/>
  <style name="def:type" foreground="{typ}"/>
  <style name="def:decimal" foreground="{num}"/>
  <style name="def:base-n-integer" foreground="{num}"/>
  <style name="def:string" foreground="{strc}"/>
  <style name="def:preprocessor" foreground="{pre}" bold="true"/>
</style-scheme>
'''
        with open(os.path.join(out_dir, f"{slug}.xml"), "w", encoding="utf-8") as f:
            f.write(xml)


def write_syntax_files():
    out_dir = os.path.join(REPO_ROOT, "Themes")
    os.makedirs(out_dir, exist_ok=True)
    for f in os.listdir(out_dir):
        if f.endswith(".syntax"):
            os.remove(os.path.join(out_dir, f))
    for t in THEMES:
        (slug, name, bg, fg, gbg, gfg, cur, sbg, sfg,
         cmt, kw, typ, num, strc, pre, sym, asm, bp, exc, err) = t
        content = f"""[Editor.Custom]
Assembler={rgb_to_delphi(asm)}, clNone, 0, 0, 0
Character={rgb_to_delphi(strc)}, clNone, 0, 0, 0
Comment={rgb_to_delphi(cmt)}, clNone, 0, 1, 0
Float={rgb_to_delphi(num)}, clNone, 0, 0, 0
Hexadecimal={rgb_to_delphi(num)}, clNone, 0, 0, 0
Identifier={rgb_to_delphi(fg)}, clNone, 0, 0, 0
Illegal Char=$004444FF, {rgb_to_delphi(err)}, 0, 0, 0
Number={rgb_to_delphi(num)}, clNone, 0, 0, 0
Octal={rgb_to_delphi(num)}, clNone, 0, 0, 0
Preprocessor={rgb_to_delphi(pre)}, clNone, 1, 0, 0
Reserved Word={rgb_to_delphi(kw)}, clNone, 1, 0, 0
Space={rgb_to_delphi(fg)}, {rgb_to_delphi(bg)}, 0, 0, 0
String={rgb_to_delphi(strc)}, clNone, 0, 0, 0
Symbol={rgb_to_delphi(sym)}, clNone, 0, 0, 0
Selected text={rgb_to_delphi(sfg)}, {rgb_to_delphi(sbg)}
Breakpoints=$00FFFFFF, {rgb_to_delphi(bp)}
Error line=$00FFFFFF, {rgb_to_delphi(err)}
Active breakpoints={rgb_to_delphi(sfg)}, {rgb_to_delphi(exc)}
Gutter={rgb_to_delphi(gfg)}, {rgb_to_delphi(gbg)}
Folding lines={rgb_to_delphi(kw)}, {rgb_to_delphi(gbg)}
"""
        with open(os.path.join(out_dir, f"{name}.syntax"), "w", encoding="utf-8") as f:
            f.write(content)


def update_default_files_rc():
    rc_path = os.path.join(REPO_ROOT, "Source", "DefaultFiles.rc")
    with open(rc_path, "r", encoding="utf-8") as f:
        text = f.read()

    for old_marker in ("/* M4++ Built-In 16 Themes */", "/* M4++ Built-In 24 Themes */"):
        if old_marker in text:
            text = text[:text.index(old_marker)].rstrip() + "\n}\n"

    idx = text.rfind("}")
    head = text[:idx].rstrip()

    marker = "/* M4++ Built-In 24 Themes */"
    blocks = ["\n\n " + marker]
    base_index = 14
    for i, t in enumerate(THEMES):
        (slug, name, bg, fg, gbg, gfg, cur, sbg, sfg,
         cmt, kw, typ, num, strc, pre, sym, asm, bp, exc, err) = t
        off = (base_index + i) * 1000
        blocks.append(f"""
 /* {name} */
 {off + 1}, "{rgb_to_delphi(asm)}, clNone, 0, 0, 0"
 {off + 2}, "{rgb_to_delphi(strc)}, clNone, 0, 0, 0"
 {off + 3}, "{rgb_to_delphi(cmt)}, clNone, 0, 1, 0"
 {off + 4}, "{rgb_to_delphi(num)}, clNone, 0, 0, 0"
 {off + 5}, "{rgb_to_delphi(num)}, clNone, 0, 0, 0"
 {off + 6}, "{rgb_to_delphi(fg)}, clNone, 0, 0, 0"
 {off + 7}, "$004444FF, {rgb_to_delphi(err)}, 0, 0, 0"
 {off + 8}, "{rgb_to_delphi(num)}, clNone, 0, 0, 0"
 {off + 9}, "{rgb_to_delphi(num)}, clNone, 0, 0, 0"
 {off + 10}, "{rgb_to_delphi(pre)}, clNone, 1, 0, 0"
 {off + 11}, "{rgb_to_delphi(kw)}, clNone, 1, 0, 0"
 {off + 12}, "{rgb_to_delphi(fg)}, {rgb_to_delphi(bg)}, 0, 0, 0"
 {off + 13}, "{rgb_to_delphi(strc)}, clNone, 0, 0, 0"
 {off + 14}, "{rgb_to_delphi(sym)}, clNone, 0, 0, 0"
 {off + 15}, "clHighlight, clWhite, 0, 0, 0"
 {off + 16}, "clWhite, clMaroon, 0, 0, 0"
 {off + 17}, "$00FFFFFF, {rgb_to_delphi(bp)}"
 {off + 18}, "$00FFFFFF, {rgb_to_delphi(err)}"
 {off + 19}, "{rgb_to_delphi(sfg)}, {rgb_to_delphi(exc)}"
 {off + 20}, "{rgb_to_delphi(gfg)}, {rgb_to_delphi(gbg)}"
 {off + 21}, "{rgb_to_delphi(sfg)}, {rgb_to_delphi(sbg)}"
 {off + 22}, "{rgb_to_delphi(kw)}, {rgb_to_delphi(gbg)}" """)

    new_rc = head + "\n".join(blocks) + "\n}\n"
    with open(rc_path, "w", encoding="utf-8") as f:
        f.write(new_rc)


def main():
    write_xml_schemes()
    write_syntax_files()
    update_default_files_rc()
    print(f"Generated {len(THEMES)} Themes/*.syntax, {len(THEMES)} data/styles/*.xml, and updated Source/DefaultFiles.rc.")


if __name__ == "__main__":
    main()
