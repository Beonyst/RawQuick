# Disposable installer with only machine-specific calls replaced. Run after pack.ps1.
$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot)
$iss=Get-Content build/RawQuick.iss -Raw -Encoding UTF8
$iss=$iss.Replace('PrivilegesRequired=admin',"PrivilegesRequired=lowest`r`nCreateUninstallRegKey=no").Replace('ChangesAssociations=yes','ChangesAssociations=no').Replace('OutputDir=..','OutputDir=.').Replace('OutputBaseFilename=RawQuick-Setup-x64','OutputBaseFilename=smoke').Replace('Result := not WizardSilent;', 'Result := True;').Replace('registration.iss','mock.iss').Replace('{localappdata}\RawQuick\Logs',"$pwd\build\testlogs")
$original=Get-Content build/registration.ps1 -Raw -Encoding UTF8
$mock=Get-Content installer/mock.ps1 -Raw -Encoding UTF8
[IO.File]::WriteAllText("$pwd\build\mock.ps1","$mock`r`n$original",[Text.UTF8Encoding]::new($true))
& "$PSScriptRoot\embed.ps1" build/mock.ps1 build/mock.iss
[IO.File]::WriteAllText("$pwd\build\smoke.iss",$iss,[Text.UTF8Encoding]::new($true))
& build/inno/tools/ISCC.exe /Q build/smoke.iss
if($LASTEXITCODE){throw 'Smoke build failed'}
$strings=Get-Content installer/strings.json -Raw -Encoding UTF8 | ConvertFrom-Json
Add-Type -Namespace RawQuickTest -Name Language -MemberDefinition '[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern ushort GetUserDefaultUILanguage();'
foreach($language in 'en','ru','de','fr','es','auto'){
  $option="/LANG=$language"
  if($language -eq 'auto'){
      $option=''
      $language=[Globalization.CultureInfo]::GetCultureInfo([int][RawQuickTest.Language]::GetUserDefaultUILanguage()).TwoLetterISOLanguageName
      if($language -notin 'en','ru','de','fr','es'){$language='en'}
  }
  foreach($mode in 'success','failure'){
    $root=Join-Path $pwd ("build\Проверка setup "+$mode+'-'+[guid]::NewGuid().ToString('N'))
    $log="$pwd\build\smoke-$language-$mode.log"
    $p=Start-Process -FilePath build/smoke.exe -WindowStyle Hidden -ArgumentList "$option /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DIR=`"$root`" /LOG=`"$log`"" -Wait -PassThru
    $trace=Get-ChildItem build/testlogs/*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1 | Get-Content -Raw -Encoding UTF8
    if($mode -eq 'failure'){
        if(!$p.ExitCode -or (Test-Path -LiteralPath $root) -or $trace -notmatch 'Rollback OK' -or
           $trace -notmatch 'Remove-AppxPackage TEST' -or $trace -notmatch 'Event 404' -or
           !$trace.Contains("Failure: "+$strings.Deploy.$language) -or !$trace.Contains($strings.Chain.$language) -or
           $trace -notmatch '(?s)HRESULT 0x800B0109.*Проверка кириллицы' -or
           $trace -match '(?s)Failure: .*Проверка кириллицы' -or
           (Select-String -LiteralPath $log -Pattern 'Expression error')){
            Get-Content $log -Tail 30;throw "Failure case: $trace"
        }
        "PASS $language $option deployment failure, UTF-8, HRESULT, event, partial package rollback and file cleanup"
        continue
    }
    if($p.ExitCode -or $trace -notmatch 'Installation complete'){Get-Content $log -Tail 22;throw "Test setup failed $($p.ExitCode) $trace"}
    $policy=if($language -eq 'ru'){'Privacy.txt'}else{"Privacy-$language.txt"}
    if((Get-FileHash "$root\Privacy.txt").Hash -ne (Get-FileHash "build\$policy").Hash){throw "Wrong policy for $language"}
    foreach($file in Get-ChildItem dist -File -Exclude *.ps1,*.md){
        if((Get-FileHash $file.FullName).Hash -ne (Get-FileHash (Join-Path $root $file.Name)).Hash){throw $file.Name}
    }
    $p=Start-Process -FilePath "$root\Uninstall\unins000.exe" -WindowStyle Hidden -ArgumentList "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG=`"$pwd\build\uninstall.log`"" -Wait -PassThru
    if($p.ExitCode -or (Test-Path -LiteralPath $root)){Get-Content build/uninstall.log -Tail 18;throw 'Uninstall failed'}
    "PASS $language $option payload, hashes, localized policy, registration script launch, cleanup"
  }
}
