$ErrorActionPreference = 'Stop'
$InstallPath = Join-Path $env:LOCALAPPDATA 'FileUtilities'
New-Item -ItemType Directory -Path $InstallPath -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'ExplorerRefresh.cs') -Destination $InstallPath -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'FileUtilities.ps1') -Destination $InstallPath -Force
$Script = Join-Path $InstallPath 'FileUtilities.ps1'
$Root = 'HKCU:\Software\Classes\Directory\Background\shell\FileUtilities'
if (Test-Path $Root) { Remove-Item $Root -Recurse -Force }
function Add-Menu($Key, $Label) {
    New-Item -Path $Key -Force | Out-Null
    New-ItemProperty -Path $Key -Name MUIVerb -Value $Label -Force | Out-Null
    New-ItemProperty -Path $Key -Name SubCommands -Value '' -Force | Out-Null
    New-Item -Path "$Key\shell" -Force | Out-Null
}
function Add-Command($Key, $Label, $Action) {
    New-Item -Path $Key -Force | Out-Null
    New-ItemProperty -Path $Key -Name MUIVerb -Value $Label -Force | Out-Null
    New-Item -Path "$Key\command" -Force | Out-Null
    $Command = 'powershell.exe -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "{0}" -Action {1} -Path "%V\."' -f $Script, $Action
    Set-Item -Path "$Key\command" -Value $Command
}
Add-Menu $Root 'File Utilities'
foreach ($Date in @('Created', 'Modified')) {
    $Order = if ($Date -eq 'Created') { '01' } else { '02' }
    $Key = "$Root\shell\${Order}$Date"
    Add-Menu $Key "Rename by Date $Date"
    Add-Command "$Key\shell\01First" 'First Word + Timestamp' "${Date}First"
    Add-Command "$Key\shell\02Parent" 'Parent Directory + Timestamp' "${Date}Parent"
    Add-Command "$Key\shell\03Full" 'Full Timestamp' "${Date}Full"
    Add-Command "$Key\shell\04Rand" 'Date + Rand' "${Date}Rand"
}
Add-Command "$Root\shell\03Move" 'Move Files to Current Folder' 'Move'
Add-Command "$Root\shell\04Clean" 'Remove Empty Subdirectories' 'Clean'
Add-Command "$Root\shell\05Undo" 'Undo Last File Operation' 'Undo'
Write-Host 'File Utilities installed. Right-click a folder background and select Show more options.'
