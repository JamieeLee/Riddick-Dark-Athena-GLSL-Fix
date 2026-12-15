# Changelog

## v1.1.3 — In development

- Check Steam and GOG first. Search local drives automatically when neither finds a shader.
- Choose among detected copies by number. Show C only for multiple installs. Use S to rescan drives.
- Ignore loose shader files during automatic detection.

## v1.1.2 — Development build

- Browse opens the current shader folder in File Explorer and selects the shader.
- Press C to choose another installation. The file picker starts in the current shader folder when available.

## v1.1.1 — Development build

- Simplified the menu to Install and Uninstall.
- Uninstall verifies the restored shader before deleting the backup. It can also remove an identical backup left over from v1.1.0.
- Show recovery availability when an installed fix has no backup. Uninstall recovers the original automatically.

## v1.1.0 — Development build

- Added an offline Windows patcher with Steam and GOG detection and manual file selection.
- Reuse a single verified backup and recover the original from either supported patch when the backup is missing.
- Verify shader contents before replacement and after writing. Reject partial patches and damaged backups.
- Added install and restore tests for CRLF and LF files.

## v1.0.0 — November 2026

- Added a ready-to-use `HLInclude_GLSL.xrg` replacement file for drag-and-drop installation.
- Replaced the `tex2DBias` and `texCubeBias` helper functions with macros while retaining their original texture-bias arguments.
- Kept an optional offline PowerShell patcher for modifying an untouched local shader file.
- Initial in-game validation: NVIDIA GeForce RTX 4070 SUPER. Wider compatibility and the script installer remain unverified.
