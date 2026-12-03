# Tries the copy logic of package-exe.ps1 (-SkipBuild) on a temporary folder, never on dist\:
#
#   pwsh qt/tools/test-package.ps1
#
# Needs build\qt\xGetSongs.exe (a build of the qt-release preset: its version information says "xGetSongs (Qt)") and takes a copy of
# notepad.exe as the stand-in for the old Tauri exe (any exe whose description is not the Qt one). Nothing is started. Cases:
#   A  empty folder: the Qt exe arrives, nothing else
#   B  a non-Qt exe is there: it is kept as xGetSongs-tauri.exe, and the Qt exe replaces it
#   C  a Qt exe is there and xGetSongs-tauri.exe too: only xGetSongs.exe changes
#   D  a non-Qt exe is there and xGetSongs-tauri.exe too: that one is not overwritten
#   E  the exe is held open (as a running one is): exit code 1, a message, no xGetSongs-tauri.exe, the old exe unchanged
#   F  an exe that is not the Qt build as the source: exit code 1 and nothing in the folder
#   G  the same under Windows PowerShell 5.1 (what package-exe.bat starts)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$script = Join-Path $root 'package-exe.ps1'
$qtExe = Join-Path $root 'build\qt\xGetSongs.exe'
if (-not (Test-Path -LiteralPath $qtExe)) { throw "build the qt-release preset first: $qtExe is missing" }
$other = Join-Path $env:SystemRoot 'System32\notepad.exe'
$base = Join-Path ([System.IO.Path]::GetTempPath()) ('xgs-test-package-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $base | Out-Null
$failed = 0
function Check([bool]$Condition, [string]$What) {
    if ($Condition) { Write-Output "ok   $What" } else { Write-Output "FAIL $What"; $script:failed++ }
}
function Hash([string]$Path) { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash }
function Run([string]$Shell, [string]$Dest, [string]$Src) {
    $out = & $Shell -NoProfile -ExecutionPolicy Bypass -File $script -Destination $Dest -Source $Src -SkipBuild 2>&1 | Out-String
    return @{ Code = $LASTEXITCODE; Text = $out }
}
function Fresh([string]$Name) { $d = Join-Path $base $Name; New-Item -ItemType Directory -Path $d | Out-Null; return $d }
try {
    $qtHash = Hash $qtExe
    $otherHash = Hash $other

    $d = Fresh 'a'
    $r = Run 'pwsh' $d $qtExe
    Check ($r.Code -eq 0 -and (Hash "$d\xGetSongs.exe") -eq $qtHash -and -not (Test-Path "$d\xGetSongs-tauri.exe") -and -not (Test-Path "$d\xGetSongs.exe.new")) 'A: empty folder'

    $d = Fresh 'b'
    Copy-Item $other "$d\xGetSongs.exe"
    $r = Run 'pwsh' $d $qtExe
    Check ($r.Code -eq 0 -and (Hash "$d\xGetSongs.exe") -eq $qtHash -and (Hash "$d\xGetSongs-tauri.exe") -eq $otherHash) 'B: the old exe is kept as xGetSongs-tauri.exe'

    $d = Fresh 'c'
    Copy-Item $qtExe "$d\xGetSongs.exe"; Set-Content "$d\xGetSongs-tauri.exe" 'kept'
    $r = Run 'pwsh' $d $qtExe
    Check ($r.Code -eq 0 -and (Get-Content "$d\xGetSongs-tauri.exe") -eq 'kept') 'C: a Qt exe is replaced, the kept one stays'

    $d = Fresh 'd'
    Copy-Item $other "$d\xGetSongs.exe"; Set-Content "$d\xGetSongs-tauri.exe" 'kept'
    $r = Run 'pwsh' $d $qtExe
    Check ($r.Code -eq 0 -and (Get-Content "$d\xGetSongs-tauri.exe") -eq 'kept' -and (Hash "$d\xGetSongs.exe") -eq $qtHash) 'D: xGetSongs-tauri.exe is not overwritten'

    $d = Fresh 'e'
    Copy-Item $other "$d\xGetSongs.exe"
    $held = [System.IO.File]::Open("$d\xGetSongs.exe", [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
    try { $r = Run 'pwsh' $d $qtExe } finally { $held.Close() }
    Check ($r.Code -eq 1 -and $r.Text -match 'xGetSongs' -and $r.Text -match '실행 중') 'E: a held exe stops with a message and code 1'
    Check (-not (Test-Path "$d\xGetSongs-tauri.exe") -and -not (Test-Path "$d\xGetSongs.exe.new") -and (Hash "$d\xGetSongs.exe") -eq $otherHash) 'E: nothing was changed'
    Write-Output ("     message: " + ($r.Text -replace '\s+', ' ').Trim())

    $d = Fresh 'f'
    $r = Run 'pwsh' $d $other
    Check ($r.Code -eq 1 -and @(Get-ChildItem $d).Count -eq 0) 'F: a source that is not the Qt build is refused'

    $d = Fresh 'g'
    Copy-Item $other "$d\xGetSongs.exe"
    $r = Run 'powershell' $d $qtExe
    Check ($r.Code -eq 0 -and (Hash "$d\xGetSongs.exe") -eq $qtHash -and (Hash "$d\xGetSongs-tauri.exe") -eq $otherHash) 'G: Windows PowerShell 5.1 does the same as B'
} finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
if ($failed -gt 0) { Write-Output "FAILED: $failed"; exit 1 }
Write-Output 'PASSED'
