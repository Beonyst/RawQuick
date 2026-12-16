#Requires -RunAsAdministrator
param([Parameter(Mandatory)][ValidateSet('Install','Uninstall')][string]$Action)
$ErrorActionPreference='Stop'
$thumb='BUILD_THUMBPRINT'
if($thumb -notmatch '^[A-F0-9]{40}$'){throw 'Use the generated dist\setup.ps1'}
$store="Cert:\LocalMachine\TrustedPeople\$thumb"
$name='RawQuick.Extract'
$package=Get-AppxPackage -Name $name | Where-Object Publisher -eq 'CN=RawQuick Local'
$marker=Join-Path $env:ProgramData "RawQuick-$thumb.installed"
if($Action -eq 'Uninstall'){
    if($package){
        if(!(Test-Path -LiteralPath $marker)){throw 'Use the setup script from the installed build.'}
        Remove-AppxPackage -Package $package.PackageFullName
    }
    if(Test-Path -LiteralPath $marker){
        if(Test-Path -LiteralPath $store){Remove-Item -LiteralPath $store}
        Remove-Item -LiteralPath $marker
    }
    return
}
if($package -or (Test-Path -LiteralPath $store) -or (Test-Path -LiteralPath $marker)){
    throw 'Existing installation or certificate. Uninstall the previous build first.'
}
foreach($file in 'RawCommand.dll','RawWorker.exe','libraw.dll','RawQuick.msix','Logo.png','Small.png','msvcp140.dll','vcruntime140.dll','vcruntime140_1.dll'){
    if(!(Test-Path -LiteralPath (Join-Path $PSScriptRoot $file) -PathType Leaf)){throw "Missing $file"}
}
$cer=Join-Path $PSScriptRoot 'RawQuick.cer'
if([Security.Cryptography.X509Certificates.X509Certificate2]::new($cer).Thumbprint -ne $thumb){throw 'Unexpected certificate'}
$msix=Join-Path $PSScriptRoot 'RawQuick.msix'
New-Item -Path $marker -ItemType File -ErrorAction Stop | Out-Null
try {
    Import-Certificate -FilePath $cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople | Out-Null
    $signature=Get-AuthenticodeSignature -LiteralPath $msix
    if($signature.SignerCertificate.Thumbprint -ne $thumb){throw 'Unexpected package signer'}
    Add-AppxPackage -Path $msix -ExternalLocation $PSScriptRoot
} catch {
    if(Test-Path -LiteralPath $store){Remove-Item -LiteralPath $store}
    Remove-Item -LiteralPath $marker
    throw
}
Get-AppxPackage -Name $name | Select-Object Name,Version,Status
