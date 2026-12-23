$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$folder=$env:RawQuickDir
$action=$env:RawQuickAction
$thumb='@THUMB@'
$certPath="Cert:\LocalMachine\TrustedPeople\$thumb"
$key='HKLM:\SOFTWARE\RawQuick.Extract'
$sid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$utf8=[Text.UTF8Encoding]::new($true)
$start=Get-Date
$lang=$env:RawQuickLanguage
# @LOCALIZATION@
$stage=$text.Start
$created=$certAttempted=$deploy=$cleanupFailed=$false

function Trace-Line([string]$message) {
    try {
        $line="[$(Get-Date -Format o)] [$action] $message"
        [IO.File]::AppendAllText($env:RawQuickLog,$line+[Environment]::NewLine,$utf8)
    } catch { [Console]::Error.WriteLine($_.Exception.Message) }
}
function Step([string]$name) {
    $script:stage=$name
    Trace-Line "STEP $name"
}
function Get-RawQuickPackage {
    Get-AppxPackage -Name RawQuick.Extract | Where-Object Publisher -eq 'CN=RawQuick Local'
}
function Trace-Events([string]$details) {
    $id=[regex]::Match($details,'(?i)\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b').Value
    if($id){
        Trace-Line "ActivityID candidate: $id"
        try {
            Get-AppxLog -ActivityId $id -ErrorAction Stop | Select-Object -First 30 |
                ForEach-Object { Trace-Line "AppxLog $($_.Id) $($_.Message)" }
        } catch { Trace-Line "Get-AppxLog: $_" }
    }
    try {
        $query=@{LogName='Microsoft-Windows-AppXDeploymentServer/Operational';StartTime=$start.AddSeconds(-2)}
        Get-WinEvent -FilterHashtable $query -MaxEvents 150 -ErrorAction Stop |
            Where-Object { $_.Message -match 'RawQuick' -or ($id -and "$($_.ActivityId)" -eq $id) } |
            Select-Object -First 30 | ForEach-Object {
                Trace-Line "Event $($_.Id) ActivityID=$($_.ActivityId) $($_.Message)"
            }
    } catch { Trace-Line "Event log: $_" }
}
function Test-DeploymentSupport {
    Step $text.Support
    if(![Environment]::Is64BitProcess){throw $text.Need64}
    foreach($cmd in 'Add-AppxPackage','Get-AppxPackage','Remove-AppxPackage','Import-Certificate'){
        $c=Get-Command $cmd -ErrorAction Stop
        Trace-Line "$cmd $($c.Source) $($c.Version)"
        if($cmd -eq 'Add-AppxPackage' -and !$c.Parameters.ContainsKey('ExternalLocation')){
            throw $text.External
        }
    }
    foreach($name in 'AppXSvc','ClipSVC','StateRepository'){
        $service=Get-Service -Name $name -ErrorAction SilentlyContinue
        Trace-Line "$name status=$($service.Status) start=$($service.StartType)"
        if($name -eq 'AppXSvc' -and (!$service -or $service.StartType -eq 'Disabled')){
            throw $text.NoService
        }
    }
    $policy=Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx' -ErrorAction SilentlyContinue
    Trace-Line "Policy AllowAllTrustedApps=$($policy.AllowAllTrustedApps) BlockNonAdminUserInstall=$($policy.BlockNonAdminUserInstall)"
    if($null -ne $policy.AllowAllTrustedApps -and $policy.AllowAllTrustedApps -eq 0){
        throw $text.Policy
    }
}
function Remove-OwnedPackage {
    $p=Get-RawQuickPackage
    if($p){
        if($p.Version.ToString() -ne '1.0.3.0'){throw "$($text.Version): $($p.PackageFullName)"}
        Trace-Line "Remove-AppxPackage $($p.PackageFullName)"
        Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop
        if(Get-RawQuickPackage){throw $text.RemoveFailed}
    } else { Trace-Line 'Package not registered' }
}
function Remove-OwnedCertificate {
    if(Test-Path -LiteralPath $certPath){
        Trace-Line "Removing certificate $thumb"
        Remove-Item -LiteralPath $certPath
    }
}
function Undo-Registration {
    Trace-Line 'Rollback begin'
    try {
        if($deploy){Remove-OwnedPackage}
        if($certAttempted){Remove-OwnedCertificate}
        Remove-Item -LiteralPath $key
        Trace-Line 'Rollback OK'
    } catch {
        Trace-Line "Rollback failed: $_"
        $script:cleanupFailed=$true
    }
}
try {
    Trace-Line "RawQuick 1.0.3 OS=$([Environment]::OSVersion.Version) PS=$($PSVersionTable.PSVersion) x64=$([Environment]::Is64BitProcess) folder=$folder"
    if($action -notin 'Check','Install','Uninstall','CheckOwner'){throw $text.Action}
    if($action -in 'Check','Install'){Test-DeploymentSupport}
    Step $text.Existing
    $existing=Get-RawQuickPackage
    Trace-Line "Installed package=$($existing.PackageFullName)"
    if($action -in 'Uninstall','CheckOwner'){
        if(!(Test-Path -LiteralPath $key)){
            if($existing){throw $text.NoRecord}
            exit 0
        }
        $record=Get-ItemProperty -LiteralPath $key
        if($record.Owner -ne $sid -or $record.Thumb -ne $thumb){throw $text.Owner}
        if($action -eq 'CheckOwner'){exit 0}
        Step $text.Remove
        Remove-OwnedPackage
        Step $text.Cleanup
        Remove-OwnedCertificate
        Remove-Item -LiteralPath $key
    } else {
        if($existing -or (Test-Path -LiteralPath $key) -or (Test-Path -LiteralPath $certPath)){
            throw $text.Previous
        }
        Step $text.Account
        $session=[Diagnostics.Process]::GetCurrentProcess().SessionId
        $explorer=Get-CimInstance Win32_Process -Filter "Name='explorer.exe' AND SessionId=$session" | Select-Object -First 1
        if($explorer -and (Invoke-CimMethod -InputObject $explorer -MethodName GetOwnerSid).Sid -ne $sid){
            throw $text.Admin
        }
        if($action -eq 'Check'){Trace-Line 'Preflight OK';exit 0}
        Step $text.Verify
        $cer=Join-Path $folder 'RawQuick.cer'
        $msix=Join-Path $folder 'RawQuick.msix'
        if((Get-FileHash -LiteralPath $cer).Hash -ne '@CER@' -or
           (Get-FileHash -LiteralPath $msix).Hash -ne '@MSIX@'){throw $text.Integrity}
        $cert=[Security.Cryptography.X509Certificates.X509Certificate2]::new($cer)
        $signature=Get-AuthenticodeSignature -LiteralPath $msix
        Trace-Line "SHA256 OK. Signer=$($cert.Subject) thumbprint=$thumb from=$($cert.NotBefore.ToString('o')) until=$($cert.NotAfter.ToString('o')) status=$($signature.Status)"
        if($cert.Thumbprint -ne $thumb -or $signature.SignerCertificate.Thumbprint -ne $thumb -or $signature.Status -eq 'HashMismatch'){
            throw $text.Signature
        }
        if($start -lt $cert.NotBefore -or $start -gt $cert.NotAfter){
            throw $text.Date
        }
        Step $text.Record
        New-Item -Path $key | Out-Null
        $created=$true
        New-ItemProperty -LiteralPath $key -Name Owner -Value $sid | Out-Null
        New-ItemProperty -LiteralPath $key -Name Thumb -Value $thumb | Out-Null
        Step $text.Trust
        $certAttempted=$true
        Import-Certificate -FilePath $cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople | Out-Null
        $trusted=Get-Item -LiteralPath $certPath
        if($trusted.Thumbprint -ne $thumb -or (Test-Path -LiteralPath "Cert:\LocalMachine\Disallowed\$thumb") -or
           (Test-Path -LiteralPath "Cert:\CurrentUser\Disallowed\$thumb")){
            throw $text.Forbidden
        }
        # Generic Authenticode chain validation may not recognize end-entity trust for MSIX.
        $signature=Get-AuthenticodeSignature -LiteralPath $msix
        Trace-Line "TrustedPeople match. Authenticode=$($signature.Status) $($signature.StatusMessage)"
        Step $text.Deploy
        $deploy=$true
        Add-AppxPackage -Path $msix -ExternalLocation $folder -ErrorAction Stop
        Step $text.Status
        $installed=Get-RawQuickPackage
        Trace-Line "$($installed.PackageFullName) status=$($installed.Status)"
        if(!$installed -or $installed.Status -ne 'Ok' -or $installed.Version.ToString() -ne '1.0.3.0'){
            throw $text.NotInstalled
        }
    }
    Trace-Line 'OK'
    exit 0
} catch {
    $err=$_
    $details="$($err.Exception.Message) $($err.ErrorDetails.Message)"
    $hr='0x{0:X8}' -f $err.Exception.HResult
    $codes=@([regex]::Matches($details,'(?i)0x[0-9a-f]{8}') | ForEach-Object Value | Select-Object -Unique)
    $codeText=if($codes.Count){'HRESULT '+($codes -join ', ')}else{"$($text.ErrorCode) $hr"}
    Trace-Line "ERROR $stage | $codeText | .NET $hr | $($err.FullyQualifiedErrorId) | $details"
    Trace-Line "$($err.Exception.ToString()) $($err.ScriptStackTrace)"
    if($created){Undo-Registration}
    if($deploy -or $action -eq 'Uninstall'){Trace-Events $details}
    $hint=switch -Regex ($codes -join ' ') {
        '800B0109|800B010A' {$text.Chain;break}
        '80073CFF|80073D01' {$text.Blocked;break}
        '80073D02' {$text.Busy;break}
        '80073CF3|80073CFB' {$text.Conflict;break}
        '80070005' {$text.Access;break}
        default {''}
    }
    # Keep the original Windows error in the diagnostic log, even when its
    # language differs from the wizard or the user needs the English fallback.
    $brief=$err.Exception.Message
    if($text.Values -notcontains $brief -and !$brief.StartsWith($text.Version)){
        $brief=if($hint){''}else{$text.WindowsError}
    }
    if($cleanupFailed){$hint+=" $($text.Rollback)"}
    $lines=@($stage,$codeText,$brief,$hint) | Where-Object {$_}
    [IO.File]::WriteAllText($env:RawQuickError,($lines -join [Environment]::NewLine),$utf8)
    exit 1
}
