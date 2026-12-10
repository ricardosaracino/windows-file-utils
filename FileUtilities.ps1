param([string]$Action, [string]$Path)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$HistoryPath = Join-Path $PSScriptRoot 'History.json'
$Errors = [System.Collections.Generic.List[string]]::new()

function Get-UniquePath($Directory, $Name, $Extension, $Source) {
    $Candidate = Join-Path $Directory "$Name$Extension"
    $Counter = 1
    while ((Test-Path -LiteralPath $Candidate) -and $Candidate -ne $Source) {
        $Candidate = Join-Path $Directory "$Name ($Counter)$Extension"
        $Counter++
    }
    return $Candidate
}
function Save-History($Entries) {
    if ($Entries.Count -eq 0) {
        if (Test-Path -LiteralPath $HistoryPath) { Remove-Item -LiteralPath $HistoryPath }
    } else {
        ConvertTo-Json -InputObject @($Entries) -Depth 4 | Set-Content -LiteralPath $HistoryPath -Encoding UTF8
    }
}
function Get-Files($Directory) {
    # Do not descend into junctions or symbolic links.
    Get-ChildItem -LiteralPath $Directory -File | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) }
    foreach ($Folder in Get-ChildItem -LiteralPath $Directory -Directory) {
        if (-not ($Folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) { Get-Files $Folder.FullName }
    }
}
function Get-Folders($Directory) {
    foreach ($Folder in Get-ChildItem -LiteralPath $Directory -Directory) {
        if (-not ($Folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            Get-Folders $Folder.FullName
            $Folder
        }
    }
}
$Mutex = [Threading.Mutex]::new($false, 'Local\FileUtilities-' + [Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
$Locked = $false
try {
    try { $Locked = $Mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $Locked = $true }
    if (-not $Locked) { throw 'Another File Utilities operation is running.' }
    if ($Action -eq 'Undo') {
        if (-not (Test-Path -LiteralPath $HistoryPath)) { throw 'There is no operation to undo.' }
        $History = @(Get-Content -LiteralPath $HistoryPath -Raw | ConvertFrom-Json)
        for ($i = $History.Count - 1; $i -ge 0; $i--) {
            $Entry = $History[$i]
            try {
                $File = Get-Item -LiteralPath $Entry.NewPath
                if ($File.PSIsContainer -or $File.Length -ne $Entry.Length -or $File.LastWriteTimeUtc.Ticks.ToString() -ne $Entry.Modified) { throw 'File has changed.' }
                if (Test-Path -LiteralPath $Entry.OriginalPath) { throw 'Original path already exists.' }
                $Parent = Split-Path -LiteralPath $Entry.OriginalPath
                if (-not (Test-Path -LiteralPath $Parent)) { [IO.Directory]::CreateDirectory($Parent) | Out-Null }
                [IO.File]::Move($Entry.NewPath, $Entry.OriginalPath)
                $History = @($History | Where-Object { $_ -ne $Entry })
                Save-History $History
            } catch { $Errors.Add("$($Entry.NewPath): $($_.Exception.Message)") }
        }
    } else {
        $Path = (Get-Item -LiteralPath $Path).FullName
        if ($Action -eq 'Clean') {
            foreach ($Folder in @(Get-Folders $Path)) {
                try {
                    if (-not (Get-ChildItem -LiteralPath $Folder.FullName -Force | Select-Object -First 1)) {
                        [IO.Directory]::Delete($Folder.FullName, $false)
                    }
                } catch { $Errors.Add("$($Folder.FullName): $($_.Exception.Message)") }
            }
        } else {
            if ($Action -notmatch '^(Move|(Created|Modified)(First|Parent|Full|Rand))$') { throw 'Unknown action.' }
            $Files = @(Get-Files $Path)
            if ($Action -eq 'Move') { $Files = @($Files | Where-Object { $_.DirectoryName -ne $Path }) }
            if ($Files.Count -eq 0) { return }
            $History = [System.Collections.Generic.List[object]]::new()
            foreach ($File in $Files) {
                try {
                    $Directory = $File.DirectoryName
                    $Name = $File.BaseName
                    if ($Action -eq 'Move') { $Directory = $Path } else {
                        $Date = if ($Action.StartsWith('Created')) { $File.CreationTime } else { $File.LastWriteTime }
                        switch -Regex ($Action) {
                            'First$' { $Name = $File.BaseName.Split(' ')[0] + ' ' + $Date.ToString('yyMMddHHmmss') }
                            'Parent$' { $Name = $File.Directory.Name + ' ' + $Date.ToString('yyMMddHHmmss') }
                            'Full$' { $Name = $Date.ToString('yyyyMMddHHmmssffff') }
                            'Rand$' { $Name = $Date.ToString('yyyyMMdd') + '-' + (New-Guid).ToString().Substring(0, 8) }
                        }
                    }
                    $Target = Get-UniquePath $Directory $Name $File.Extension $File.FullName
                    if ($Target -eq $File.FullName) { continue }
                    $Entry = [pscustomobject]@{ OriginalPath = $File.FullName; NewPath = $Target; Length = $File.Length; Modified = $File.LastWriteTimeUtc.Ticks.ToString() }
                    [IO.File]::Move($File.FullName, $Target)
                    $History.Add($Entry)
                    Save-History ($History.ToArray())
                } catch { $Errors.Add("$($File.FullName): $($_.Exception.Message)") }
            }
        }
    }
} catch { $Errors.Add($_.Exception.Message) }
finally {
    if ($Locked) { $Mutex.ReleaseMutex() }
    $Mutex.Dispose()
    if ($Errors.Count -gt 0) {
        [System.Windows.Forms.MessageBox]::Show(($Errors -join [Environment]::NewLine), 'File Utilities - Errors', 'OK', 'Error') | Out-Null
    }
}
