{
    SPDX-License-Identifier: GPL-2.0-or-later
    25-Theme Engine (Core Modes, Signature M4++, Top 10 Famous Themes & 10 Studio Themes),
    View->Theme Quick Switcher, Environment Settings Integration, Live Editor Syntax Sync,
    and Windows 10/11 DWM Titlebar + Taskbar Icon Synchronization for M4++ IDE.
}

unit M4Theme;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Menus,
  Registry, IniFiles, ActiveX, ComObj, Vcl.Themes, Vcl.Styles, SynEdit;

type
  TM4ThemeId = (
    mtSystem,
    mtLight,
    mtDark,
    mtM4,
    mtContrast,
    // Top 10 Most Used & Famous Themes
    mtOneDarkPro,
    mtDracula,
    mtTokyoNight,
    mtCatppuccin,
    mtGitHub,
    mtGruvbox,
    mtNord,
    mtMonokaiPro,
    mtSolarized,
    mtNightOwl,
    // Additional Built-In Studio Themes
    mtMidnight,
    mtAmber,
    mtSolarizedLight,
    mtForest,
    mtPlum,
    mtRosewood,
    mtArctic,
    mtCoffee,
    mtPhosphor,
    mtSepia
  );

  TM4ThemeSpec = record
    Key: string;
    DisplayName: string;
    MenuCaption: string;
    VclStyleName: string;
    DarkMode: Boolean;
    CaptionBgHex: Cardinal;   // 0xRRGGBB for Win32 DWM titlebar background
    CaptionFgHex: Cardinal;   // 0xRRGGBB for Win32 DWM titlebar text
    BorderHex: Cardinal;      // 0xRRGGBB for Win32 DWM window border
    PanelHex: Cardinal;
    BaseHex: Cardinal;
    BoxHex: Cardinal;
    FgHex: Cardinal;
    AccentHex: Cardinal;
    SelectionBgHex: Cardinal;
    SelectionFgHex: Cardinal;
    ChangedBgHex: Cardinal;
    ChangedFgHex: Cardinal;
    ErrorHex: Cardinal;
    EditorBgHex: Cardinal;
    EditorFgHex: Cardinal;
    GutterBgHex: Cardinal;
    GutterFgHex: Cardinal;
    CurrentLineHex: Cardinal;
    CommentHex: Cardinal;
    KeywordHex: Cardinal;
    TypeHex: Cardinal;
    NumberHex: Cardinal;
    StringHex: Cardinal;
    PreprocHex: Cardinal;
    SymbolHex: Cardinal;
    AsmHex: Cardinal;
    BreakpointBgHex: Cardinal;
    ActiveExecBgHex: Cardinal;
    ErrorLineBgHex: Cardinal;
  end;

const
  M4_THEME_COUNT = 25;

  // Quick-Change Themes shown directly in View -> Theme (M4++, Light, Dark + Top 10 Famous Themes)
  M4QuickMenuCore: array[0..2] of TM4ThemeId = (
    mtM4, mtLight, mtDark
  );

  M4QuickMenuFamous: array[0..9] of TM4ThemeId = (
    mtOneDarkPro,
    mtDracula,
    mtTokyoNight,
    mtCatppuccin,
    mtGitHub,
    mtGruvbox,
    mtNord,
    mtMonokaiPro,
    mtSolarized,
    mtNightOwl
  );

  M4Themes: array[TM4ThemeId] of TM4ThemeSpec = (
    // 1. System (Adaptive OS Light/Dark with Deep Royal Blue highlights)
    (
      Key: 'system'; DisplayName: 'System'; MenuCaption: '&System';
      VclStyleName: 'Windows10'; DarkMode: False;
      CaptionBgHex: $eef4fb; CaptionFgHex: $0f172a; BorderHex: $94a3b8;
      PanelHex: $eef4fb; BaseHex: $f8fbff; BoxHex: $ffffff; FgHex: $0f172a;
      AccentHex: $1d4ed8; SelectionBgHex: $1d4ed8; SelectionFgHex: $ffffff;
      ChangedBgHex: $dbeafe; ChangedFgHex: $1e3a8a; ErrorHex: $dc2626;
      EditorBgHex: $f8fbff; EditorFgHex: $0f172a; GutterBgHex: $edf3fa; GutterFgHex: $556987;
      CurrentLineHex: $e0edff; CommentHex: $64748b; KeywordHex: $1d4ed8; TypeHex: $0369a1;
      NumberHex: $7c3aed; StringHex: $0f766e; PreprocHex: $1e40af; SymbolHex: $1e293b;
      AsmHex: $2563eb; BreakpointBgHex: $dc2626; ActiveExecBgHex: $dbeafe; ErrorLineBgHex: $fee2e2
    ),
    // 2. Light (Clean daylight surface with crisp Royal Blue accents)
    (
      Key: 'light'; DisplayName: 'Light'; MenuCaption: '&Light';
      VclStyleName: 'Flat UI Light'; DarkMode: False;
      CaptionBgHex: $eef4fb; CaptionFgHex: $0f172a; BorderHex: $94a3b8;
      PanelHex: $eef4fb; BaseHex: $f8fbff; BoxHex: $ffffff; FgHex: $0f172a;
      AccentHex: $1d4ed8; SelectionBgHex: $1d4ed8; SelectionFgHex: $ffffff;
      ChangedBgHex: $dbeafe; ChangedFgHex: $1e3a8a; ErrorHex: $b91c1c;
      EditorBgHex: $f8fbff; EditorFgHex: $0f172a; GutterBgHex: $edf3fa; GutterFgHex: $556987;
      CurrentLineHex: $e0edff; CommentHex: $64748b; KeywordHex: $1d4ed8; TypeHex: $0284c7;
      NumberHex: $6d28d9; StringHex: $0f766e; PreprocHex: $1e40af; SymbolHex: $1e293b;
      AsmHex: $2563eb; BreakpointBgHex: $dc2626; ActiveExecBgHex: $bfdbfe; ErrorLineBgHex: $fecaca
    ),
    // 3. Dark (Neutral charcoal studio with Cobalt/Sapphire Blue highlights)
    (
      Key: 'dark'; DisplayName: 'Dark'; MenuCaption: '&Dark';
      VclStyleName: 'Windows10 SlateGray'; DarkMode: True;
      CaptionBgHex: $161d29; CaptionFgHex: $e8f1ff; BorderHex: $334155;
      PanelHex: $161d29; BaseHex: $111620; BoxHex: $1a2333; FgHex: $e8f1ff;
      AccentHex: $60a5fa; SelectionBgHex: $1d4ed8; SelectionFgHex: $ffffff;
      ChangedBgHex: $173463; ChangedFgHex: $eff6ff; ErrorHex: $f87171;
      EditorBgHex: $111620; EditorFgHex: $e8f1ff; GutterBgHex: $171e2b; GutterFgHex: $7b8ea8;
      CurrentLineHex: $1a2436; CommentHex: $7a8da6; KeywordHex: $60a5fa; TypeHex: $38bdf8;
      NumberHex: $c4b5fd; StringHex: $7dd3fc; PreprocHex: $93c5fd; SymbolHex: $cbd5e1;
      AsmHex: $38bdf8; BreakpointBgHex: $991b1b; ActiveExecBgHex: $173463; ErrorLineBgHex: $5c1a24
    ),
    // 4. M4++ (Signature Deep Sapphire Crystal Glass — Majority Blue)
    (
      Key: 'm4'; DisplayName: 'M4++'; MenuCaption: '&M4++';
      VclStyleName: 'Windows10 Blue Whale'; DarkMode: True;
      CaptionBgHex: $061326; CaptionFgHex: $eff6ff; BorderHex: $1d4ed8;
      PanelHex: $08162b; BaseHex: $050f20; BoxHex: $0b1f3d; FgHex: $eff6ff;
      AccentHex: $38bdf8; SelectionBgHex: $1d4ed8; SelectionFgHex: $ffffff;
      ChangedBgHex: $123b7a; ChangedFgHex: $eff6ff; ErrorHex: $fca5a5;
      EditorBgHex: $040b18; EditorFgHex: $eff6ff; GutterBgHex: $071429; GutterFgHex: $5b8fd4;
      CurrentLineHex: $0c2040; CommentHex: $5b82b5; KeywordHex: $38bdf8; TypeHex: $60a5fa;
      NumberHex: $93c5fd; StringHex: $7dd3fc; PreprocHex: $bae6fd; SymbolHex: $dbeafe;
      AsmHex: $38bdf8; BreakpointBgHex: $b91c1c; ActiveExecBgHex: $123b7a; ErrorLineBgHex: $5e1624
    ),
    // 5. High Contrast (Pure #000000 Pitch-Black + Electric Cyan-Blue)
    (
      Key: 'high-contrast'; DisplayName: 'High Contrast'; MenuCaption: '&High Contrast';
      VclStyleName: 'Windows10 BlackPearl'; DarkMode: True;
      CaptionBgHex: $000000; CaptionFgHex: $38d9ff; BorderHex: $0099ff;
      PanelHex: $000000; BaseHex: $000000; BoxHex: $000000; FgHex: $5ce1ff;
      AccentHex: $00bfff; SelectionBgHex: $00c8ff; SelectionFgHex: $000000;
      ChangedBgHex: $003366; ChangedFgHex: $a8ecff; ErrorHex: $ff4d4d;
      EditorBgHex: $000000; EditorFgHex: $5ce1ff; GutterBgHex: $000000; GutterFgHex: $00a8ff;
      CurrentLineHex: $001a33; CommentHex: $1e90ff; KeywordHex: $99ecff; TypeHex: $00e5ff;
      NumberHex: $b3e5ff; StringHex: $70e0ff; PreprocHex: $00bfff; SymbolHex: $e0f7ff;
      AsmHex: $00e5ff; BreakpointBgHex: $990000; ActiveExecBgHex: $004080; ErrorLineBgHex: $4d0000
    ),
    // 6. One Dark Pro (Top 10 #1)
    (
      Key: 'one-dark-pro'; DisplayName: 'One Dark Pro'; MenuCaption: '&One Dark Pro';
      VclStyleName: 'Windows10 SlateGray'; DarkMode: True;
      CaptionBgHex: $21252b; CaptionFgHex: $abb2bf; BorderHex: $3e4451;
      PanelHex: $21252b; BaseHex: $282c34; BoxHex: $2c313c; FgHex: $abb2bf;
      AccentHex: $61afef; SelectionBgHex: $3e4451; SelectionFgHex: $ffffff;
      ChangedBgHex: $2c3a4f; ChangedFgHex: $e5f0ff; ErrorHex: $e06c75;
      EditorBgHex: $282c34; EditorFgHex: $abb2bf; GutterBgHex: $21252b; GutterFgHex: $636d83;
      CurrentLineHex: $2c313c; CommentHex: $5c6370; KeywordHex: $c678dd; TypeHex: $e5c07b;
      NumberHex: $d19a66; StringHex: $98c379; PreprocHex: $e06c75; SymbolHex: $56b6c2;
      AsmHex: $61afef; BreakpointBgHex: $be5046; ActiveExecBgHex: $2c3a4f; ErrorLineBgHex: $4d242b
    ),
    // 7. Dracula (Top 10 #2)
    (
      Key: 'dracula'; DisplayName: 'Dracula'; MenuCaption: 'D&racula';
      VclStyleName: 'Windows10 BlackPearl'; DarkMode: True;
      CaptionBgHex: $21222c; CaptionFgHex: $f8f8f2; BorderHex: $6272a4;
      PanelHex: $21222c; BaseHex: $282a36; BoxHex: $303344; FgHex: $f8f8f2;
      AccentHex: $bd93f9; SelectionBgHex: $44475a; SelectionFgHex: $f8f8f2;
      ChangedBgHex: $3b3661; ChangedFgHex: $f8f8f2; ErrorHex: $ff5555;
      EditorBgHex: $282a36; EditorFgHex: $f8f8f2; GutterBgHex: $21222c; GutterFgHex: $6272a4;
      CurrentLineHex: $343746; CommentHex: $6272a4; KeywordHex: $ff79c6; TypeHex: $8be9fd;
      NumberHex: $bd93f9; StringHex: $f1fa8c; PreprocHex: $50fa7b; SymbolHex: $ff79c6;
      AsmHex: $8be9fd; BreakpointBgHex: $b91c1c; ActiveExecBgHex: $44475a; ErrorLineBgHex: $591e28
    ),
    // 8. Tokyo Night (Top 10 #3)
    (
      Key: 'tokyo-night'; DisplayName: 'Tokyo Night'; MenuCaption: '&Tokyo Night';
      VclStyleName: 'Windows10 Blue Whale'; DarkMode: True;
      CaptionBgHex: $16161e; CaptionFgHex: $c0caf5; BorderHex: $3b4261;
      PanelHex: $16161e; BaseHex: $1a1b26; BoxHex: $1f2335; FgHex: $c0caf5;
      AccentHex: $7aa2f7; SelectionBgHex: $33467c; SelectionFgHex: $ffffff;
      ChangedBgHex: $283457; ChangedFgHex: $e0e8ff; ErrorHex: $f7768e;
      EditorBgHex: $1a1b26; EditorFgHex: $c0caf5; GutterBgHex: $16161e; GutterFgHex: $565f89;
      CurrentLineHex: $24283b; CommentHex: $565f89; KeywordHex: $bb9af7; TypeHex: $2ac3de;
      NumberHex: $ff9e64; StringHex: $9ece6a; PreprocHex: $7dcfff; SymbolHex: $89ddff;
      AsmHex: $7aa2f7; BreakpointBgHex: $db4b4b; ActiveExecBgHex: $283457; ErrorLineBgHex: $4e2030
    ),
    // 9. Catppuccin (Mocha — Top 10 #4)
    (
      Key: 'catppuccin'; DisplayName: 'Catppuccin'; MenuCaption: '&Catppuccin';
      VclStyleName: 'Windows10 SlateGray'; DarkMode: True;
      CaptionBgHex: $181825; CaptionFgHex: $cdd6f4; BorderHex: $45475a;
      PanelHex: $181825; BaseHex: $1e1e2e; BoxHex: $26263a; FgHex: $cdd6f4;
      AccentHex: $89b4fa; SelectionBgHex: $45475a; SelectionFgHex: $ffffff;
      ChangedBgHex: $313959; ChangedFgHex: $eff4ff; ErrorHex: $f38ba8;
      EditorBgHex: $1e1e2e; EditorFgHex: $cdd6f4; GutterBgHex: $181825; GutterFgHex: $6c7086;
      CurrentLineHex: $2a2b3d; CommentHex: $6c7086; KeywordHex: $cba6f7; TypeHex: $f9e2af;
      NumberHex: $fab387; StringHex: $a6e3a1; PreprocHex: $f5c2e7; SymbolHex: $94e2d5;
      AsmHex: $89b4fa; BreakpointBgHex: $d20f39; ActiveExecBgHex: $313959; ErrorLineBgHex: $522236
    ),
    // 10. GitHub Theme (GitHub Dark Default — Top 10 #5)
    (
      Key: 'github-theme'; DisplayName: 'GitHub Theme'; MenuCaption: '&GitHub Theme';
      VclStyleName: 'Windows10 BlackPearl'; DarkMode: True;
      CaptionBgHex: $161b22; CaptionFgHex: $e6edf3; BorderHex: $30363d;
      PanelHex: $161b22; BaseHex: $0d1117; BoxHex: $161b22; FgHex: $e6edf3;
      AccentHex: $58a6ff; SelectionBgHex: $1f6feb; SelectionFgHex: $ffffff;
      ChangedBgHex: $15325b; ChangedFgHex: $e6edf3; ErrorHex: $f85149;
      EditorBgHex: $0d1117; EditorFgHex: $e6edf3; GutterBgHex: $161b22; GutterFgHex: $6e7681;
      CurrentLineHex: $161b22; CommentHex: $8b949e; KeywordHex: $ff7b72; TypeHex: $ffa657;
      NumberHex: $79c0ff; StringHex: $a5d6ff; PreprocHex: $d2a8ff; SymbolHex: $c9d1d9;
      AsmHex: $58a6ff; BreakpointBgHex: $da3633; ActiveExecBgHex: $15325b; ErrorLineBgHex: $49191c
    ),
    // 11. Gruvbox (Top 10 #6)
    (
      Key: 'gruvbox'; DisplayName: 'Gruvbox'; MenuCaption: 'Gr&uvbox';
      VclStyleName: 'Windows10 SlateGray'; DarkMode: True;
      CaptionBgHex: $1d2021; CaptionFgHex: $ebdbb2; BorderHex: $665c54;
      PanelHex: $1d2021; BaseHex: $282828; BoxHex: $32302f; FgHex: $ebdbb2;
      AccentHex: $fe8019; SelectionBgHex: $504945; SelectionFgHex: $fbf1c7;
      ChangedBgHex: $504945; ChangedFgHex: $fbf1c7; ErrorHex: $fb4934;
      EditorBgHex: $282828; EditorFgHex: $ebdbb2; GutterBgHex: $1d2021; GutterFgHex: $a89984;
      CurrentLineHex: $3c3836; CommentHex: $928374; KeywordHex: $fb4934; TypeHex: $fabd2f;
      NumberHex: $d3869b; StringHex: $b8bb26; PreprocHex: $8ec07c; SymbolHex: $ebdbb2;
      AsmHex: $83a598; BreakpointBgHex: $cc241d; ActiveExecBgHex: $504945; ErrorLineBgHex: $5a1e1a
    ),
    // 12. Nord (Top 10 #7)
    (
      Key: 'nord'; DisplayName: 'Nord'; MenuCaption: '&Nord';
      VclStyleName: 'Windows10 Blue Whale'; DarkMode: True;
      CaptionBgHex: $242933; CaptionFgHex: $eceff4; BorderHex: $4c566a;
      PanelHex: $242933; BaseHex: $2e3440; BoxHex: $3b4252; FgHex: $eceff4;
      AccentHex: $88c0d0; SelectionBgHex: $434c5e; SelectionFgHex: $ffffff;
      ChangedBgHex: $334d66; ChangedFgHex: $eff8ff; ErrorHex: $bf616a;
      EditorBgHex: $2e3440; EditorFgHex: $eceff4; GutterBgHex: $242933; GutterFgHex: $7b88a1;
      CurrentLineHex: $3b4252; CommentHex: $616e88; KeywordHex: $81a1c1; TypeHex: $8fbcbb;
      NumberHex: $b48ead; StringHex: $a3be8c; PreprocHex: $5e81ac; SymbolHex: $d8dee9;
      AsmHex: $88c0d0; BreakpointBgHex: $bf616a; ActiveExecBgHex: $334d66; ErrorLineBgHex: $4c262d
    ),
    // 13. Monokai Pro (Top 10 #8)
    (
      Key: 'monokai-pro'; DisplayName: 'Monokai Pro'; MenuCaption: 'M&onokai Pro';
      VclStyleName: 'Windows10 BlackPearl'; DarkMode: True;
      CaptionBgHex: $221f22; CaptionFgHex: $fcfcfa; BorderHex: $5b595c;
      PanelHex: $221f22; BaseHex: $2d2a2e; BoxHex: $363338; FgHex: $fcfcfa;
      AccentHex: $ffd866; SelectionBgHex: $5b595c; SelectionFgHex: $ffffff;
      ChangedBgHex: $4b4435; ChangedFgHex: $fff9e6; ErrorHex: $ff6188;
      EditorBgHex: $2d2a2e; EditorFgHex: $fcfcfa; GutterBgHex: $221f22; GutterFgHex: $727072;
      CurrentLineHex: $383539; CommentHex: $727072; KeywordHex: $ff6188; TypeHex: $78dce8;
      NumberHex: $ab9df2; StringHex: $ffd866; PreprocHex: $a9dc76; SymbolHex: $fc9867;
      AsmHex: $78dce8; BreakpointBgHex: $c92a4c; ActiveExecBgHex: $4b4435; ErrorLineBgHex: $591d2d
    ),
    // 14. Solarized (Solarized Dark — Top 10 #9)
    (
      Key: 'solarized'; DisplayName: 'Solarized'; MenuCaption: 'So&larized';
      VclStyleName: 'Windows10 Blue Whale'; DarkMode: True;
      CaptionBgHex: $073642; CaptionFgHex: $93a1a1; BorderHex: $586e75;
      PanelHex: $073642; BaseHex: $002b36; BoxHex: $073642; FgHex: $93a1a1;
      AccentHex: $268bd2; SelectionBgHex: $185d7b; SelectionFgHex: $fdf6e3;
      ChangedBgHex: $0c4a5c; ChangedFgHex: $eee8d5; ErrorHex: $dc322f;
      EditorBgHex: $002b36; EditorFgHex: $93a1a1; GutterBgHex: $073642; GutterFgHex: $586e75;
      CurrentLineHex: $073642; CommentHex: $586e75; KeywordHex: $859900; TypeHex: $b58900;
      NumberHex: $d33682; StringHex: $2aa198; PreprocHex: $cb4b16; SymbolHex: $839496;
      AsmHex: $268bd2; BreakpointBgHex: $dc322f; ActiveExecBgHex: $0c4a5c; ErrorLineBgHex: $4c1a1c
    ),
    // 15. Night Owl (Top 10 #10)
    (
      Key: 'night-owl'; DisplayName: 'Night Owl'; MenuCaption: 'Night O&wl';
      VclStyleName: 'Windows10 Blue Whale'; DarkMode: True;
      CaptionBgHex: $01111d; CaptionFgHex: $d6deeb; BorderHex: $1d3b53;
      PanelHex: $01111d; BaseHex: $011627; BoxHex: $0b253a; FgHex: $d6deeb;
      AccentHex: $82aaff; SelectionBgHex: $1d3b53; SelectionFgHex: $ffffff;
      ChangedBgHex: $11314f; ChangedFgHex: $eff6ff; ErrorHex: $ef5350;
      EditorBgHex: $011627; EditorFgHex: $d6deeb; GutterBgHex: $01111d; GutterFgHex: $4b6479;
      CurrentLineHex: $0b2942; CommentHex: $637777; KeywordHex: $c792ea; TypeHex: $addb67;
      NumberHex: $f78c6c; StringHex: $ecc48d; PreprocHex: $7fdbca; SymbolHex: $82aaff;
      AsmHex: $7fdbca; BreakpointBgHex: $c62828; ActiveExecBgHex: $11314f; ErrorLineBgHex: $4d1924
    ),
    // 16. Midnight Blue
    (
      Key: 'midnight-blue'; DisplayName: 'Midnight Blue'; MenuCaption: 'Mid&night Blue';
      VclStyleName: 'Windows10 Blue Whale'; DarkMode: True;
      CaptionBgHex: $1b2940; CaptionFgHex: $eaf1ff; BorderHex: $58708f;
      PanelHex: $1b2940; BaseHex: $121c2f; BoxHex: $142035; FgHex: $eaf1ff;
      AccentHex: $9dd0ff; SelectionBgHex: $255387; SelectionFgHex: $ffffff;
      ChangedBgHex: $284d72; ChangedFgHex: $f0f8ff; ErrorHex: $ffb2be;
      EditorBgHex: $121c2f; EditorFgHex: $eaf1ff; GutterBgHex: $1b2940; GutterFgHex: $a9bcd7;
      CurrentLineHex: $1c2d47; CommentHex: $7f99bd; KeywordHex: $9dd0ff; TypeHex: $7cc4fa;
      NumberHex: $ffd580; StringHex: $a5f3fc; PreprocHex: $bae6fd; SymbolHex: $dbeafe;
      AsmHex: $60a5fa; BreakpointBgHex: $991b1b; ActiveExecBgHex: $284d72; ErrorLineBgHex: $5c1a24
    ),
    // 17. Amber Terminal
    (
      Key: 'amber-terminal'; DisplayName: 'Amber Terminal'; MenuCaption: '&Amber Terminal';
      VclStyleName: 'Windows10 BlackPearl'; DarkMode: True;
      CaptionBgHex: $2c2110; CaptionFgHex: $ffe1a0; BorderHex: $946d37;
      PanelHex: $2c2110; BaseHex: $19160f; BoxHex: $20190f; FgHex: $ffe1a0;
      AccentHex: $ffd176; SelectionBgHex: $674518; SelectionFgHex: $fff4d6;
      ChangedBgHex: $553815; ChangedFgHex: $fff1c4; ErrorHex: $ffb1ab;
      EditorBgHex: $19160f; EditorFgHex: $ffe1a0; GutterBgHex: $2c2110; GutterFgHex: $d0ad72;
      CurrentLineHex: $292012; CommentHex: $9c7e4c; KeywordHex: $ffd176; TypeHex: $f5b041;
      NumberHex: $fde68a; StringHex: $fcd34d; PreprocHex: $fbbf24; SymbolHex: $ffe8b6;
      AsmHex: $f59e0b; BreakpointBgHex: $7f1d1d; ActiveExecBgHex: $553815; ErrorLineBgHex: $4a1815
    ),
    // 18. Solarized Light
    (
      Key: 'solarized-light'; DisplayName: 'Solarized Light'; MenuCaption: 'Solarized Ligh&t';
      VclStyleName: 'Flat UI Light'; DarkMode: False;
      CaptionBgHex: $eee8d5; CaptionFgHex: $324c56; BorderHex: $7a8a85;
      PanelHex: $eee8d5; BaseHex: $fdf6e3; BoxHex: $fdf8ea; FgHex: $324c56;
      AccentHex: $155775; SelectionBgHex: $185d7b; SelectionFgHex: $ffffff;
      ChangedBgHex: $d5e7df; ChangedFgHex: $17433e; ErrorHex: $a62931;
      EditorBgHex: $fdf6e3; EditorFgHex: $324c56; GutterBgHex: $eee8d5; GutterFgHex: $4b666a;
      CurrentLineHex: $f3ecd8; CommentHex: $7a8a85; KeywordHex: $268bd2; TypeHex: $2aa198;
      NumberHex: $d33682; StringHex: $2aa198; PreprocHex: $cb4b16; SymbolHex: $586e75;
      AsmHex: $268bd2; BreakpointBgHex: $dc322f; ActiveExecBgHex: $d5e7df; ErrorLineBgHex: $f9d7d5
    ),
    // 19. Forest
    (
      Key: 'forest'; DisplayName: 'Forest'; MenuCaption: '&Forest';
      VclStyleName: 'Windows10 SlateGray'; DarkMode: True;
      CaptionBgHex: $203027; CaptionFgHex: $e6f2e8; BorderHex: $597966;
      PanelHex: $203027; BaseHex: $141f18; BoxHex: $17241c; FgHex: $e6f2e8;
      AccentHex: $a8dea9; SelectionBgHex: $376246; SelectionFgHex: $ffffff;
      ChangedBgHex: $3a5441; ChangedFgHex: $edfbe7; ErrorHex: $ffb4ab;
      EditorBgHex: $141f18; EditorFgHex: $e6f2e8; GutterBgHex: $203027; GutterFgHex: $a7beac;
      CurrentLineHex: $1c2d23; CommentHex: $7c9a84; KeywordHex: $a8dea9; TypeHex: $80cbc4;
      NumberHex: $f5d76e; StringHex: $c5e1a5; PreprocHex: $b2dfdb; SymbolHex: $dcedc8;
      AsmHex: $81c784; BreakpointBgHex: $8b2635; ActiveExecBgHex: $3a5441; ErrorLineBgHex: $4a1c20
    ),
    // 20. Plum
    (
      Key: 'plum'; DisplayName: 'Plum'; MenuCaption: '&Plum';
      VclStyleName: 'Glossy'; DarkMode: True;
      CaptionBgHex: $31243d; CaptionFgHex: $f4eafa; BorderHex: $805f90;
      PanelHex: $31243d; BaseHex: $211829; BoxHex: $261b30; FgHex: $f4eafa;
      AccentHex: $e3baff; SelectionBgHex: $645080; SelectionFgHex: $ffffff;
      ChangedBgHex: $54345f; ChangedFgHex: $ffeaff; ErrorHex: $ffb4be;
      EditorBgHex: $211829; EditorFgHex: $f4eafa; GutterBgHex: $31243d; GutterFgHex: $beabd0;
      CurrentLineHex: $2d2038; CommentHex: $9c85b3; KeywordHex: $e3baff; TypeHex: $93c5fd;
      NumberHex: $fbcfe8; StringHex: $c4b5fd; PreprocHex: $d8b4fe; SymbolHex: $ede9fe;
      AsmHex: $a78bfa; BreakpointBgHex: $9d174d; ActiveExecBgHex: $54345f; ErrorLineBgHex: $581c36
    ),
    // 21. Rosewood
    (
      Key: 'rosewood'; DisplayName: 'Rosewood'; MenuCaption: '&Rosewood';
      VclStyleName: 'Flat UI Light'; DarkMode: False;
      CaptionBgHex: $f3e0dc; CaptionFgHex: $4a2e37; BorderHex: $9f6972;
      PanelHex: $f3e0dc; BaseHex: $fff2ef; BoxHex: $fff6f4; FgHex: $4a2e37;
      AccentHex: $833449; SelectionBgHex: $873d53; SelectionFgHex: $ffffff;
      ChangedBgHex: $ecd1cc; ChangedFgHex: $642239; ErrorHex: $a62338;
      EditorBgHex: $fff2ef; EditorFgHex: $4a2e37; GutterBgHex: $f3e0dc; GutterFgHex: $73505b;
      CurrentLineHex: $f8e5e0; CommentHex: $8c6972; KeywordHex: $833449; TypeHex: $5b4b8a;
      NumberHex: $a34a28; StringHex: $6c5b7b; PreprocHex: $9d174d; SymbolHex: $4a2e37;
      AsmHex: $873d53; BreakpointBgHex: $b91c1c; ActiveExecBgHex: $ecd1cc; ErrorLineBgHex: $fbd5d5
    ),
    // 22. Arctic
    (
      Key: 'arctic'; DisplayName: 'Arctic'; MenuCaption: 'Arct&ic';
      VclStyleName: 'Material Patterns Blue'; DarkMode: False;
      CaptionBgHex: $dfedf5; CaptionFgHex: $1f3b52; BorderHex: $6d8eaa;
      PanelHex: $dfedf5; BaseHex: $f4fbff; BoxHex: $f8fcff; FgHex: $1f3b52;
      AccentHex: $18587d; SelectionBgHex: $266084; SelectionFgHex: $ffffff;
      ChangedBgHex: $c4e1ee; ChangedFgHex: $193b4f; ErrorHex: $982735;
      EditorBgHex: $f4fbff; EditorFgHex: $1f3b52; GutterBgHex: $dfedf5; GutterFgHex: $486478;
      CurrentLineHex: $e3f2fa; CommentHex: $607d94; KeywordHex: $18587d; TypeHex: $0284c7;
      NumberHex: $1d4ed8; StringHex: $0f766e; PreprocHex: $0369a1; SymbolHex: $1f3b52;
      AsmHex: $2563eb; BreakpointBgHex: $be123c; ActiveExecBgHex: $c4e1ee; ErrorLineBgHex: $fde2e4
    ),
    // 23. Coffee
    (
      Key: 'coffee'; DisplayName: 'Coffee'; MenuCaption: '&Coffee';
      VclStyleName: 'Glossy'; DarkMode: True;
      CaptionBgHex: $342725; CaptionFgHex: $f7ede4; BorderHex: $917168;
      PanelHex: $342725; BaseHex: $241b1a; BoxHex: $2a201e; FgHex: $f7ede4;
      AccentHex: $f3b99d; SelectionBgHex: $735044; SelectionFgHex: $fff5ee;
      ChangedBgHex: $633f35; ChangedFgHex: $fff2e8; ErrorHex: $ffb7b4;
      EditorBgHex: $241b1a; EditorFgHex: $f7ede4; GutterBgHex: $342725; GutterFgHex: $c6aba1;
      CurrentLineHex: $302422; CommentHex: $a68a80; KeywordHex: $f3b99d; TypeHex: $e6ccb2;
      NumberHex: $ffd6a5; StringHex: $ddb892; PreprocHex: $f5cba7; SymbolHex: $ede0d4;
      AsmHex: $e0a96d; BreakpointBgHex: $991b1b; ActiveExecBgHex: $633f35; ErrorLineBgHex: $591c1c
    ),
    // 24. Phosphor Green
    (
      Key: 'phosphor-green'; DisplayName: 'Phosphor Green'; MenuCaption: 'Phosph&or Green';
      VclStyleName: 'Windows10 BlackPearl'; DarkMode: True;
      CaptionBgHex: $132419; CaptionFgHex: $9ef7b2; BorderHex: $3a754d;
      PanelHex: $132419; BaseHex: $0c1610; BoxHex: $0f1c14; FgHex: $9ef7b2;
      AccentHex: $6dff9e; SelectionBgHex: $23693c; SelectionFgHex: $f2fff5;
      ChangedBgHex: $204a30; ChangedFgHex: $e4ffea; ErrorHex: $ff9c9c;
      EditorBgHex: $0c1610; EditorFgHex: $9ef7b2; GutterBgHex: $132419; GutterFgHex: $74c989;
      CurrentLineHex: $13261a; CommentHex: $4d9462; KeywordHex: $6dff9e; TypeHex: $5eead4;
      NumberHex: $bef264; StringHex: $a7f3d0; PreprocHex: $86efac; SymbolHex: $d1fae5;
      AsmHex: $34d399; BreakpointBgHex: $991b1b; ActiveExecBgHex: $204a30; ErrorLineBgHex: $4c1a1a
    ),
    // 25. Paper Sepia
    (
      Key: 'paper-sepia'; DisplayName: 'Paper Sepia'; MenuCaption: 'Paper S&epia';
      VclStyleName: 'Flat UI Light'; DarkMode: False;
      CaptionBgHex: $efe7d6; CaptionFgHex: $2c241b; BorderHex: $9c896d;
      PanelHex: $efe7d6; BaseHex: $fbf7ef; BoxHex: $fdfaf4; FgHex: $2c241b;
      AccentHex: $8a3b12; SelectionBgHex: $7d4620; SelectionFgHex: $ffffff;
      ChangedBgHex: $e8d6b9; ChangedFgHex: $23190f; ErrorHex: $9e211b;
      EditorBgHex: $fbf7ef; EditorFgHex: $2c241b; GutterBgHex: $efe7d6; GutterFgHex: $5f5140;
      CurrentLineHex: $f2e9d8; CommentHex: $7d6b57; KeywordHex: $8a3b12; TypeHex: $1d4ed8;
      NumberHex: $9a3412; StringHex: $3f6212; PreprocHex: $7c2d12; SymbolHex: $443527;
      AsmHex: $8a3b12; BreakpointBgHex: $b91c1c; ActiveExecBgHex: $e8d6b9; ErrorLineBgHex: $f8d7d5
    )
  );

function RgbHexToTColor(HexRgb: Cardinal): TColor;
function GetActiveM4Theme: TM4ThemeId;
function GetEffectiveM4Theme(ATheme: TM4ThemeId): TM4ThemeId;
function GetActiveM4ThemeSpec: TM4ThemeSpec;
function FindM4ThemeByName(const AName: string; out ATheme: TM4ThemeId): Boolean;
procedure PopulateM4ThemeList(AList: TStrings);
function SystemPrefersDarkMode: Boolean;
function LoadSavedM4Theme(IsPortable: Boolean = False): TM4ThemeId;
procedure SaveM4Theme(ATheme: TM4ThemeId; IsPortable: Boolean = False);
procedure ApplyM4DwmTitlebar(AHandle: HWND);
procedure SyncAllM4FormTitlebars;
procedure ApplyM4ThemeToEditorConfig(ATheme: TM4ThemeId);
procedure ApplyM4Theme(ATheme: TM4ThemeId; ASave: Boolean = True);
procedure AttachM4ThemeMenu(AViewMenu: TMenuItem; AOwner: TComponent);
procedure UpdateM4ThemeMenuChecks;

implementation

uses
  devcfg, DataFrm, version, utils, M4Paths, main, Editor, EnviroFrm;

const
  DWMWA_USE_IMMERSIVE_DARK_MODE_OLD = 19;
  DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
  DWMWA_BORDER_COLOR = 34;
  DWMWA_CAPTION_COLOR = 35;
  DWMWA_TEXT_COLOR = 36;

type
  TDwmSetWindowAttributeProc = function(hwnd: HWND; dwAttribute: DWORD;
    pvAttribute: Pointer; cbAttribute: DWORD): HRESULT; stdcall;

  TM4PropertyKey = packed record
    fmtid: TGUID;
    pid: DWORD;
  end;

  TM4PropVariant = packed record
    vt: Word;
    wReserved1: Word;
    wReserved2: Word;
    wReserved3: Word;
    pwszVal: PWideChar;
    pad: UInt64;
  end;

  IM4PropertyStore = interface(IUnknown)
    ['{886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99}']
    function GetCount(out cProps: DWORD): HRESULT; stdcall;
    function GetAt(iProp: DWORD; out pkey: TM4PropertyKey): HRESULT; stdcall;
    function GetValue(const key: TM4PropertyKey; out pv: TM4PropVariant): HRESULT; stdcall;
    function SetValue(const key: TM4PropertyKey; const propvar: TM4PropVariant): HRESULT; stdcall;
    function Commit: HRESULT; stdcall;
  end;

  TSHGetPropertyStoreForWindowProc = function(hwnd: HWND; const riid: TGUID;
    out ppv: IM4PropertyStore): HRESULT; stdcall;

  TM4MenuDispatcher = class
  public
    class procedure OnThemeMenuClick(Sender: TObject);
    class procedure OnOpenThemeSettingsClick(Sender: TObject);
  end;

var
  GActiveTheme: TM4ThemeId = mtM4;
  GThemeMenuRoot: TMenuItem = nil;
  GThemeMenuItems: array[TM4ThemeId] of TMenuItem;
  GDwmModule: HMODULE = 0;
  GDwmSetAttr: TDwmSetWindowAttributeProc = nil;
  GShellModule: HMODULE = 0;
  GSHGetPropStore: TSHGetPropertyStoreForWindowProc = nil;
  GIconBig: HICON = 0;
  GIconSmall: HICON = 0;
  GIconsInitialized: Boolean = False;

function RgbHexToTColor(HexRgb: Cardinal): TColor;
var
  R, G, B: Byte;
begin
  R := (HexRgb shr 16) and $FF;
  G := (HexRgb shr 8) and $FF;
  B := HexRgb and $FF;
  Result := TColor(RGB(R, G, B));
end;

function FormatSynAttr(FgHex, BgHex: Cardinal; Bold, Italic: Boolean): string;
var
  FgStr, BgStr: string;
begin
  FgStr := Format('$00%.6x', [Cardinal(RgbHexToTColor(FgHex))]);
  if BgHex = $FFFFFFFF then
    BgStr := 'clNone'
  else
    BgStr := Format('$00%.6x', [Cardinal(RgbHexToTColor(BgHex))]);
  Result := Format('%s, %s, %d, %d, 0', [FgStr, BgStr, Ord(Bold), Ord(Italic)]);
end;

function FormatSynPair(FgHex, BgHex: Cardinal): string;
begin
  Result := Format('$00%.6x, $00%.6x', [
    Cardinal(RgbHexToTColor(FgHex)),
    Cardinal(RgbHexToTColor(BgHex))
  ]);
end;

function FindM4ThemeByName(const AName: string; out ATheme: TM4ThemeId): Boolean;
var
  T: TM4ThemeId;
begin
  for T := Low(TM4ThemeId) to High(TM4ThemeId) do
    if SameText(M4Themes[T].DisplayName, AName) or SameText(M4Themes[T].Key, AName) then
    begin
      ATheme := T;
      Exit(True);
    end;
  // Backward-compatible aliases
  if SameText(AName, 'M4') then
  begin
    ATheme := mtM4;
    Exit(True);
  end;
  if SameText(AName, 'Nordic Frost') then
  begin
    ATheme := mtNord;
    Exit(True);
  end;
  if SameText(AName, 'Gruvbox Warm') then
  begin
    ATheme := mtGruvbox;
    Exit(True);
  end;
  Result := False;
end;

procedure PopulateM4ThemeList(AList: TStrings);
var
  T: TM4ThemeId;
begin
  if not Assigned(AList) then
    Exit;
  AList.BeginUpdate;
  try
    AList.Clear;
    for T := Low(TM4ThemeId) to High(TM4ThemeId) do
      AList.Add(M4Themes[T].DisplayName);
  finally
    AList.EndUpdate;
  end;
end;

function SystemPrefersDarkMode: Boolean;
var
  Reg: TRegistry;
begin
  Result := True;
  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly('Software\Microsoft\Windows\CurrentVersion\Themes\Personalize') then
    begin
      if Reg.ValueExists('AppsUseLightTheme') then
        Result := Reg.ReadInteger('AppsUseLightTheme') = 0;
      Reg.CloseKey;
    end;
  finally
    Reg.Free;
  end;
end;

function GetActiveM4Theme: TM4ThemeId;
begin
  Result := GActiveTheme;
end;

function GetEffectiveM4Theme(ATheme: TM4ThemeId): TM4ThemeId;
begin
  if ATheme <> mtSystem then
    Exit(ATheme);
  if SystemPrefersDarkMode then
    Result := mtDark
  else
    Result := mtLight;
end;

function GetActiveM4ThemeSpec: TM4ThemeSpec;
begin
  Result := M4Themes[GetEffectiveM4Theme(GActiveTheme)];
end;

function LoadSavedM4Theme(IsPortable: Boolean = False): TM4ThemeId;
var
  Ini: TIniFile;
  KeyStr: string;
  Found: TM4ThemeId;
begin
  Result := mtM4; // M4++ deep-sapphire blue theme by default
  Ini := TIniFile.Create(GetM4PreferencesPath(IsPortable));
  try
    KeyStr := Trim(Ini.ReadString('Appearance', 'Theme', 'm4'));
    if FindM4ThemeByName(KeyStr, Found) then
      Result := Found;
  finally
    Ini.Free;
  end;
end;

procedure SaveM4Theme(ATheme: TM4ThemeId; IsPortable: Boolean = False);
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create(GetM4PreferencesPath(IsPortable));
  try
    Ini.WriteString('Appearance', 'Theme', M4Themes[ATheme].Key);
  finally
    Ini.Free;
  end;
end;

procedure EnsureNativeHandles;
var
  IcoPath: string;
begin
  if GDwmModule = 0 then
  begin
    GDwmModule := LoadLibrary('dwmapi.dll');
    if GDwmModule <> 0 then
      @GDwmSetAttr := GetProcAddress(GDwmModule, 'DwmSetWindowAttribute');
  end;

  if GShellModule = 0 then
  begin
    GShellModule := GetModuleHandle('shell32.dll');
    if GShellModule <> 0 then
      @GSHGetPropStore := GetProcAddress(GShellModule, 'SHGetPropertyStoreForWindow');
  end;

  if not GIconsInitialized then
  begin
    GIconsInitialized := True;
    IcoPath := GetM4LogoIcoPath;
    if (IcoPath <> '') and FileExists(IcoPath) then
    begin
      GIconBig := LoadImageW(0, PWideChar(IcoPath), IMAGE_ICON,
        GetSystemMetrics(SM_CXICON), GetSystemMetrics(SM_CYICON), LR_LOADFROMFILE);
      GIconSmall := LoadImageW(0, PWideChar(IcoPath), IMAGE_ICON,
        GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_LOADFROMFILE);
    end;
    if GIconBig = 0 then
      GIconBig := LoadImageW(HInstance, MakeIntResourceW(1), IMAGE_ICON,
        GetSystemMetrics(SM_CXICON), GetSystemMetrics(SM_CYICON), LR_DEFAULTCOLOR);
    if GIconSmall = 0 then
      GIconSmall := LoadImageW(HInstance, MakeIntResourceW(1), IMAGE_ICON,
        GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_DEFAULTCOLOR);
  end;
end;

procedure BindWindowTaskbarProps(AHandle: HWND);
const
  IID_IPropertyStore: TGUID = '{886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99}';
  FMT_AUMID: TGUID = '{9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3}';
var
  Store: IM4PropertyStore;
  KeyId, KeyIco, KeyName: TM4PropertyKey;
  Val: TM4PropVariant;
  IcoRes: WideString;
  IcoPath: string;
begin
  if not Assigned(GSHGetPropStore) then
    Exit;

  if SUCCEEDED(GSHGetPropStore(AHandle, IID_IPropertyStore, Store)) and Assigned(Store) then
  begin
    KeyId.fmtid := FMT_AUMID;   KeyId.pid := 5;
    KeyIco.fmtid := FMT_AUMID;  KeyIco.pid := 3;
    KeyName.fmtid := FMT_AUMID; KeyName.pid := 4;

    FillChar(Val, SizeOf(Val), 0);
    Val.vt := VT_LPWSTR;
    Val.pwszVal := PWideChar(WideString(M4_APP_USER_MODEL_ID));
    Store.SetValue(KeyId, Val);

    IcoPath := GetM4LogoIcoPath;
    if IcoPath <> '' then
    begin
      IcoRes := WideString(IcoPath + ',0');
      Val.pwszVal := PWideChar(IcoRes);
      Store.SetValue(KeyIco, Val);
    end;

    Val.pwszVal := PWideChar(WideString(M4_APP_TITLE));
    Store.SetValue(KeyName, Val);
    Store.Commit;
  end;
end;

procedure ApplyM4DwmTitlebar(AHandle: HWND);
var
  Spec: TM4ThemeSpec;
  DarkFlag: BOOL;
  CapBg, CapFg, BorderCol: COLORREF;
begin
  if (AHandle = 0) or (not IsWindow(AHandle)) then
    Exit;

  EnsureNativeHandles;
  Spec := GetActiveM4ThemeSpec;

  if Assigned(GDwmSetAttr) then
  begin
    DarkFlag := Spec.DarkMode;
    CapBg := COLORREF(RgbHexToTColor(Spec.CaptionBgHex));
    CapFg := COLORREF(RgbHexToTColor(Spec.CaptionFgHex));
    BorderCol := COLORREF(RgbHexToTColor(Spec.BorderHex));

    GDwmSetAttr(AHandle, DWMWA_USE_IMMERSIVE_DARK_MODE_OLD, @DarkFlag, SizeOf(DarkFlag));
    GDwmSetAttr(AHandle, DWMWA_USE_IMMERSIVE_DARK_MODE, @DarkFlag, SizeOf(DarkFlag));
    GDwmSetAttr(AHandle, DWMWA_BORDER_COLOR, @BorderCol, SizeOf(BorderCol));
    GDwmSetAttr(AHandle, DWMWA_CAPTION_COLOR, @CapBg, SizeOf(CapBg));
    GDwmSetAttr(AHandle, DWMWA_TEXT_COLOR, @CapFg, SizeOf(CapFg));
  end;

  if GIconBig <> 0 then
    SendMessageW(AHandle, WM_SETICON, ICON_BIG, LPARAM(GIconBig));
  if GIconSmall <> 0 then
    SendMessageW(AHandle, WM_SETICON, ICON_SMALL, LPARAM(GIconSmall));

  BindWindowTaskbarProps(AHandle);

  SetWindowPos(AHandle, 0, 0, 0, 0, 0,
    SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED);
end;

procedure SyncAllM4FormTitlebars;
var
  I: Integer;
begin
  for I := 0 to Screen.FormCount - 1 do
    if Assigned(Screen.Forms[I]) and Screen.Forms[I].HandleAllocated then
      ApplyM4DwmTitlebar(Screen.Forms[I].Handle);
end;

procedure ApplyM4ThemeToEditorConfig(ATheme: TM4ThemeId);
var
  Spec: TM4ThemeSpec;
  procedure SetVal(const Key, Value: string);
  var
    Idx: Integer;
  begin
    Idx := devEditor.Syntax.IndexOfName(Key);
    if Idx = -1 then
      devEditor.Syntax.Add(Key + '=' + Value)
    else
      devEditor.Syntax.Values[Key] := Value;
  end;
begin
  if not Assigned(devEditor) then
    Exit;

  Spec := M4Themes[GetEffectiveM4Theme(ATheme)];

  SetVal('Assembler',             FormatSynAttr(Spec.AsmHex,      $FFFFFFFF, False, False));
  SetVal('Character',             FormatSynAttr(Spec.StringHex,   $FFFFFFFF, False, False));
  SetVal('Comment',               FormatSynAttr(Spec.CommentHex,  $FFFFFFFF, False, True));
  SetVal('Float',                 FormatSynAttr(Spec.NumberHex,   $FFFFFFFF, False, False));
  SetVal('Hexadecimal',           FormatSynAttr(Spec.NumberHex,   $FFFFFFFF, False, False));
  SetVal('Identifier',            FormatSynAttr(Spec.EditorFgHex, $FFFFFFFF, False, False));
  SetVal('Illegal Char',          FormatSynAttr(Spec.ErrorHex,    Spec.ErrorLineBgHex, False, False));
  SetVal('Number',                FormatSynAttr(Spec.NumberHex,   $FFFFFFFF, False, False));
  SetVal('Octal',                 FormatSynAttr(Spec.NumberHex,   $FFFFFFFF, False, False));
  SetVal('Preprocessor',          FormatSynAttr(Spec.PreprocHex,  $FFFFFFFF, True,  False));
  SetVal('Reserved Word',         FormatSynAttr(Spec.KeywordHex,  $FFFFFFFF, True,  False));
  SetVal('Space',                 FormatSynAttr(Spec.EditorFgHex, Spec.EditorBgHex, False, False));
  SetVal('String',                FormatSynAttr(Spec.StringHex,   $FFFFFFFF, False, False));
  SetVal('Symbol',                FormatSynAttr(Spec.SymbolHex,   $FFFFFFFF, False, False));

  SetVal(cBP,  FormatSynPair($ffffff, Spec.BreakpointBgHex));
  SetVal(cErr, FormatSynPair($ffffff, Spec.ErrorLineBgHex));
  SetVal(cABP, FormatSynPair(Spec.ChangedFgHex, Spec.ActiveExecBgHex));
  SetVal(cGut, FormatSynPair(Spec.GutterFgHex, Spec.GutterBgHex));
  SetVal(cSel, FormatSynPair(Spec.SelectionFgHex, Spec.SelectionBgHex));
  SetVal(cFld, FormatSynPair(Spec.AccentHex, Spec.GutterBgHex));

  devEditor.HighColor := RgbHexToTColor(Spec.CurrentLineHex);
  devEditor.HighCurrLine := True;
end;

procedure ApplyM4Theme(ATheme: TM4ThemeId; ASave: Boolean = True);
var
  Visual: TM4ThemeId;
  Spec: TM4ThemeSpec;
  I: Integer;
begin
  GActiveTheme := ATheme;
  Visual := GetEffectiveM4Theme(ATheme);
  Spec := M4Themes[Visual];

  if (Spec.VclStyleName <> '') and Assigned(TStyleManager.Style[Spec.VclStyleName]) then
    TStyleManager.TrySetStyle(Spec.VclStyleName)
  else if Spec.DarkMode then
    TStyleManager.TrySetStyle('Windows10 Blue Whale')
  else
    TStyleManager.TrySetStyle('Windows10');

  if Assigned(dmMain) then
  begin
    if Assigned(dmMain.SVGImageListMenuStyle) then
      dmMain.SVGImageListMenuStyle.FixedColor := RgbHexToTColor(Spec.AccentHex);
    if Assigned(dmMain.SVGImageListMessageStyle) then
      dmMain.SVGImageListMessageStyle.FixedColor := RgbHexToTColor(Spec.AccentHex);
    if Assigned(dmMain.SVGIconImageWelcomeScreen) then
      dmMain.SVGIconImageWelcomeScreen.FixedColor := RgbHexToTColor(Spec.AccentHex);
  end;

  ApplyM4ThemeToEditorConfig(ATheme);
  if Assigned(dmMain) then
    dmMain.UpdateHighlighter;

  if Assigned(MainForm) and Assigned(MainForm.EditorList) then
  begin
    for I := 0 to MainForm.EditorList.PageCount - 1 do
      if Assigned(MainForm.EditorList[I]) then
        devEditor.AssignEditor(MainForm.EditorList[I].Text, MainForm.EditorList[I].FileName);
  end;

  if Assigned(MainForm) and Assigned(MainForm.LabelNumVersion) then
    MainForm.LabelNumVersion.Font.Color := RgbHexToTColor(Spec.AccentHex);

  UpdateM4ThemeMenuChecks;
  SyncAllM4FormTitlebars;

  if ASave and Assigned(devData) then
    SaveM4Theme(ATheme, devData.IsPortable);
end;

class procedure TM4MenuDispatcher.OnThemeMenuClick(Sender: TObject);
var
  Item: TMenuItem;
  T: TM4ThemeId;
begin
  if Sender is TMenuItem then
  begin
    Item := TMenuItem(Sender);
    if (Item.Tag >= Ord(Low(TM4ThemeId))) and (Item.Tag <= Ord(High(TM4ThemeId))) then
    begin
      T := TM4ThemeId(Item.Tag);
      ApplyM4Theme(T, True);
    end;
  end;
end;

class procedure TM4MenuDispatcher.OnOpenThemeSettingsClick(Sender: TObject);
begin
  with TEnviroForm.Create(MainForm) do
  try
    PagesMain.ActivePage := TabAppearance;
    ShowModal;
  finally
    Free;
  end;
end;

procedure UpdateM4ThemeMenuChecks;
var
  T: TM4ThemeId;
begin
  for T := Low(TM4ThemeId) to High(TM4ThemeId) do
    if Assigned(GThemeMenuItems[T]) then
      GThemeMenuItems[T].Checked := (T = GActiveTheme);
end;

procedure AttachM4ThemeMenu(AViewMenu: TMenuItem; AOwner: TComponent);
var
  Sep, Item: TMenuItem;
  T: TM4ThemeId;
  I: Integer;
begin
  if (not Assigned(AViewMenu)) or Assigned(GThemeMenuRoot) then
    Exit;

  for T := Low(TM4ThemeId) to High(TM4ThemeId) do
    GThemeMenuItems[T] := nil;

  Sep := TMenuItem.Create(AOwner);
  Sep.Caption := '-';
  AViewMenu.Add(Sep);

  GThemeMenuRoot := TMenuItem.Create(AOwner);
  GThemeMenuRoot.Name := 'M4ThemeMenuItem';
  GThemeMenuRoot.Caption := '&Theme';
  AViewMenu.Add(GThemeMenuRoot);

  // Quick Change Core Modes: M4++, Light, Dark
  for I := Low(M4QuickMenuCore) to High(M4QuickMenuCore) do
  begin
    T := M4QuickMenuCore[I];
    Item := TMenuItem.Create(AOwner);
    Item.Caption := M4Themes[T].MenuCaption;
    Item.RadioItem := True;
    Item.GroupIndex := 47;
    Item.Tag := Ord(T);
    Item.Checked := (T = GActiveTheme);
    Item.OnClick := TM4MenuDispatcher.OnThemeMenuClick;
    GThemeMenuRoot.Add(Item);
    GThemeMenuItems[T] := Item;
  end;

  Sep := TMenuItem.Create(AOwner);
  Sep.Caption := '-';
  GThemeMenuRoot.Add(Sep);

  // Quick Change Top 10 Famous Themes
  for I := Low(M4QuickMenuFamous) to High(M4QuickMenuFamous) do
  begin
    T := M4QuickMenuFamous[I];
    Item := TMenuItem.Create(AOwner);
    Item.Caption := M4Themes[T].MenuCaption;
    Item.RadioItem := True;
    Item.GroupIndex := 47;
    Item.Tag := Ord(T);
    Item.Checked := (T = GActiveTheme);
    Item.OnClick := TM4MenuDispatcher.OnThemeMenuClick;
    GThemeMenuRoot.Add(Item);
    GThemeMenuItems[T] := Item;
  end;

  Sep := TMenuItem.Create(AOwner);
  Sep.Caption := '-';
  GThemeMenuRoot.Add(Sep);

  // Direct shortcut to Settings -> Appearance where all 25 themes live
  Item := TMenuItem.Create(AOwner);
  Item.Caption := 'All Themes in &Settings...';
  Item.OnClick := TM4MenuDispatcher.OnOpenThemeSettingsClick;
  GThemeMenuRoot.Add(Item);
end;

end.
