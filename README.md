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

Prerequisites:

* **CommonLibSSE-NG** at `../CommonLibSSE-NG`, configured AE-only with static CRT and installed into `../CommonLibSSE-NG/install` (contains `lib/cmake/CommonLibSSE/CommonLibSSEConfig.cmake`)
* vcpkg static ports: `vcpkg install --triplet x64-windows-static fmt spdlog directxtk simpleini xbyak` (vcpkg at `../vcpkg`)

Then, from the project folder:

```cmd
cmake -B build
cmake --build build --config Release
```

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

## Credits

* Based on [Nightfallstorm/PapyrusTweaks](https://github.com/Nightfallstorm/PapyrusTweaks).
* The Skyrim AE 1.7.x (1.7.99/1.7.104) port is partially based on the unmerged ["Skyrim 1.7.104 port"](https://github.com/Nightfallstorm/PapyrusTweaks/pull/5) by [@mirkosal](https://github.com/mirkosal) and [@wiyiiyyuy](https://github.com/wiyiiyyuy) (PR #5); 1.7.104 offsets were additionally re-verified and corrected against the 1.7.104 runtime.

## License

[GPL-3.0](LICENSE)