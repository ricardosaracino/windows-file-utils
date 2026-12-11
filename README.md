# File Utilities

A lightweight Windows File Explorer context menu extension for recursively renaming, moving and organizing files using native PowerShell.

No administrator privileges, third-party dependencies or background services are required.

## Features

- Eight recursive rename commands using creation or last modified timestamps.
- Move files from subdirectories into the current directory.
- Remove empty subdirectories.
- Automatically resolve duplicate filenames with `(1)`, `(2)`, etc.
- Single-level global undo for rename and move operations.
- A dismissible progress dialog that closes automatically once the action finishes and the dialog has been visible for at least two seconds.
- File Explorer refreshes affected folders when the action finishes.
- No previews, confirmation dialogs or success notifications.

## Requirements

- Windows 10 or Windows 11.
- Windows PowerShell 5.1 with Windows Forms available.

## Installation

Extract the project files, open PowerShell in the extracted directory and run:

```powershell
Get-ChildItem -Filter *.ps1 | Unblock-File
powershell.exe -ExecutionPolicy Bypass -File .\Install.ps1
```

The installer copies the application script and Explorer refresh source into `%LOCALAPPDATA%\FileUtilities` and registers the context menu for the current Windows user. Re-running the installer updates the existing registration and preserves undo history.

### Execution policy

If PowerShell reports that running scripts is disabled, use the installation command above. Its execution policy override applies only to the launched process. Review downloaded scripts before unblocking or executing them.

Alternatively, enable local scripts for your Windows user:

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

Group Policy may override either setting.

## Usage

Open a directory in File Explorer and right-click an empty area inside it. On Windows 11, select **Show more options**, then **File Utilities**.

```text
File Utilities
├── Rename by Date Created
│   ├── First Word + Timestamp
│   ├── Parent Directory + Timestamp
│   ├── Full Timestamp
│   └── Date + Rand
├── Rename by Date Modified
│   ├── First Word + Timestamp
│   ├── Parent Directory + Timestamp
│   ├── Full Timestamp
│   └── Date + Rand
├── Move Files to Current Folder
├── Remove Empty Subdirectories
└── Undo Last File Operation
```

Commands execute immediately. You can dismiss the progress dialog while the action continues. Rename operations include files in the current directory and its subdirectories. Hidden files and directories are not normally enumerated; symbolic links and junctions encountered during traversal are skipped.

### Rename formats

Example input: `Summer Vacation Photo.jpg` in a directory named `Pictures`.

| Command | Example output |
| --- | --- |
| First Word + Timestamp | `Summer 261210051300.jpg` |
| Parent Directory + Timestamp | `Pictures 261210051300.jpg` |
| Full Timestamp | `202612100513001234.jpg` |
| Date + Rand | `20261210-a8b2c91f.jpg` |

Both date submenus use the same formats. Date Created uses `CreationTime`; Date Modified uses `LastWriteTime`. Timestamps use local time. First Word uses the portion before the first space, Parent Directory uses the immediate containing folder, and Date + Rand uses eight hexadecimal characters from a new GUID. Original file extensions are preserved.

### Move and cleanup

**Move Files to Current Folder** flattens nested files into the current folder, leaving files already there unchanged. **Remove Empty Subdirectories** removes empty descendant folders from the bottom up, including checks for hidden contents. It does not delete the current folder.

### Duplicate filenames

Existing files are not overwritten. Conflicting names receive incremental suffixes before the extension:

```text
Photo.jpg
Photo (1).jpg
Photo (2).jpg
```

### Undo

The most recent successful rename or move batch is recorded in:

```text
%LOCALAPPDATA%\FileUtilities\History.json
```

Undo is global, regardless of the folder from which it is invoked. It reverses recorded changes in reverse order, checks file size and modification time, refuses to overwrite existing original paths, and recreates missing parent folders when needed. Successfully reversed entries are removed; failed entries remain available for retry. The history file is deleted when all entries are reversed.

A new successful rename or move replaces the previous history. Empty-directory cleanup does not replace history and cannot itself be undone. History contains file paths and metadata, not backups of file contents. Interrupted operations or changes made by other programs may prevent complete recovery.

## Project structure

```text
FileUtilities/
├── Install.ps1
├── Uninstall.ps1
├── FileUtilities.ps1
├── ExplorerRefresh.cs
└── README.md
```

The installed directory contains `FileUtilities.ps1`, `ExplorerRefresh.cs` and, after a successful file operation, `History.json`. A named mutex prevents concurrent operations in the same Windows session for the current user.

## Uninstallation

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\Uninstall.ps1
```

This removes the context menu registration while preserving the installed script and undo history.

## Safety and limitations

- Commands run immediately and recursively; test on disposable files first.
- Undo is not a backup and only covers the latest recorded rename or move batch.
- Errors are displayed in a Windows dialog after the progress dialog closes.
- Windows Explorer integration has not been runtime-verified in the development environment.
