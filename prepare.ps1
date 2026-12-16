$ErrorActionPreference='Stop'
if (!(Test-Path build/raw.zip)) {
    curl.exe -fsSL https://www.libraw.org/data/LibRaw-0.22.3-Win64.zip -o build/raw.zip
}
if ((Get-FileHash build/raw.zip).Hash -ne '4E2213A0B10E32199A30B9114A61376CDB40F94DF861262B4A6DCA659701276B') {throw 'LibRaw checksum mismatch'}
if (!(Test-Path build/LibRaw-0.22.3/lib/libraw.lib)) {Expand-Archive build/raw.zip build -Force}
Add-Type -AssemblyName System.Drawing
foreach($size in 44,150) {
    $bmp=New-Object Drawing.Bitmap($size,$size)
    $g=[Drawing.Graphics]::FromImage($bmp)
    $g.Clear([Drawing.Color]::MidnightBlue)
    $g.DrawString('JPG',(New-Object Drawing.Font('Arial',($size*0.27),[Drawing.FontStyle]::Bold)),[Drawing.Brushes]::White,0,($size*0.27))
    $name=if($size -eq 44){'Small'}else{'Logo'}
    $bmp.Save("$pwd\dist\$name.png",[Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}
