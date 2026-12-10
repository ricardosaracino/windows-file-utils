$ErrorActionPreference = 'Stop'
$Root = 'HKCU:\Software\Classes\Directory\Background\shell\FileUtilities'
if (Test-Path $Root) { Remove-Item $Root -Recurse -Force }
Write-Host 'Context menu removed. Installed script and undo history preserved.'
