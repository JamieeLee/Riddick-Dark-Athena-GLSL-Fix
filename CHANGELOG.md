# Changelog

## v1.1.0 — December 2026

- Added a portable Windows installer for the existing GLSL fix. Run `RUN_PATCHER.cmd` to install or uninstall.
- Detect Steam and GOG installations first, then search local drives if needed. Choose between detected copies and open the selected shader folder in Explorer.
- Save one verified original backup. Uninstall verifies the restored shader before removing the backup.
- Recover the original offline if the backup is missing and either supported patch is installed.
- Added automated tests for installation, cleanup, recovery and game detection.

## v1.0.0 — November 2026

- Added a ready-to-use `HLInclude_GLSL.xrg` replacement file for drag-and-drop installation.
- Replaced the `tex2DBias` and `texCubeBias` helper functions with macros while retaining their original texture-bias arguments.
- Kept an optional offline PowerShell patcher for modifying an untouched local shader file.
- Initial in-game validation: NVIDIA GeForce RTX 4070 SUPER. Wider compatibility and the script installer remain unverified.
