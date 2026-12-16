$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$folder=$env:RawQuickDir
$action=$env:RawQuickAction
$thumb='@THUMB@'
$certPath="Cert:\LocalMachine\TrustedPeople\$thumb"
$key='HKLM:\SOFTWARE\RawQuick.Extract'
$sid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
function Get-RawQuickPackage {
    Get-AppxPackage -Name RawQuick.Extract | Where-Object Publisher -eq 'CN=RawQuick Local'
}
try {
    if($action -notin 'Check','Install','Uninstall','CheckOwner'){throw 'Invalid action'}
    $existing=Get-RawQuickPackage
    if($action -in 'Uninstall','CheckOwner'){
        if(!(Test-Path -LiteralPath $key)){
            if($existing){throw 'Missing installation record'}
            exit 0
        }
        $record=Get-ItemProperty -LiteralPath $key
        if($record.Owner -ne $sid -or $record.Thumb -ne $thumb){throw 'Для удаления войдите в ту учётную запись, из которой установили RawQuick.'}
        if($action -eq 'CheckOwner'){exit 0}
        if($existing){Remove-AppxPackage -Package $existing.PackageFullName}
        if(Test-Path -LiteralPath $certPath){Remove-Item -LiteralPath $certPath}
        Remove-Item -LiteralPath $key
    } else {
        if($existing -or (Test-Path -LiteralPath $key) -or (Test-Path -LiteralPath $certPath)){
            throw 'Сначала удалите предыдущую установку RawQuick под учётной записью, которая её установила.'
        }
        $session=[Diagnostics.Process]::GetCurrentProcess().SessionId
        $explorer=Get-CimInstance Win32_Process -Filter "Name='explorer.exe' AND SessionId=$session" | Select-Object -First 1
        if($explorer -and (Invoke-CimMethod -InputObject $explorer -MethodName GetOwnerSid).Sid -ne $sid){
            throw 'Запустите установку из учётной записи администратора, в которой будете пользоваться Проводником.'
        }
        if($action -eq 'Check'){exit 0}
        $cer=Join-Path $folder 'RawQuick.cer'
        $msix=Join-Path $folder 'RawQuick.msix'
        if((Get-FileHash -LiteralPath $cer).Hash -ne '@CER@' -or
           (Get-FileHash -LiteralPath $msix).Hash -ne '@MSIX@'){throw 'Package integrity check failed'}
        New-Item -Path $key | Out-Null
        $registered=$false
        try {
            New-ItemProperty -LiteralPath $key -Name Owner -Value $sid | Out-Null
            New-ItemProperty -LiteralPath $key -Name Thumb -Value $thumb | Out-Null
            Import-Certificate -FilePath $cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople | Out-Null
            Add-AppxPackage -Path $msix -ExternalLocation $folder
            $registered=$true
            $installed=Get-RawQuickPackage
            if(!$installed -or $installed.Status -ne 'Ok'){throw 'MSIX registration failed'}
        } catch {
            if($registered){Get-RawQuickPackage | Remove-AppxPackage}
            if(Test-Path -LiteralPath $certPath){Remove-Item -LiteralPath $certPath}
            Remove-Item -LiteralPath $key
            throw
        }
    }
    exit 0
} catch {
    [IO.File]::WriteAllText($env:RawQuickError,$_.Exception.Message,[Text.Encoding]::Unicode)
    exit 1
}
