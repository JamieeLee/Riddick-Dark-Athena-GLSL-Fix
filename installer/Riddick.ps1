#requires -Version 5.1
param(
    [string]$ShaderPath = '',
    [ValidateSet('Menu','Status','Install','Uninstall','Restore')][string]$Action = 'Menu'
)
$ErrorActionPreference = 'Stop'
$name = 'HLInclude_GLSL.xrg'
$stockHash = '7DF9D100C87E554854A8AB1F11D2544AAB52270E8AA205E2EA18055B5D5705CA'
$encoding = [Text.Encoding]::GetEncoding(28591) # reversible one-byte mapping
$crlf = "`r`n"
$notes = @(
    '// Preserve fragment-stage LOD bias without defining stage-invalid GLSL 1.20 functions.'
    '// GLSL 1.20 preprocessor directives must each fit on one line.'
) -join $crlf
$old2d = 'float4 tex2DBias(sampler2D _tex, float2 _st, float _bias) { return texture2D(_tex, _st, _bias); }'
$oldCube = 'float4 texCubeBias(samplerCube _tex, float3 _str, float _bias) { return textureCube(_tex, _str, _bias); }'
$new2d = '#define tex2DBias(_tex, _st, _bias) texture2D((_tex), (_st), (_bias))'
$newCube = '#define texCubeBias(_tex, _str, _bias) textureCube((_tex), (_str), (_bias))'

function Get-Digest([string]$Text) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash($encoding.GetBytes($Text))).Replace('-','') }
    finally { $sha.Dispose() }
}

function Read-Shader([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.PSIsContainer -or $item.Length -gt 16384 -or
        ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Unsupported file or link: $Path"
    }
    return $encoding.GetString([IO.File]::ReadAllBytes($Path))
}

function Get-ShaderState([string]$Text) {
    # Compare the entire shader after normalizing line endings for identification.
    $lfOnly = !$Text.Contains("`r")
    $body = $Text.Replace($crlf,"`n").Replace("`n",$crlf)
    $original = $body.Replace("$notes$crlf$new2d",$new2d).Replace($new2d,$old2d).Replace($newCube,$oldCube)
    if ((Get-Digest $original) -ne $stockHash) { throw 'Unknown shader. No changes made.' }
    $patched = $original.Replace($old2d,$new2d).Replace($oldCube,$newCube)
    $dropIn = $patched.Replace($new2d,"$notes$crlf$new2d")
    if ($lfOnly) {
        $original = $original.Replace($crlf,"`n")
        $patched = $patched.Replace($crlf,"`n")
        $dropIn = $dropIn.Replace($crlf,"`n")
    }
    if ($Text -ceq $original) { $state = 'Original' }
    elseif ($Text -ceq $patched) { $state = 'Patched' }
    elseif ($Text -ceq $dropIn) { $state = 'Patched (drop-in)' }
    else { throw 'Partial patch or inconsistent line endings. No changes made.' }
    return @{State=$state; Original=$original; Patched=$patched}
}

function Write-Verified([string]$Path,[string]$Text,[string]$Expected) {
    $temp = "$Path.$([guid]::NewGuid()).tmp"
    try {
        [IO.File]::WriteAllBytes($temp,$encoding.GetBytes($Text))
        if ((Read-Shader $temp) -cne $Text) { throw 'Temporary file verification failed.' }
        if ($Expected.Length -eq 0) {
            [IO.File]::Move($temp,$Path) # never overwrite a backup
        } else {
            if ((Read-Shader $Path) -cne $Expected) { throw 'Shader changed during operation. Retry.' }
            [IO.File]::Replace($temp,$Path,[System.Management.Automation.Language.NullString]::Value)
        }
        if ((Read-Shader $Path) -cne $Text) { throw "Verification failed. Check $Path" }
    } finally {
        if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
}

function Invoke-Shader([string]$Path,[string]$Mode) {
    if ([IO.Path]::GetFileName($Path) -ine $name) { throw "Choose $name." }
    $before = Read-Shader $Path
    $info = Get-ShaderState $before
    $backup = "$Path.bak"
    $exists = Test-Path -LiteralPath $backup
    $description = if ($info.State -eq 'Original') { 'None' } else { 'Missing (recovery available)' }
    if ($exists) {
        $saved = Read-Shader $backup
        try { $backupState = (Get-ShaderState $saved).State } catch { throw "Unrecognized backup. Check $backup" }
        if ($backupState -ne 'Original') { throw "Backup is not original. Check $backup" }
        $description = 'Verified original'
    }
    if ($Mode -eq 'Status') {
        $status = if ($info.State -eq 'Original') { 'Not installed' } else { 'Installed' }
        Write-Host "Fix      $status"
        Write-Host "Backup   $description"
        return
    }
    if ($Mode -eq 'Install') {
        if (!$exists) { Write-Verified $backup $info.Original '' }
        if ($info.State -eq 'Original') { Write-Verified $Path $info.Patched $before }
        Write-Host 'Installed. Backup verified.' -ForegroundColor Green
        return
    }

    # Uninstall also accepts the previous command-line action Restore.
    if ($info.State -eq 'Original') {
        if (!$exists) { Write-Host 'Already uninstalled.'; return }
        if ($before -cne $saved) { throw 'Original and backup differ. Both files preserved.' }
    } elseif ($exists) {
        Write-Verified $Path $saved $before
    } else {
        # Get-ShaderState verified the reconstructed shader against the stock hash.
        Write-Verified $Path $info.Original $before
        Write-Host 'Original recovered and verified.' -ForegroundColor Green
        return
    }

    # Check both files again before deleting the one known backup.
    if ((Read-Shader $Path) -cne $saved -or (Read-Shader $backup) -cne $saved) {
        throw 'File changed during verification. Backup retained.'
    }
    try { [IO.File]::Delete($backup) }
    catch { throw "Original verified. Backup cleanup failed. Retry Uninstall. $backup" }
    Write-Host 'Uninstalled. Backup removed.' -ForegroundColor Green
}

function Resolve-Shader([string]$InputPath) {
    $base = [IO.Path]::GetFullPath($InputPath.Trim().Trim('"'))
    if ([IO.File]::Exists($base) -and [IO.Path]::GetFileName($base) -ieq $name) { return $base }
    foreach ($rel in @($name,"GL/$name","System/GL/$name")) {
        $candidate = Join-Path $base $rel
        if ([IO.File]::Exists($candidate)) { return $candidate }
    }
    throw "Could not find $name in $base"
}

function Find-RegisteredGame {
    $steam = (Get-ItemProperty -LiteralPath 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    if ($steam) {
        $libs = @($steam)
        foreach ($line in (Get-Content -LiteralPath "$steam/steamapps/libraryfolders.vdf" -Encoding UTF8 -ErrorAction SilentlyContinue)) {
            if ($line -match '"path"\s+"([^"]+)"') { $libs += $Matches[1].Replace('\\','\') }
        }
        foreach ($lib in ($libs | Select-Object -Unique)) {
            foreach ($line in (Get-Content -LiteralPath "$lib/steamapps/appmanifest_9860.acf" -Encoding UTF8 -ErrorAction SilentlyContinue)) {
                if ($line -match '"installdir"\s+"([^"]+)"') {
                    Get-Installation "$lib/steamapps/common/$($Matches[1])" 'Steam'
                }
            }
        }
    }
    foreach ($key in @('HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games\1207659070','HKLM:\SOFTWARE\GOG.com\Games\1207659070')) {
        $root = (Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue).path
        if ($root) { Get-Installation $root 'GOG' }
    }
}

function Get-Installation([string]$Root,[string]$Source) {
    try {
        $path = [IO.Path]::GetFullPath([IO.Path]::Combine($Root,'System','GL',$name))
        if ([IO.File]::Exists($path)) { [pscustomobject]@{Source=$Source; Path=$path} }
    } catch { return }
}

function Get-LocalRoots {
    foreach ($drive in [IO.DriveInfo]::GetDrives()) {
        if ($drive.DriveType -in @('Fixed','Removable') -and $drive.IsReady) { $drive.RootDirectory.FullName }
    }
}

function Find-CustomGame {
    # Walk directories only. Never descend into junctions or symbolic links.
    $pending = New-Object 'System.Collections.Generic.Stack[System.IO.DirectoryInfo]'
    foreach ($root in Get-LocalRoots) {
        Write-Host "Searching $root for Riddick..." -ForegroundColor Cyan
        $pending.Push([IO.DirectoryInfo]::new($root))
        while ($pending.Count) {
            $dir = $pending.Pop()
            try { $children = $dir.GetDirectories() } catch { continue }
            foreach ($child in $children) {
                if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($child.Name -in @('$Recycle.Bin','System Volume Information')) { continue }
                if ($child.Name -eq 'System') { Get-Installation $dir.FullName 'Custom' }
                $pending.Push($child)
            }
        }
    }
}

function Get-Installations([string]$Explicit,[switch]$Scan) {
    $found = @(Find-RegisteredGame)
    if ($Explicit -and [IO.File]::Exists($Explicit)) {
        $found += [pscustomobject]@{Source='Custom'; Path=$Explicit}
    }
    if ($Scan -or !$found.Count) { $found += @(Find-CustomGame) }
    $seen = @{}
    foreach ($game in $found) {
        if (!$seen.ContainsKey($game.Path)) {
            $seen[$game.Path] = $true
            $game
        }
    }
}

function Select-Installation($Games,[string]$Current) {
    Write-Host 'Select installation' -ForegroundColor Cyan
    for ($i=0; $i -lt $Games.Count; $i++) {
        $mark = if ($Games[$i].Path -eq $Current) { ' (current)' } else { '' }
        Write-Host "  $($i+1)   $($Games[$i].Source)$mark    $($Games[$i].Path)"
    }
    while ($true) {
        $answer = Read-Host 'Number or Q to cancel'
        if ($answer -eq 'Q' -or !$answer) { return $Current }
        $index = 0
        if ([int]::TryParse($answer,[ref]$index) -and $index -ge 1 -and $index -le $Games.Count) {
            return $Games[$index-1].Path
        }
    }
}

if ($Action -ne 'Menu') {
    if (!$ShaderPath) { throw 'Specify -ShaderPath with a game folder or shader file.' }
    Invoke-Shader (Resolve-Shader $ShaderPath) $Action
    return
}
$explicitPath = if ($ShaderPath) { Resolve-Shader $ShaderPath }
$games = @(Get-Installations $explicitPath)
$file = $explicitPath
if (!$file -and $games.Count -eq 1) { $file = $games[0].Path }
elseif (!$file -and $games.Count -gt 1) {
    $file = Select-Installation $games ''
    if (!$file) { return }
}
while ($true) {
    Clear-Host
    Write-Host 'RIDDICK    /    ASSAULT ON DARK ATHENA' -ForegroundColor Cyan
    Write-Host "GLSL compatibility fix    1.1.0`n"
    $ready = $false
    if ($file) {
        Write-Host "$file`n"
        try { Invoke-Shader $file Status; $ready = $true }
        catch { Write-Host $_.Exception.Message -ForegroundColor Yellow }
    } else { Write-Host 'No installation found. Rescan or drag the game folder onto RUN_PATCHER.cmd.' }
    if ($ready) {
        Write-Host "`n  1   Install"
        Write-Host '  2   Uninstall'
    }
    if ($file) {
        Write-Host '  B   Browse'
        if ($games.Count -gt 1) { Write-Host '  C   Change installation' }
    }
    Write-Host '  S   Scan drives'
    Write-Host '  Q   Quit'
    $choice = Read-Host "`nChoose"
    if ($choice -eq 'Q') { return }
    if ($choice -in @('B','C','S')) {
        try {
            if ($choice -eq 'B' -and $file) {
                $path = [IO.Path]::GetFullPath($file)
                if (![IO.File]::Exists($path)) { throw 'Shader missing. Press S to rescan.' }
                Start-Process -FilePath "$env:SystemRoot\explorer.exe" -ArgumentList ('/select,"{0}"' -f $path)
            } elseif ($choice -eq 'C' -and $games.Count -gt 1) {
                $file = Select-Installation $games $file
            } elseif ($choice -eq 'S') {
                $games = @(Get-Installations $file -Scan)
                if ($games.Count -gt 1) { $file = Select-Installation $games $file }
                elseif ($games.Count -eq 1) { $file = $games[0].Path }
                else { $file = $null }
            }
        } catch {
            Write-Host $_.Exception.Message -ForegroundColor Yellow
            [void](Read-Host 'Press Enter to continue')
        }
    } elseif ($ready -and $choice -in @('1','2')) {
        $mode = if ($choice -eq '1') { 'Install' } else { 'Uninstall' }
        if ((Read-Host "Close the game first. $mode on the path shown above? [y/N]") -eq 'y') {
            try { Invoke-Shader $file $mode }
            catch { Write-Host $_.Exception.Message -ForegroundColor Yellow }
            [void](Read-Host 'Press Enter to continue')
        }
    }
}
