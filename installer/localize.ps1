# Embed a literal catalog so registration and the manual installer work offline.
param([Parameter(Mandatory)][string]$Script)
$ErrorActionPreference='Stop'
$json=Get-Content "$PSScriptRoot\strings.json" -Raw -Encoding UTF8
$catalog=$json | ConvertFrom-Json
foreach($entry in $catalog.PSObject.Properties){
    foreach($code in 'en','ru','de','fr','es'){
        if(!$entry.Value.$code){throw "Missing $code translation of $($entry.Name)"}
    }
}
$loader=@'
if(!$lang){
    if(!('RawQuick.Language' -as [type])){
        Add-Type -Namespace RawQuick -Name Language -MemberDefinition '[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern ushort GetUserDefaultUILanguage();'
    }
    $lang=switch ([RawQuick.Language]::GetUserDefaultUILanguage() -band 1023) {
        25 {'ru'} 7 {'de'} 12 {'fr'} 10 {'es'} default {'en'}
    }
}
if($lang -notin 'en','ru','de','fr','es'){$lang='en'}
$catalog=ConvertFrom-Json -InputObject @DATA@
$text=@{}
foreach($entry in $catalog.PSObject.Properties){$text[$entry.Name]=$entry.Value.$lang}
'@
$literal="@'"+[Environment]::NewLine+$json+[Environment]::NewLine+"'@"
$Script.Replace('# @LOCALIZATION@',$loader.Replace('@DATA@',$literal))
