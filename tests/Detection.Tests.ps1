$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$fixture = Join-Path $repo 'HLInclude_GLSL.xrg'
. (Join-Path $repo 'installer/Riddick.ps1') -ShaderPath $fixture -Action Status
$sandbox = Join-Path ([IO.Path]::GetTempPath()) ("Riddick test [x] " + [guid]::NewGuid())
$steamRoot = Join-Path $sandbox 'Steam'
$alternate = Join-Path $sandbox 'Other Library'
$gogRoot = Join-Path $sandbox 'GOG Games/Riddick'
function Get-ItemProperty($LiteralPath, $ErrorAction) {
    if ($LiteralPath -like '*Valve*') { return @{SteamPath=$steamRoot} }
    return @{path=$gogRoot}
}
function Get-LocalRoots { $counter.scans++; $sandbox }
function Make-Game($location) {
    $gl = Join-Path $location 'System/GL'
    [void][IO.Directory]::CreateDirectory($gl)
    [IO.File]::Copy($fixture,(Join-Path $gl $name))
}
function Check($ok,$label) { if (!$ok) { throw $label }; "PASS $label" }
$counter = @{scans=0}
try {
    [void][IO.Directory]::CreateDirectory($sandbox)
    [IO.File]::Copy($fixture,(Join-Path $sandbox $name))
    $items = @(Get-Installations)
    Check ($items.Count -eq 0 -and $counter.scans -eq 1) 'ignore loose shader'
    Make-Game (Join-Path $sandbox 'Custom Folder/Game')
    $items = @(Get-Installations)
    Check ($items.Count -eq 1 -and $items[0].Source -eq 'Custom') 'automatic custom scan'
    Make-Game $gogRoot
    $items = @(Get-Installations)
    Check ($items.Count -eq 1 -and $items[0].Source -eq 'GOG' -and $counter.scans -eq 2) 'deduplicate GOG and skip scan'
    [void][IO.Directory]::CreateDirectory("$steamRoot/steamapps")
    [void][IO.Directory]::CreateDirectory("$alternate/steamapps")
    [IO.File]::WriteAllText("$steamRoot/steamapps/libraryfolders.vdf",('"path" "'+$alternate.Replace('\','\\')+'"'))
    [IO.File]::WriteAllText("$alternate/steamapps/appmanifest_9860.acf",'"installdir" "Riddick"')
    Make-Game "$alternate/steamapps/common/Riddick"
    $items = @(Get-Installations)
    Check ($items.Count -eq 2 -and $items[0].Source -eq 'Steam' -and $counter.scans -eq 2) 'Steam second library and GOG before scanning'
    $items = @(Get-Installations $items[0].Path -Scan)
    Check ($items.Count -eq 3 -and $counter.scans -eq 3) 'manual scan finds additional copy without duplicates'
    $answers = [Collections.Queue]::new()
    function Read-Host($Prompt) { $answers.Dequeue() }
    $answers.Enqueue('9'); $answers.Enqueue('2')
    $selected = Select-Installation $items $items[0].Path
    Check ($selected -eq $items[1].Path) 'select second copy after invalid input'
    $answers.Enqueue('Q')
    Check ((Select-Installation $items $selected) -eq $selected) 'cancel preserves selection'
} finally { Remove-Item -LiteralPath $sandbox -Recurse -Force }
