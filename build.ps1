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
#   * Vcpkg (VCPKG_ROOT environment variable)
#   * CommonLibSSE-NG (will be cloned automatically if missing)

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
# Validate environment
# ---------------------------------------------------------------------------
if (-not $VcpkgRoot) {
    Write-ErrorAndExit "VCPKG_ROOT environment variable is not set. Set it to your vcpkg installation path."
}

if (-not (Test-Path -Path $VcpkgRoot)) {
    Write-ErrorAndExit "VCPKG_ROOT path does not exist: $VcpkgRoot"
}

if (-not (Get-Command $CMakeExe -ErrorAction SilentlyContinue)) {
    Write-ErrorAndExit "CMake executable not found: $CMakeExe. Install CMake and add it to PATH."
}

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition -Absolute
$BuildDir   = Join-Path $ScriptRoot 'build'
$ClibNgPath = Join-Path $ScriptRoot 'CommonLibSSE-NG'

Write-Header "PapyrusTweaks Build Script"
Write-Host "Script root:   $ScriptRoot"
Write-Header "Configuration: $Configuration"

# ---------------------------------------------------------------------------
# Clone CommonLibSSE-NG if missing
# ---------------------------------------------------------------------------
if (-not (Test-Path -Path $ClibNgPath)) {
    Write-Host "CommonLibSSE-NG not found. Cloning from GitHub..." -ForegroundColor Cyan
    git clone -b ng https://github.com/alandtse/CommonLibSSE-NG.git $ClibNgPath | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-ErrorAndExit "Failed to clone CommonLibSSE-NG"
    }
    Write-Host "CommonLibSSE-NG cloned successfully." -ForegroundColor Green
} else {
    Write-Host "CommonLibSSE-NG already present: $ClibNgPath" -ForegroundColor Green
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
if (-not (Test-Path -Path $BuildDir)) {
    New-Item -ItemType Directory -Path $BuildDir | Out-Null
}

Write-Header "Configuring CMake"
& $CMakeExe -S $ScriptRoot -B $BuildDir `
    -A x64 `
    -DCMAKE_BUILD_TYPE=$Configuration `
    -DCLIB_PATH=$ClibNgPath `
    -DENABLE_SKYRIM_SE=OFF `
    -DENABLE_SKYRIM_AE=ON `
    -DENABLE_SKYRIM_VR=OFF `
    -DCMAKE_TOOLCHAIN_FILE="$VcpkgRoot/scripts/buildsystems/vcpkg.cmake" `
    -DVCPKG_TARGET_TRIPLET=x64-windows-static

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