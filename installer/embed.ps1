param([string]$Source,[string]$Destination)
$lines=Get-Content -LiteralPath $Source -Encoding UTF8
$parts=($lines | ForEach-Object {"  Result := Result + '"+$_.Replace("'","''")+"' + #13#10;"}) -join "`r`n"
$content="function Registration(): String;`r`nbegin`r`n  Result := '';`r`n$parts`r`nend;"
[IO.File]::WriteAllText((Join-Path $pwd $Destination),$content,[Text.UTF8Encoding]::new($true))
