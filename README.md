# Windows `.bat` + WPF Utilities

A collection of standalone Windows utilities wrapped in single `.bat` files with PowerShell + WPF interfaces. Built for everyday local PC tasks with **zero installs** and **no administrator prompt required on startup**.

## Repository Structure

```text
win-bat-wpf-utilities/
├── README.md
├── App & Shortcut Launcher.bat
├── Bulk File Renamer.bat
├── file finder.bat
├── Folder Size & Big Files Inspector.bat
└── Removable Disks Panel.bat
```

## Included Tools

* **`App & Shortcut Launcher.bat`** — Launches frequent apps and shortcuts quickly from a clean interface.
* **`Bulk File Renamer.bat`** — Batch-renames files with preview and pattern options.
* **`file finder.bat`** — Recursively searches files by path and criteria.
* **`Folder Size & Big Files Inspector.bat`** — Scans folders or drives to rank space-heavy subfolders and large files, with minimum size filtering and percentage share bars.
* **`Removable Disks Panel.bat`** — Inspects and manages removable drives and USB devices.

## How to Run

1. Download or clone the repository.
2. Double-click any `.bat` file to launch its WPF interface (or run it from `cmd.exe` / PowerShell).
3. No separate installation is required on standard Windows setups with PowerShell and `.NET` WPF assemblies available.

## Notes

* Most tools run without elevation; specific system actions may still be limited by standard Windows permissions.
* Avoid hardcoding personal usernames or private local paths before sharing scripts publicly.
