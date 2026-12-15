RIDDICK   /   ASSAULT ON DARK ATHENA
GLSL compatibility fix 1.1.0   |   Portable Windows patcher

Close the game. Extract this ZIP and double-click RUN_PATCHER.cmd.
Steam and GOG are checked first. If neither has the shader, the patcher
searches local fixed and removable drives for System\GL\HLInclude_GLSL.xrg.
This can take several minutes. Inaccessible folders and links are skipped.
One match opens directly. Choose a number if several copies are found.
Check the path before installing or uninstalling.

B opens the shader folder with the file selected.
C switches installations when multiple copies are available.
S scans drives for additional copies, including custom installations.
You can also drag the game folder onto RUN_PATCHER.cmd.
Choose 1 or 2 and type Y to confirm.

1   Install
    Replaces only the tex2DBias and texCubeBias helper definitions.
    Keeps texture bias. Creates one HLInclude_GLSL.xrg.bak beside the
    shader and reuses it. Also recognizes the earlier script's backup.
    On a recognized patched shader with no backup, this option creates
    a verified original backup without changing the installed shader.

2   Uninstall
    Restores and verifies the original, then removes the backup.
    Also removes an identical backup left after an earlier test build restore.
    With no backup, recovery automatically reverses the known shader
    changes and verifies the entire original before writing it back.
    Both patch versions are supported offline. The shader must exist.

Only known original and patched versions are supported. A damaged or
unrecognized backup stops the operation. Keep it separately for review.
For missing or unknown game files use your game client's file verification
after saving any custom modifications. If access is denied, check write
permissions on System\GL. The launcher uses Windows PowerShell 5.1 with
a process-only execution policy. It makes no permanent policy changes.

The tool runs offline. It does not modify EXEs, DLLs, or driver settings.
If the game already works, applying the fix is optional.
Original shader SHA-256 (CRLF)
7df9d100c87e554854a8ab1f11d2544aab52270e8aa205e2ea18055b5d5705ca

Unofficial community project. See LICENSE for the patcher license.
https://github.com/JamieeLee/Riddick-Dark-Athena-GLSL-Fix
