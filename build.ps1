# PapyrusTweaks build script (PowerShell)
# Builds the PapyrusTweaks SKSE plugin for Skyrim AE 1.7.x using CMake + vcpkg + CommonLibSSE-NG.
#
# Usage:
#   ./build.ps1                    # Release build (default)
#   ./build.ps1 -Configuration Debug
#   ./build.ps1 -Clean
#   ./build.ps1 -CleanAll
#
# Requirements:
#   * CMake 3.22+ (in PATH)
#   * Visual Studio 2019/2022 with "Desktop development with C++"
#   * vcpkg at ../vcpkg (or VCPKG_ROOT), with fmt, spdlog, directxtk,
#     simpleini and xbyak installed for x64-windows-static
#   * CommonLibSSE-NG source at ../CommonLibSSE-NG; built and installed into
#     ../CommonLibSSE-NG/install (built automatically if that tree is missing,
#     using the vcpkg toolchain)

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateSet('Release', 'Debug', 'RelWithDebInfo', 'MinSizeRel')]
    [string]$Configuration = 'Release',

    [Parameter(Mandatory = $false)]
    [switch]$Clean,

    [Parameter(Mandatory = $false)]
    [switch]$CleanAll,

    [Parameter(Mandatory = $false)]
    [string]$VcpkgRoot = $env:VCPKG_ROOT,

    [Parameter(Mandatory = $false)]
    [string]$CMakeExe = 'cmake'
)

# ---------------------------------------------------------------------------
# Helper functions
# ---------------------------------------------------------------------------
function Write-Header {
    param([string]$Message)
    Write-Host ""
    Write-Host ("=" * 60)
    Write-Host $Message
    Write-Host ("=" * 60)
}

function Write-ErrorAndExit {
    param([string]$Message)
    Write-Error $Message
    exit 1
}

# ---------------------------------------------------------------------------
# Validate environment and locate dependencies
# ---------------------------------------------------------------------------
if (-not (Get-Command $CMakeExe -ErrorAction SilentlyContinue)) {
    Write-ErrorAndExit "CMake executable not found: $CMakeExe. Install CMake and add it to PATH."
}

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition -Absolute
$DevRoot    = Split-Path -Parent $ScriptRoot
$BuildDir   = Join-Path $ScriptRoot 'build'

if (-not $VcpkgRoot) {
    $VcpkgRoot = Join-Path $DevRoot 'vcpkg'
}

if (-not (Test-Path -Path $VcpkgRoot)) {
    Write-ErrorAndExit "vcpkg root does not exist: $VcpkgRoot"
}

$VcpkgToolchain = Join-Path $VcpkgRoot 'scripts/buildsystems/vcpkg.cmake'
$VcpkgInstalled = Join-Path $VcpkgRoot 'installed/x64-windows-static'

$ClibRoot      = Join-Path $DevRoot 'CommonLibSSE-NG'
$ClibBuildDir  = Join-Path $ClibRoot 'build-ae-static'
$ClibInstall   = Join-Path $ClibRoot 'install'
$ClibConfig    = Join-Path $ClibInstall 'lib/cmake/CommonLibSSE/CommonLibSSEConfig.cmake'

$Ports = @('fmt', 'spdlog', 'directxtk', 'simpleini', 'xbyak')

Write-Header "PapyrusTweaks Build Script"
Write-Host "Script root:   $ScriptRoot"
Write-Host "vcpkg root:    $VcpkgRoot"
Write-Host "CLIB-NG root:  $ClibRoot"
Write-Header "Configuration: $Configuration"

# ---------------------------------------------------------------------------
# Check vcpkg ports
# ---------------------------------------------------------------------------
$missingPorts = @()
foreach ($port in $Ports) {
    $shareDir = Join-Path $VcpkgInstalled (Join-Path 'share' $port)
    if (-not (Test-Path -Path $shareDir)) {
        $missingPorts += $port
    }
}

if ($missingPorts.Count -gt 0) {
    $installCommand = 'vcpkg install --triplet x64-windows-static ' + ($Ports -join ' ')
    Write-ErrorAndExit "Missing vcpkg static ports: $($missingPorts -join ', ')`nInstall them with:`n  $installCommand"
}

# ---------------------------------------------------------------------------
# Build and install CommonLibSSE-NG if its install tree is missing
# ---------------------------------------------------------------------------
if (-not (Test-Path -Path $ClibConfig)) {
    if (-not (Test-Path -Path $ClibRoot)) {
        Write-ErrorAndExit "CommonLibSSE-NG source not found at $ClibRoot"
    }

    if (-not (Test-Path -Path $VcpkgToolchain)) {
        Write-ErrorAndExit "Building CommonLibSSE-NG requires the vcpkg toolchain: $VcpkgToolchain"
    }

    Write-Header "Building CommonLibSSE-NG (AE, static) into $ClibInstall"
    & $CMakeExe -S $ClibRoot -B $ClibBuildDir -A x64 `
        "-DCMAKE_TOOLCHAIN_FILE=$VcpkgToolchain" `
        -DVCPKG_TARGET_TRIPLET=x64-windows-static `
        -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded `
        "-DCMAKE_INSTALL_PREFIX=$ClibInstall" `
        -DENABLE_SKYRIM_SE=OFF `
        -DENABLE_SKYRIM_AE=ON `
        -DENABLE_SKYRIM_VR=OFF `
        -DBUILD_TESTS=OFF `
        -DSKSE_SUPPORT_XBYAK=ON `
        -DCOMMONLIB_ENABLE_IPO=OFF

    if ($LASTEXITCODE -ne 0) {
        Write-ErrorAndExit "CommonLibSSE-NG configure failed."
    }

    & $CMakeExe --build $ClibBuildDir --config Release --target install
    if ($LASTEXITCODE -ne 0) {
        Write-ErrorAndExit "CommonLibSSE-NG build/install failed."
    }

    if (-not (Test-Path -Path $ClibConfig)) {
        Write-ErrorAndExit "CommonLibSSE-NG install did not produce $ClibConfig"
    }
} else {
    Write-Host "CommonLibSSE-NG install found: $ClibInstall" -ForegroundColor Green
}

# ---------------------------------------------------------------------------
# Clean options
# ---------------------------------------------------------------------------
if ($CleanAll) {
    Write-Host "Removing entire build directory..." -ForegroundColor Cyan
    if (Test-Path -Path $BuildDir) {
        Remove-Item -Recurse -Force $BuildDir
    }
}

if ($Clean) {
    Write-Host "Cleaning build artifacts..." -ForegroundColor Cyan
    if (Test-Path -Path $BuildDir) {
        & $CMakeExe --build $BuildDir --config $Configuration --target clean 2>$null
    }
}

# ---------------------------------------------------------------------------
# Configure
# ---------------------------------------------------------------------------
Write-Header "Configuring CMake"
& $CMakeExe -S $ScriptRoot -B $BuildDir "-DCMAKE_BUILD_TYPE=$Configuration"

if ($LASTEXITCODE -ne 0) {
    Write-ErrorAndExit "CMake configure failed."
}

# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------
Write-Header "Building ($Configuration)"
& $CMakeExe --build $BuildDir --config $Configuration

if ($LASTEXITCODE -ne 0) {
    Write-ErrorAndExit "Build failed."
}

# ---------------------------------------------------------------------------
# Done
# ---------------------------------------------------------------------------
Write-Header "Build Complete"
$dllPath = Join-Path $BuildDir "$Configuration\PapyrusTweaks.dll"
if (Test-Path -Path $dllPath) {
    Write-Host "DLL: $dllPath" -ForegroundColor Green
    Write-Host ""
    Write-Host "Copy PapyrusTweaks.dll to: <Skyrim>\Data\SKSE\Plugins\" -ForegroundColor Yellow
    Write-Host "Also ensure Address Library for SKSE is installed." -ForegroundColor Yellow
} else {
    Write-ErrorAndExit "Expected DLL not found at $dllPath"
}
