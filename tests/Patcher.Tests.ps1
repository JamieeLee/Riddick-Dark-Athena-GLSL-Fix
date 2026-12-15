$ErrorActionPreference='Stop'
$root = Split-Path $PSScriptRoot -Parent
$game = Join-Path ([IO.Path]::GetTempPath()) ("Test [Riddick] " + [guid]::NewGuid())
$dir = Join-Path $game 'System/GL'
[void][IO.Directory]::CreateDirectory($dir)
$f = Join-Path $dir HLInclude_GLSL.xrg
$b = "$f.bak"
$script = Join-Path $root 'installer/Riddick.ps1'
$drop = [IO.File]::ReadAllText((Join-Path $root 'HLInclude_GLSL.xrg')).Replace("`r`n","`n").Replace("`n","`r`n")
$orig = $drop -replace '(?m)^// Preserve fragment[^\n]*\n// GLSL[^\n]*\n',''
$old2d = 'float4 tex2DBias(sampler2D _tex, float2 _st, float _bias) { return texture2D(_tex, _st, _bias); }'
$oldCube = 'float4 texCubeBias(samplerCube _tex, float3 _str, float _bias) { return textureCube(_tex, _str, _bias); }'
$new2d = '#define tex2DBias(_tex, _st, _bias) texture2D((_tex), (_st), (_bias))'
$newCube = '#define texCubeBias(_tex, _str, _bias) textureCube((_tex), (_str), (_bias))'
$orig = $orig.Replace($new2d,$old2d).Replace($newCube,$oldCube)
function Check($ok,$description) {if(!$ok){throw $description}; "PASS $description"}
function Run($mode) { & $script -ShaderPath $game -Action $mode 6>$null }
function Reject($mode) {try {Run $mode} catch {return $true};return $false}
try {
foreach($eol in @("`r`n","`n")){
 $o = $orig.Replace("`r`n",$eol)
 $d = $drop.Replace("`r`n",$eol)
 [IO.File]::Delete($b)
 [IO.File]::WriteAllText($f,$o)
 Run Status
 Check (![IO.File]::Exists($b)) 'status read-only'
 Run Install
 $p=[IO.File]::ReadAllText($f)
 Check ($p.Contains('#define tex2DBias') -and $p.Contains('#define texCubeBias') -and [IO.File]::ReadAllText($b) -ceq $o) 'install and original backup'
 $stamp=[IO.File]::GetLastWriteTimeUtc($b)
 Run Install
 Check ([IO.File]::ReadAllText($f) -ceq $p -and [IO.File]::GetLastWriteTimeUtc($b) -eq $stamp -and [IO.Directory]::GetFiles($dir).Count -eq 2) 'repeat install keeps one backup'
 Run Uninstall
 Check ([IO.File]::ReadAllText($f) -ceq $o -and ![IO.File]::Exists($b)) 'restore and remove backup'
 Run Uninstall
 Check ([IO.File]::ReadAllText($f) -ceq $o -and ![IO.File]::Exists($b)) 'repeat uninstall'
 [IO.File]::WriteAllText($b,$o)
 Run Uninstall
 Check (![IO.File]::Exists($b) -and [IO.File]::ReadAllText($f) -ceq $o) 'clean leftover backup from 1.1.0'
 [IO.File]::WriteAllText($b,$orig)
 [IO.File]::WriteAllText($f,$orig.Replace("`r`n","`n"))
 Check ((Reject Uninstall) -and [IO.File]::ReadAllText($b) -ceq $orig) 'retain differing backup'
 [IO.File]::Delete($b)
 [IO.File]::WriteAllText($f,$o)
 1..5 | ForEach-Object {Run Install;Run Uninstall}
 Check ([IO.Directory]::GetFiles($dir).Count -eq 1 -and [IO.File]::ReadAllText($f) -ceq $o) 'five clean cycles'
 Run Install
 Run Restore
 Check (![IO.File]::Exists($b) -and [IO.File]::ReadAllText($f) -ceq $o) 'legacy restore action'
 Run Install
 [IO.File]::Delete($b)
 Run Uninstall
 Check ([IO.File]::ReadAllText($f) -ceq $o -and ![IO.File]::Exists($b)) 'recover without backup'
 [IO.File]::WriteAllText($f,$d)
 Run Uninstall
 Check ([IO.File]::ReadAllText($f) -ceq $o) 'drop-in without backup'
 [IO.File]::WriteAllText($f,$d)
 Run Install
 Check ([IO.File]::ReadAllText($b) -ceq $o -and [IO.File]::ReadAllText($f) -ceq $d) 'recover missing backup'
 [IO.File]::WriteAllText($b,'corrupt')
 Check ((Reject Uninstall) -and [IO.File]::ReadAllText($b) -ceq 'corrupt' -and [IO.File]::ReadAllText($f) -ceq $d) 'reject damaged backup'
 [IO.File]::WriteAllText($b,$p)
 Check (Reject Install) 'reject patched backup'
 [IO.File]::Delete($b)
 [IO.File]::WriteAllText($f,"$p extra")
 Check ((Reject Uninstall) -and (Reject Install)) 'reject other edits'
 [IO.File]::WriteAllText($f,$p.Replace('#define texCubeBias','// missing'))
 Check ((Reject Uninstall) -and ![IO.File]::Exists($b)) 'reject partial shader'
}

} finally { Remove-Item -LiteralPath $game -Recurse -Force }
