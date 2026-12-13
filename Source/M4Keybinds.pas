{
    SPDX-License-Identifier: GPL-2.0-or-later
    Persistent Zoom, Editor Font, and Keybinding Utilities for M4++ IDE.
}

unit M4Keybinds;

interface

uses
  Windows, SysUtils, Classes, Menus, IniFiles, Controls, Forms, Math, Graphics;

const
  M4_MIN_FONT_PT = 6;
  M4_MAX_FONT_PT = 72;
  M4_DEFAULT_FONT_PT = 11;

procedure M4AdjustEditorFontSize(DeltaPt: Integer);
procedure M4ResetEditorFontSize;
procedure M4SaveFontPreference(const FontName: string; FontSize: Integer; IsPortable: Boolean = False);
procedure M4LoadFontPreference(var FontName: string; var FontSize: Integer; IsPortable: Boolean = False);
procedure AttachM4ViewActions(AViewMenu, AHelpMenu: TMenuItem; AOwner: TComponent);

implementation

uses
  devcfg, main, Editor, M4Paths, Utils, ShellAPI;

type
  TM4ActionDispatcher = class
  public
    class procedure OnZoomIn(Sender: TObject);
    class procedure OnZoomOut(Sender: TObject);
    class procedure OnZoomReset(Sender: TObject);
    class procedure OnOpenKeybinds(Sender: TObject);
    class procedure OnOpenUserGuide(Sender: TObject);
  end;

var
  GViewActionsAttached: Boolean = False;

procedure M4SaveFontPreference(const FontName: string; FontSize: Integer; IsPortable: Boolean = False);
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create(GetM4PreferencesPath(IsPortable));
  try
    if FontName <> '' then
      Ini.WriteString('Editor', 'FontName', FontName);
    Ini.WriteInteger('Editor', 'FontSize', EnsureRange(FontSize, M4_MIN_FONT_PT, M4_MAX_FONT_PT));
  finally
    Ini.Free;
  end;
end;

procedure M4LoadFontPreference(var FontName: string; var FontSize: Integer; IsPortable: Boolean = False);
var
  Ini: TIniFile;
  SavedName: string;
  SavedSize: Integer;
begin
  Ini := TIniFile.Create(GetM4PreferencesPath(IsPortable));
  try
    SavedName := Trim(Ini.ReadString('Editor', 'FontName', ''));
    if SavedName <> '' then
      FontName := SavedName;
    SavedSize := Ini.ReadInteger('Editor', 'FontSize', 0);
    if (SavedSize >= M4_MIN_FONT_PT) and (SavedSize <= M4_MAX_FONT_PT) then
      FontSize := SavedSize;
  finally
    Ini.Free;
  end;
end;

procedure M4AdjustEditorFontSize(DeltaPt: Integer);
var
  NewSize, I: Integer;
  E: TEditor;
begin
  if (not Assigned(devEditor)) or (not Assigned(MainForm)) then
    Exit;

  NewSize := EnsureRange(devEditor.Font.Size + DeltaPt, M4_MIN_FONT_PT, M4_MAX_FONT_PT);
  devEditor.Font.Size := NewSize;
  devEditor.Gutterfont.Size := NewSize;

  if Assigned(MainForm.EditorList) then
  begin
    for I := 0 to MainForm.EditorList.PageCount - 1 do
    begin
      E := MainForm.EditorList[I];
      if Assigned(E) and Assigned(E.Text) then
      begin
        E.Text.Font.Size := NewSize;
        E.Text.Gutter.Font.Size := NewSize;
      end;
    end;
  end;

  if Assigned(devData) then
    M4SaveFontPreference(devEditor.Font.Name, NewSize, devData.IsPortable);
end;

procedure M4ResetEditorFontSize;
begin
  if Assigned(devEditor) then
    M4AdjustEditorFontSize(M4_DEFAULT_FONT_PT - devEditor.Font.Size);
end;

class procedure TM4ActionDispatcher.OnZoomIn(Sender: TObject);
begin
  M4AdjustEditorFontSize(1);
end;

class procedure TM4ActionDispatcher.OnZoomOut(Sender: TObject);
begin
  M4AdjustEditorFontSize(-1);
end;

class procedure TM4ActionDispatcher.OnZoomReset(Sender: TObject);
begin
  M4ResetEditorFontSize;
end;

class procedure TM4ActionDispatcher.OnOpenKeybinds(Sender: TObject);
begin
  if Assigned(MainForm) then
    MainForm.actConfigdevShortcutsExecute(Sender);
end;

class procedure TM4ActionDispatcher.OnOpenUserGuide(Sender: TObject);
var
  GuidePath: string;
begin
  GuidePath := GetM4HelpGuidePath;
  if FileExists(GuidePath) then
    ShellExecute(GetDesktopWindow(), 'open', PChar(GuidePath), nil, nil, SW_SHOWNORMAL)
  else
    OpenHelpFile('userguide.htm');
end;

procedure AttachM4ViewActions(AViewMenu, AHelpMenu: TMenuItem; AOwner: TComponent);
var
  Sep, Item: TMenuItem;
begin
  if GViewActionsAttached then
    Exit;
  GViewActionsAttached := True;

  if Assigned(AViewMenu) then
  begin
    Sep := TMenuItem.Create(AOwner);
    Sep.Caption := '-';
    AViewMenu.Add(Sep);

    Item := TMenuItem.Create(AOwner);
    Item.Caption := 'Zoom &In';
    Item.ShortCut := ShortCut(VK_OEM_PLUS, [ssCtrl]);
    Item.OnClick := TM4ActionDispatcher.OnZoomIn;
    AViewMenu.Add(Item);

    Item := TMenuItem.Create(AOwner);
    Item.Caption := 'Zoom &Out';
    Item.ShortCut := ShortCut(VK_OEM_MINUS, [ssCtrl]);
    Item.OnClick := TM4ActionDispatcher.OnZoomOut;
    AViewMenu.Add(Item);

    Item := TMenuItem.Create(AOwner);
    Item.Caption := '&Reset Zoom';
    Item.ShortCut := ShortCut(Ord('0'), [ssCtrl]);
    Item.OnClick := TM4ActionDispatcher.OnZoomReset;
    AViewMenu.Add(Item);

    Sep := TMenuItem.Create(AOwner);
    Sep.Caption := '-';
    AViewMenu.Add(Sep);

    Item := TMenuItem.Create(AOwner);
    Item.Caption := '&Keybindings...';
    Item.OnClick := TM4ActionDispatcher.OnOpenKeybinds;
    AViewMenu.Add(Item);
  end;

  if Assigned(AHelpMenu) then
  begin
    Item := TMenuItem.Create(AOwner);
    Item.Caption := '&Interactive User Guide && Options Tour';
    Item.ShortCut := ShortCut(VK_F1, []);
    Item.OnClick := TM4ActionDispatcher.OnOpenUserGuide;
    AHelpMenu.Insert(0, Item);
  end;
end;

end.
