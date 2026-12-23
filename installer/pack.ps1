$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot)
if(!(Test-Path build)){New-Item -ItemType Directory build | Out-Null}
if(!(Test-Path build/inno.zip)){
    curl.exe -fsSL https://api.nuget.org/v3-flatcontainer/tools.innosetup/6.7.3/tools.innosetup.6.7.3.nupkg -o build/inno.zip
}
if((Get-FileHash build/inno.zip).Hash -ne 'F780898E402FF80612CC8D9FCB8C6E02932BD1CB4C900FFDAA31F9341CFB49F4'){throw 'Unexpected compiler archive'}
Expand-Archive build/inno.zip build/inno -Force
$compiler='.\build\inno\tools\ISCC.exe'
if((Get-AuthenticodeSignature $compiler).Status -ne 'Valid'){throw 'Invalid Inno Setup compiler signature'}
$cert=[Security.Cryptography.X509Certificates.X509Certificate2]::new("$pwd\dist\RawQuick.cer")
if((Get-AuthenticodeSignature dist/RawQuick.msix).SignerCertificate.Thumbprint -ne $cert.Thumbprint){throw 'Wrong signing certificate'}
$script=(Get-Content installer/register.ps1 -Raw -Encoding UTF8).Replace('@THUMB@',$cert.Thumbprint).Replace('@CER@',(Get-FileHash dist/RawQuick.cer).Hash).Replace('@MSIX@',(Get-FileHash dist/RawQuick.msix).Hash)
$script=& "$PSScriptRoot\localize.ps1" -Script $script
[void][scriptblock]::Create($script)
[IO.File]::WriteAllText("$pwd\build\registration.ps1",$script,[Text.UTF8Encoding]::new($true))
& "$PSScriptRoot\embed.ps1" build/registration.ps1 build/registration.iss
foreach($file in 'Privacy.txt','Privacy-en.txt','Privacy-de.txt','Privacy-fr.txt','Privacy-es.txt','messages.iss','RawQuick.iss'){
    [IO.File]::WriteAllText("$pwd\build\$file",(Get-Content "installer/$file" -Encoding UTF8 -Raw),[Text.UTF8Encoding]::new($true))
}
& $compiler /Qp build/RawQuick.iss
if($LASTEXITCODE){throw 'Installer compilation failed'}
Get-FileHash .\RawQuick-Setup-x64.exe | Format-List Hash
