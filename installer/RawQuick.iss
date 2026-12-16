[Setup]
AppId=RawQuick.Extract
AppName=RawQuick
AppVersion=1.0.0
AppPublisher=RawQuick
VersionInfoVersion=1.0.0.0
VersionInfoDescription=RawQuick — извлечение JPEG из RAW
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
LicenseFile=Privacy.txt
OutputDir=..
OutputBaseFilename=RawQuick-Setup-x64
Compression=lzma2/max
SolidCompression=yes
UninstallDisplayName=RawQuick — извлечение JPEG из RAW
UninstallFilesDir={app}\Uninstall
AllowUNCPath=no
AllowRootDirectory=no
ChangesAssociations=yes
CloseApplications=no
SetupMutex=RawQuickSetup
[Languages]
Name: russian; MessagesFile: "compiler:Languages\Russian.isl"

[Messages]
WizardLicense=Политика конфиденциальности
LicenseLabel=Извлечение JPEG из RAW в Проводнике Windows 11
LicenseLabel3=Ознакомьтесь с политикой конфиденциальности и изменениями в Windows. Чтобы продолжить, подтвердите согласие.
LicenseAccepted=Я &принимаю политику и разрешаю указанные изменения в Windows
LicenseNotAccepted=Я &не принимаю условия
SelectDirBrowseLabel=Выберите отдельную локальную папку и нажмите «Установить».
FinishedHeadingLabel=RawQuick установлен
FinishedLabelNoIcons=Выделите один или несколько RAW-файлов в Проводнике, нажмите правую кнопку мыши и выберите «Извлечь JPEG из RAW».%n%nJPEG появятся рядом с оригиналами. Если команда ещё не видна, выйдите из сеанса Windows и войдите снова.
FinishedLabel=В контекстном меню RAW-файлов выберите «Извлечь JPEG из RAW». Если команда ещё не видна, выйдите из сеанса Windows и войдите снова.
StatusRunProgram=Регистрация команды Проводника…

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
Source: "Privacy.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\RawQuick.cer"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\RawQuick.msix"; DestDir: "{app}"; Flags: ignoreversion; AfterInstall: RegisterPackage

[Code]
#include "registration.iss"

function SetVar(Name, Value: String): Boolean;
  external 'SetEnvironmentVariableW@kernel32.dll stdcall';
function RunRegistration(Action: String): String;
var
  Script, ErrorPath: String;
  Lines: TArrayOfString;
  Code, I: Integer;
begin
  Result := 'Не удалось выполнить регистрацию RawQuick в Windows.';
  Script := ExpandConstant('{tmp}\RawQuick-Registration.ps1');
  ErrorPath := ExpandConstant('{tmp}\RawQuick-Problem.txt');
  DeleteFile(ErrorPath);
  if not SaveStringToFile(Script, UTF8Encode(#$FEFF + Registration), False) then Exit;
  try
    if not SetVar('RawQuickAction', Action) or
       not SetVar('RawQuickDir', ExpandConstant('{app}')) or
       not SetVar('RawQuickError', ErrorPath) then Exit;
    if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
        '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + Script + '"',
        ExpandConstant('{sys}'), SW_HIDE, ewWaitUntilTerminated, Code) then
      Result := SysErrorMessage(Code)
    else if Code = 0 then Result := ''
    else if LoadStringsFromFile(ErrorPath, Lines) then begin
      for I := 0 to GetArrayLength(Lines)-1 do
        Result := Result + #13#10 + Lines[I];
    end;
  finally
    DeleteFile(Script);
    DeleteFile(ErrorPath);
  end;
end;

function InitializeSetup(): Boolean;
begin
  Result := not WizardSilent;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Item: TFindRec;
begin
  Result := '';
  if FindFirst(ExpandConstant('{app}\*'), Item) then begin
    try
      repeat
        if (Item.Name <> '.') and (Item.Name <> '..') then begin
          Result := 'Выберите пустую папку. Если RawQuick уже установлен, сначала удалите его через «Установленные приложения».';
          Exit;
        end;
      until not FindNext(Item);
    finally
      FindClose(Item);
    end;
  end;
  Result := RunRegistration('Check');
end;

var
  Registered, Finished: Boolean;

procedure RegisterPackage;
var
  Problem: String;
begin
  WizardForm.StatusLabel.Caption := 'Регистрация команды в Проводнике…';
  Problem := RunRegistration('Install');
  if Problem <> '' then RaiseException(Problem);
  Registered := True;
end;

procedure CurStepChanged(Step: TSetupStep);
begin
  if Step = ssPostInstall then Finished := True;
end;

procedure DeinitializeSetup;
begin
  if Registered and not Finished then RunRegistration('Uninstall');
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
