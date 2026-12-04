# Builds the Qt version of xGetSongs (preset qt-release, target xGetSongs) and puts the one static exe at dist\xGetSongs.exe.
# Run it with package-exe.bat. Needs Visual Studio 2022 (C++), CMake and the vcpkg tree (VCPKG_ROOT, default C:\dev\vcpkg).
#
# What it does to an exe that is already in dist:
#   - an exe that is not the Qt build (its version information says so: FileDescription "xGetSongs (Qt)") is copied to
#     dist\xGetSongs-tauri.exe first, unless that file exists already (it is never overwritten);
#   - an exe that cannot be replaced (xGetSongs is running) stops the script with a message before anything is changed: no
#     process is ended, and the old exe stays as it was. The new exe is first copied next to it under another name and only then
#     moved over it, so a failure never leaves a half-written xGetSongs.exe.
# The script that packaged the old Tauri build is at the git tag last-kotlin-tauri.
#
# -Destination  the folder that gets xGetSongs.exe (default: dist in this folder)
# -Source       the exe to put there (default: build\qt\xGetSongs.exe, the build's output)
# -SkipBuild    do not run CMake (used by qt\tools\test-package.ps1, which tries the copy logic on dummy files)
# This file is saved with a byte order mark and uses nothing newer than Windows PowerShell 5.1, because package-exe.bat starts
# `powershell`.
param(
    [string]$Destination,
    [string]$Source,
    [switch]$SkipBuild
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
if (-not $Destination) { $Destination = Join-Path $root 'dist' }
if (-not $Source) { $Source = Join-Path $root 'build\qt\xGetSongs.exe' }
$qtDescription = 'xGetSongs (Qt)'

function Get-Description([string]$Path) {
    return (Get-Item -LiteralPath $Path).VersionInfo.FileDescription
}

function Invoke-Build {
    $vcpkg = $env:VCPKG_ROOT
    if (-not $vcpkg) { $vcpkg = 'C:\dev\vcpkg' }
    $vcvars = $null
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (Test-Path -LiteralPath $vswhere) {
        $found = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        if ($found) { $vcvars = Join-Path ($found | Select-Object -First 1) 'VC\Auxiliary\Build\vcvars64.bat' }
    }
    if (-not $vcvars -or -not (Test-Path -LiteralPath $vcvars)) {
        $vcvars = 'C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat'
    }
    if (-not (Test-Path -LiteralPath $vcvars)) { throw "vcvars64.bat not found (Visual Studio 2022 with the C++ tools is needed): $vcvars" }
    # One cmd that sets up the compiler and runs both steps, so that the environment of vcvars64 is there for CMake and Ninja.
    $script = Join-Path ([System.IO.Path]::GetTempPath()) ("xgs-package-" + [guid]::NewGuid().ToString('N') + '.cmd')
    $lines = @(
        '@echo off',
        ('set "VCPKG_ROOT=' + $vcpkg + '"'),
        ('call "' + $vcvars + '" >nul'),
        'if errorlevel 1 exit /b 1',
        ('cd /d "' + $root + '"'),
        'echo == cmake --preset qt-release',
        'cmake --preset qt-release -S qt',
        'if errorlevel 1 exit /b 1',
        'echo == cmake --build build/qt --target xGetSongs',
        'cmake --build build/qt --target xGetSongs',
        'if errorlevel 1 exit /b 1'
    )
    Set-Content -LiteralPath $script -Value $lines -Encoding Ascii
    try {
        & cmd.exe /c $script
        if ($LASTEXITCODE -ne 0) { throw "The build failed (exit code $LASTEXITCODE)." }
    } finally {
        Remove-Item -LiteralPath $script -Force -ErrorAction SilentlyContinue
    }
}

try {
    if (-not $SkipBuild) { Invoke-Build }
    if (-not (Test-Path -LiteralPath $Source)) { throw "The built exe is missing: $Source" }
    if ((Get-Description $Source) -ne $qtDescription) { throw "$Source is not the Qt build (its description is not '$qtDescription')." }

    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    $target = Join-Path $Destination 'xGetSongs.exe'
    $tauri = Join-Path $Destination 'xGetSongs-tauri.exe'
    $staging = Join-Path $Destination 'xGetSongs.exe.new'

    if (Test-Path -LiteralPath $target) {
        # Can it be replaced? A running exe cannot be opened for writing. Found out before anything is copied or changed.
        try {
            $probe = [System.IO.File]::Open($target, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
            $probe.Close()
        } catch {
            throw ("'" + $target + "'을(를) 바꿀 수 없습니다. xGetSongs가 실행 중인 것 같습니다." + [Environment]::NewLine +
                   "xGetSongs를 닫은 뒤(창을 닫거나 작업 관리자에서 끝내기) package-exe.bat을 다시 실행하세요. 아무것도 바꾸지 않았습니다.")
        }
        if ((Get-Description $target) -ne $qtDescription) {
            if (Test-Path -LiteralPath $tauri) {
                Write-Host "xGetSongs-tauri.exe가 이미 있어 그대로 둡니다."
            } else {
                Copy-Item -LiteralPath $target -Destination $tauri
                Write-Host "예전 exe를 $tauri 로 남겼습니다."
            }
        }
    }

    Copy-Item -LiteralPath $Source -Destination $staging -Force
    try {
        Move-Item -LiteralPath $staging -Destination $target -Force
    } catch {
        Remove-Item -LiteralPath $staging -Force -ErrorAction SilentlyContinue
        throw ("'" + $target + "'을(를) 바꾸지 못했습니다(xGetSongs가 실행 중인가요?): " + $_.Exception.Message + [Environment]::NewLine +
               "xGetSongs를 닫은 뒤 package-exe.bat을 다시 실행하세요. 예전 exe는 그대로입니다.")
    }
    "{0}: {1:N1} MB" -f $target, ((Get-Item -LiteralPath $target).Length / 1MB)
} catch {
    [Console]::Error.WriteLine("FAILED: " + $_.Exception.Message)
    exit 1
}
