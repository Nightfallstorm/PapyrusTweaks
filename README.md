# PapyrusTweaks

Collection of tweaks and fixes for Skyrim's Papyrus engine.

## Requirements

* **CMake** 3.22+ (add to `PATH`)
* **PowerShell** (for `build.ps1`) or **make** (for `Makefile`)
* **Vcpkg**
  * Add the environment variable `VCPKG_ROOT` with the value as the path to the folder containing vcpkg
* **Visual Studio 2019/2022**
  * Desktop development with C++

## User Requirements (in-game)

* **Address Library for SKSE** (SSE)
  * Needed for SSE
* **VR Address Library for SKSEVR**
  * Needed for VR

## Building

### Option 1: PowerShell (recommended on Windows)

Open PowerShell in the project folder and run:

```powershell
.\build.ps1
```

Options:

```powershell
.\build.ps1 -Configuration Release   # default
.\build.ps1 -Configuration Debug
.\build.ps1 -Clean
.\build.ps1 -CleanAll
```

### Option 2: Make

Open a terminal in the project folder and run:

```bash
make            # Release build (default)
make debug      # Debug build
make clean      # Clean build artifacts
make clean-all  # Remove entire build directory
make help       # Show help
```

### Manual CMake

If you prefer to configure manually:

```cmd
cmake -S . -B build -A x64 -DCMAKE_BUILD_TYPE=Release `
  -DCLIB_PATH=%CD%\CommonLibSSE-NG `
  -DENABLE_SKYRIM_SE=OFF `
  -DENABLE_SKYRIM_AE=ON `
  -DENABLE_SKYRIM_VR=OFF `
  -DCMAKE_TOOLCHAIN_FILE=%VCPKG_ROOT%\scripts\buildsystems\vcpkg.cmake `
  -DVCPKG_TARGET_TRIPLET=x64-windows-static

cmake --build build --config Release
```

The first build will clone **CommonLibSSE-NG** automatically into the project root.

## Result

The build produces a single `PapyrusTweaks.dll` (statically linked — no need to ship `fmt.dll`, `spdlog.dll`, etc.):

```
build\Release\PapyrusTweaks.dll
```

Copy it to:

```
<Skyrim Special Edition>\Data\SKSE\Plugins\
```

Make sure **Address Library for SKSE** is installed in the game.

## License

[GPL-3.0](LICENSE)