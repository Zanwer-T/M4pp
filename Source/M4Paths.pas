{
    SPDX-License-Identifier: GPL-2.0-or-later
    Relocatable runtime prefix and user preference path resolver for M4++ IDE.
}

unit M4Paths;

interface

uses
  Windows, SysUtils, System.IOUtils, Forms;

const
  M4_APP_NAME = 'M4++';
  M4_APP_TITLE = 'M4++';
  M4_APP_VERSION = '6.4.0';
  M4_APP_USER_MODEL_ID = 'M4PP.Studio.IDE.v1';
  M4_CONFIG_SUBDIR = 'M4++';
  M4_PREFS_FILENAME = 'preferences.ini';

function GetM4RuntimeRoot: string;
function GetM4ConfigDir(IsPortable: Boolean = False): string;
function GetM4PreferencesPath(IsPortable: Boolean = False): string;
function GetM4HelpGuidePath: string;
function GetM4ThemesDir: string;
function GetM4LogoIcoPath: string;

implementation

function GetM4RuntimeRoot: string;
var
  ExeDir, ParentDir, Leaf: string;
begin
  ExeDir := ExcludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  Leaf := ExtractFileName(ExeDir);
  if SameText(Leaf, 'bin') then
  begin
    ParentDir := ExcludeTrailingPathDelimiter(ExtractFilePath(ExeDir));
    if ParentDir <> '' then
      Exit(IncludeTrailingPathDelimiter(ParentDir));
  end;
  Result := IncludeTrailingPathDelimiter(ExeDir);
end;

function GetM4ConfigDir(IsPortable: Boolean = False): string;
var
  AppDataDir: string;
begin
  if IsPortable then
  begin
    Result := IncludeTrailingPathDelimiter(GetM4RuntimeRoot + 'config');
    ForceDirectories(Result);
    Exit;
  end;

  AppDataDir := IncludeTrailingPathDelimiter(TPath.GetHomePath);
  if AppDataDir <> '' then
  begin
    Result := IncludeTrailingPathDelimiter(AppDataDir + M4_CONFIG_SUBDIR);
    if DirectoryExists(Result) or ForceDirectories(Result) then
      Exit;
  end;

  Result := IncludeTrailingPathDelimiter(GetM4RuntimeRoot + 'config');
  ForceDirectories(Result);
end;

function GetM4PreferencesPath(IsPortable: Boolean = False): string;
begin
  Result := GetM4ConfigDir(IsPortable) + M4_PREFS_FILENAME;
end;

function GetM4HelpGuidePath: string;
var
  Root, Candidate: string;
begin
  Root := GetM4RuntimeRoot;
  Candidate := Root + 'Help\userguide.htm';
  if FileExists(Candidate) then
    Exit(Candidate);

  Candidate := Root + 'docs\userguide.htm';
  if FileExists(Candidate) then
    Exit(Candidate);

  Candidate := Root + 'Help\index.htm';
  if FileExists(Candidate) then
    Exit(Candidate);

  Result := Root + 'Help\userguide.htm';
end;

function GetM4ThemesDir: string;
begin
  Result := IncludeTrailingPathDelimiter(GetM4RuntimeRoot + 'Themes');
end;

function GetM4LogoIcoPath: string;
var
  Root, Candidate: string;
  SR: TSearchRec;
begin
  Root := GetM4RuntimeRoot;
  if FindFirst(Root + 'share\icons\m4pp-logo-*.ico', faAnyFile, SR) = 0 then
  begin
    try
      Exit(Root + 'share\icons\' + SR.Name);
    finally
      FindClose(SR);
    end;
  end;

  Candidate := Root + 'pixmaps\m4pp.ico';
  if FileExists(Candidate) then
    Exit(Candidate);

  Candidate := Root + 'm4pp.ico';
  if FileExists(Candidate) then
    Exit(Candidate);

  Candidate := Root + 'devcpp.ico';
  if FileExists(Candidate) then
    Exit(Candidate);

  Result := '';
end;

end.
