# Inserted only into a disposable test executable. No writes to AppX, registry or certificates.
function Test-DeploymentSupport {Trace-Line 'TEST appx'}
function Get-CimInstance {return $null}
function New-Item {param($Path) Trace-Line "TEST create $Path"}
function New-ItemProperty {param($LiteralPath,$Name,$Value)}
function Remove-Item {param($LiteralPath) Trace-Line "TEST remove $LiteralPath"}
function Get-ItemProperty {param($LiteralPath) [pscustomobject]@{Owner=$sid;Thumb=$thumb}}
function Test-Path {
    param($LiteralPath)
    if($LiteralPath -eq $key){return $action -in 'Uninstall','CheckOwner'}
    return ($LiteralPath -eq $certPath -and ($certAttempted -or $action -eq 'Uninstall'))
}
function Get-Item {param($LiteralPath) [pscustomobject]@{Thumbprint=$thumb}}
function Import-Certificate {param($FilePath,$CertStoreLocation) Trace-Line 'TEST import certificate'}
function Get-AppxPackage {
    param($Name)
    if($script:mockRegistered){
        [pscustomobject]@{Publisher='CN=RawQuick Local';Version=[version]'1.0.2.0';Status='Ok';PackageFullName='TEST'}
    }
}
function Add-AppxPackage {
    param($Path,$ExternalLocation,$ErrorAction)
    $script:mockRegistered=$true
    if($folder -like '*failure-*'){throw 'Сбой развертывания с HRESULT: 0x800B0109. Проверка кириллицы.'}
}
function Remove-AppxPackage {param($Package,$ErrorAction) $script:mockRegistered=$false}
function Get-WinEvent {param($FilterHashtable,$MaxEvents,$ErrorAction) [pscustomobject]@{Id=404;Message='RawQuick TEST event'}}
$mockRegistered=$action -in 'Uninstall','CheckOwner'
