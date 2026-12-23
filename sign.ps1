$ErrorActionPreference='Stop'
$cert=New-SelfSignedCertificate -Type CodeSigningCert -Subject 'CN=RawQuick Local' -CertStoreLocation Cert:\CurrentUser\My -KeyExportPolicy NonExportable -NotAfter (Get-Date).AddYears(2) -TextExtension '2.5.29.19={critical}{text}ca=0'
try {
    signtool.exe sign /fd SHA256 /sha1 $cert.Thumbprint dist\RawQuick.msix
    if($LASTEXITCODE){throw 'Signing failed'}
    Export-Certificate -Cert $cert -FilePath "$pwd\dist\RawQuick.cer" -Force | Out-Null
    $setup=(Get-Content .\setup.ps1 -Raw).Replace('BUILD_THUMBPRINT',$cert.Thumbprint)
    $setup=& .\installer\localize.ps1 -Script $setup
    Set-Content -LiteralPath dist\setup.ps1 -Value $setup -Encoding UTF8
} finally {
    Remove-Item -LiteralPath "Cert:\CurrentUser\My\$($cert.Thumbprint)" -DeleteKey
}
