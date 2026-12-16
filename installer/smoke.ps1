# Test the installer with system-wide changes replaced by checks in a disposable build.
$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot)
$root=Join-Path $pwd ('build\Проверка setup '+[guid]::NewGuid().ToString('N'))
$iss=Get-Content build/RawQuick.iss -Raw -Encoding UTF8
$iss=$iss.Replace('PrivilegesRequired=admin',"PrivilegesRequired=lowest`r`nCreateUninstallRegKey=no").Replace('ChangesAssociations=yes','ChangesAssociations=no').Replace('OutputDir=..','OutputDir=.').Replace('OutputBaseFilename=RawQuick-Setup-x64','OutputBaseFilename=smoke').Replace('Result := not WizardSilent;', 'Result := True;').Replace('registration.iss','mock.iss')
$lines=Get-Content build/registration.iss -Encoding UTF8
$helper=($lines[0..4] + @('  ''if($action -ne ''''Install''''){exit 0}'' + #13#10 +') +
    ($lines | Where-Object {$_ -match 'Join-Path|Get-FileHash|Package integrity check failed'}) +
    @('  ''exit 0'';')) -join "`r`n"
[IO.File]::WriteAllText("$pwd\build\mock.iss",$helper,[Text.UTF8Encoding]::new($true))
[IO.File]::WriteAllText("$pwd\build\smoke.iss",$iss,[Text.UTF8Encoding]::new($true))
& build/inno/tools/ISCC.exe /Q build/smoke.iss
if($LASTEXITCODE){throw 'Smoke build failed'}
$p=Start-Process -FilePath build/smoke.exe -WindowStyle Hidden -ArgumentList "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DIR=`"$root`" /LOG=`"$pwd\build\smoke.log`"" -Wait -PassThru
if($p.ExitCode){Get-Content build/smoke.log -Tail 22;throw "Test setup failed $($p.ExitCode)"}
foreach($file in Get-ChildItem dist -File -Exclude *.ps1,*.md){
    if((Get-FileHash $file.FullName).Hash -ne (Get-FileHash (Join-Path $root $file.Name)).Hash){throw $file.Name}
}
$p=Start-Process -FilePath "$root\Uninstall\unins000.exe" -WindowStyle Hidden -ArgumentList "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG=`"$pwd\build\uninstall.log`"" -Wait -PassThru
if($p.ExitCode -or (Test-Path -LiteralPath $root)){throw 'Uninstall failed'}
'PASS: payload, hashes, registration script launch, cleanup'

