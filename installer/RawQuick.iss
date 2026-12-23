[Setup]
AppId=RawQuick.Extract
AppName=RawQuick
AppVersion=1.0.3
AppPublisher=RawQuick
VersionInfoVersion=1.0.3.0
SetupLogging=yes
UninstallLogging=yes
VersionInfoDescription=RawQuick
DefaultDirName={autopf}\RawQuick
DisableDirPage=no
DisableProgramGroupPage=yes
DisableWelcomePage=yes
DisableReadyPage=yes
UsePreviousAppDir=no
PrivilegesRequired=admin
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0.22000
WizardStyle=modern
WizardSizePercent=112
LanguageDetectionMethod=uilanguage
ShowLanguageDialog=no
UsePreviousLanguage=no
OutputDir=..
OutputBaseFilename=RawQuick-Setup-x64
Compression=lzma2/max
SolidCompression=yes
UninstallDisplayName=RawQuick
UninstallFilesDir={app}\Uninstall
AllowUNCPath=no
AllowRootDirectory=no
ChangesAssociations=yes
CloseApplications=no
SetupMutex=RawQuickSetup
[Languages]
Name: en; MessagesFile: "compiler:Default.isl"; LicenseFile: "Privacy-en.txt"
Name: ru; MessagesFile: "compiler:Languages\Russian.isl"; LicenseFile: "Privacy.txt"
Name: de; MessagesFile: "compiler:Languages\German.isl"; LicenseFile: "Privacy-de.txt"
Name: fr; MessagesFile: "compiler:Languages\French.isl"; LicenseFile: "Privacy-fr.txt"
Name: es; MessagesFile: "compiler:Languages\Spanish.isl"; LicenseFile: "Privacy-es.txt"

#include "messages.iss"

[Files]
Source: "..\dist\RawWorker.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\RawCommand.dll"; DestDir: "{app}"; Flags: ignoreversion uninsrestartdelete
Source: "..\dist\libraw.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\msvcp140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\vcruntime140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\Logo.png"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\Small.png"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\LICENSE.LGPL"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\COPYRIGHT"; DestDir: "{app}"; Flags: ignoreversion
Source: "Privacy-en.txt"; DestDir: "{app}"; DestName: "Privacy.txt"; Languages: en; Flags: ignoreversion
Source: "Privacy.txt"; DestDir: "{app}"; DestName: "Privacy.txt"; Languages: ru; Flags: ignoreversion
Source: "Privacy-de.txt"; DestDir: "{app}"; DestName: "Privacy.txt"; Languages: de; Flags: ignoreversion
Source: "Privacy-fr.txt"; DestDir: "{app}"; DestName: "Privacy.txt"; Languages: fr; Flags: ignoreversion
Source: "Privacy-es.txt"; DestDir: "{app}"; DestName: "Privacy.txt"; Languages: es; Flags: ignoreversion
Source: "..\dist\RawQuick.cer"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\RawQuick.msix"; DestDir: "{app}"; Flags: ignoreversion

[UninstallDelete]
Type: dirifempty; Name: "{app}"

[Code]
#include "registration.iss"

var
  DiagnosticLog: String;

procedure RecordLine(Text: String);
var
  Dir: String;
begin
  Log(Text);
  if DiagnosticLog = '' then begin
    Dir := ExpandConstant('{localappdata}\RawQuick\Logs');
    if not ForceDirectories(Dir) then Dir := ExpandConstant('{%TEMP}');
    DiagnosticLog := Dir + '\RawQuick-1.0.3-' + GetDateTimeString('yyyymmdd-hhnnss-zzz', '-', '-') + '.log';
    if not SaveStringToFile(DiagnosticLog, UTF8Encode(#$FEFF + 'RawQuick 1.0.3' + #13#10), False) then
      DiagnosticLog := ExpandConstant('{log}');
  end;
  if DiagnosticLog <> ExpandConstant('{log}') then
    SaveStringToFile(DiagnosticLog, UTF8Encode(GetDateTimeString('yyyy-mm-dd hh:nn:ss', '-', ':') +
      ' ' + Text + #13#10), True);
end;

function SetVar(Name, Value: String): Boolean;
  external 'SetEnvironmentVariableW@kernel32.dll stdcall';
function RunRegistration(Action: String): String;
var
  Script, ErrorPath: String;
  Lines: TArrayOfString;
  Code, I: Integer;
begin
  RecordLine('Language=' + ActiveLanguage + ' | Start ' + Action + ' | Inno Setup: ' + ExpandConstant('{log}'));
  Result := CustomMessage('ScriptFailed');
  Script := ExpandConstant('{tmp}\RawQuick-Registration.ps1');
  ErrorPath := ExpandConstant('{tmp}\RawQuick-Problem.txt');
  DeleteFile(ErrorPath);
  try
    if not SaveStringToFile(Script, UTF8Encode(#$FEFF + Registration), False) then Exit;
    if not SetVar('RawQuickLanguage', ActiveLanguage) or
       not SetVar('RawQuickAction', Action) or
       not SetVar('RawQuickLog', DiagnosticLog) or
       not SetVar('PSModulePath', ExpandConstant('{sys}\WindowsPowerShell\v1.0\Modules')) or
       not SetVar('RawQuickDir', ExpandConstant('{app}')) or
       not SetVar('RawQuickError', ErrorPath) then Exit;
    if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
        '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + Script + '"',
        ExpandConstant('{sys}'), SW_HIDE, ewWaitUntilTerminated, Code) then
      Result := SysErrorMessage(Code)
    else begin
      RecordLine('PowerShell exit code: ' + IntToStr(Code));
      Result := '';
      if Code <> 0 then begin
        if LoadStringsFromFile(ErrorPath, Lines) then
          for I := 0 to GetArrayLength(Lines)-1 do
            Result := Result + Lines[I] + #13#10;
        if Result = '' then Result := FmtMessage(CustomMessage('ShellFailed'), [IntToStr(Code)]);
      end;
    end;
  finally
    if Result <> '' then begin
      RecordLine('Failure: ' + Result);
      Result := Result + #13#10 + CustomMessage('LogPath') + ': ' + DiagnosticLog;
    end;
    DeleteFile(Script);
    DeleteFile(ErrorPath);
  end;
end;

function InitializeSetup(): Boolean;
begin
  Result := not WizardSilent;
end;

var
  Registered, Finished, CreatedDir: Boolean;
  Staged: TArrayOfString;
  StageDir: String;

procedure StageFile(Name: String);
var
  Dest: String;
  Index: Integer;
begin
  Dest := AddBackslash(StageDir) + Name;
  ExtractTemporaryFile(Name);
  if not CopyFile(ExpandConstant('{tmp}\') + Name, Dest, True) then
    RaiseException(FmtMessage(CustomMessage('CopyFailed'), [Dest]) + ' ' + SysErrorMessage(DLLGetLastError));
  Index := GetArrayLength(Staged);
  SetArrayLength(Staged, Index+1);
  Staged[Index] := Dest;
  RecordLine('Staged ' + Name);
end;

procedure UndoStaging;
var
  I: Integer;
begin
  for I := GetArrayLength(Staged)-1 downto 0 do
    if FileExists(Staged[I]) and not DeleteFile(Staged[I]) then
      RecordLine('Could not delete: ' + Staged[I]);
  SetArrayLength(Staged, 0);
  if CreatedDir and DirExists(StageDir) and not RemoveDir(StageDir) then
    RecordLine('Directory retained: ' + StageDir);
  CreatedDir := False;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Item: TFindRec;
begin
  Result := '';
  RecordLine('Selected directory: ' + ExpandConstant('{app}'));
  if FindFirst(ExpandConstant('{app}\*'), Item) then begin
    try
      repeat
        if (Item.Name <> '.') and (Item.Name <> '..') then begin
          Result := CustomMessage('EmptyFolder');
          RecordLine(Result);
          Exit;
        end;
      until not FindNext(Item);
    finally
      FindClose(Item);
    end;
  end;
  Result := RunRegistration('Check');
  if Result <> '' then Exit;
  StageDir := ExpandConstant('{app}');
  CreatedDir := not DirExists(StageDir);
  try
    if not ForceDirectories(StageDir) then RaiseException(FmtMessage(CustomMessage('FolderDenied'), [StageDir]));
    WizardForm.PreparingLabel.Caption := CustomMessage('Preparing');
    StageFile('RawWorker.exe');
    StageFile('RawCommand.dll');
    StageFile('libraw.dll');
    StageFile('msvcp140.dll');
    StageFile('vcruntime140.dll');
    StageFile('vcruntime140_1.dll');
    StageFile('Logo.png');
    StageFile('Small.png');
    StageFile('LICENSE');
    StageFile('LICENSE.LGPL');
    StageFile('COPYRIGHT');
    StageFile('RawQuick.cer');
    StageFile('RawQuick.msix');
    Result := RunRegistration('Install');
    Registered := Result = '';
  except
    Result := GetExceptionMessage + #13#10 + CustomMessage('LogPath') + ': ' + DiagnosticLog;
    RecordLine(Result);
  end;
  if not Registered then UndoStaging;
end;

procedure CurStepChanged(Step: TSetupStep);
begin
  if Step = ssPostInstall then begin
    Finished := True;
    RecordLine('Installation complete');
  end;
end;

procedure DeinitializeSetup;
begin
  if Registered and not Finished then begin
    RunRegistration('Uninstall');
    UndoStaging;
  end;
  if (DiagnosticLog <> '') and not Finished then RecordLine('Setup did not complete');
end;

function InitializeUninstall(): Boolean;
var
  Problem: String;
begin
  Problem := RunRegistration('CheckOwner');
  Result := Problem = '';
  if not Result then MsgBox(Problem, mbError, MB_OK);
end;

procedure CurUninstallStepChanged(Step: TUninstallStep);
var
  Problem: String;
begin
  if Step = usUninstall then begin
    repeat
      Problem := RunRegistration('Uninstall');
      if Problem = '' then Exit;
    until MsgBox(Problem, mbError, MB_RETRYCANCEL) <> IDRETRY;
    Abort;
  end;
end;
