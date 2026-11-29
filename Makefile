# Makefile for PapyrusTweaks (SKSE plugin)
# Requires: CMake 3.22+, Visual Studio 2019/2022 (Desktop C++), Vcpkg
# Usage: make [release|debug|clean|clean-all]

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
PROJECT_ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
BUILD_DIR    := $(PROJECT_ROOT)/build
BUILD_TYPE   := Release
VCPKG_ROOT   ?= $(VCPKG_ROOT)
CMAKE        ?= cmake

# ---------------------------------------------------------------------------
# Targets
# ---------------------------------------------------------------------------
.PHONY: all release debug clean clean-all help

all: release

release:
	@echo "=== PapyrusTweaks: Release build ==="
	@if [ ! -d "$(BUILD_DIR)" ]; then \
		mkdir -p "$(BUILD_DIR)"; \
	fi
	cd "$(BUILD_DIR)" && $(CMAKE) .. \
		-A x64 \
		-DCMAKE_BUILD_TYPE=Release \
		-DCLIB_PATH="$(PROJECT_ROOT)/CommonLibSSE-NG" \
		-DENABLE_SKYRIM_SE=OFF \
		-DENABLE_SKYRIM_AE=ON \
		-DENABLE_SKYRIM_VR=OFF \
		-DCMAKE_TOOLCHAIN_FILE="$(VCPKG_ROOT)/scripts/buildsystems/vcpkg.cmake" \
		-DVCPKG_TARGET_TRIPLET=x64-windows-static
	cd "$(BUILD_DIR)" && $(CMAKE) --build . --config Release

debug:
	@echo "=== PapyrusTweaks: Debug build ==="
	@if [ ! -d "$(BUILD_DIR)" ]; then \
		mkdir -p "$(BUILD_DIR)"; \
	fi
	cd "$(BUILD_DIR)" && $(CMAKE) .. \
		-A x64 \
		-DCMAKE_BUILD_TYPE=Debug \
		-DCLIB_PATH="$(PROJECT_ROOT)/CommonLibSSE-NG" \
		-DENABLE_SKYRIM_SE=OFF \
		-DENABLE_SKYRIM_AE=ON \
		-DENABLE_SKYRIM_VR=OFF \
		-DCMAKE_TOOLCHAIN_FILE="$(VCPKG_ROOT)/scripts/buildsystems/vcpkg.cmake" \
		-DVCPKG_TARGET_TRIPLET=x64-windows-static
	cd "$(BUILD_DIR)" && $(CMAKE) --build . --config Debug

clean:
	@echo "=== PapyrusTweaks: Clean build artifacts ==="
	cd "$(BUILD_DIR)" && $(CMAKE) --build . --config Release --target clean 2>/dev/null || true
	cd "$(BUILD_DIR)" && $(CMAKE) --build . --config Debug --target clean 2>/dev/null || true

clean-all:
	@echo "=== PapyrusTweaks: Remove entire build directory ==="
	rm -rf "$(BUILD_DIR)"

help:
	@echo "PapyrusTweaks Makefile"
	@echo ""
	@echo "Targets:"
	@echo "  release   - Build Release configuration (default)"
	@echo "  debug     - Build Debug configuration"
	@echo "  clean     - Clean build artifacts"
	@echo "  clean-all - Remove entire build directory"
	@echo "  help      - Show this help"
	@echo ""
	@echo "Environment variables:"
	@echo "  VCPKG_ROOT   - Path to vcpkg installation (required)"
	@echo "  CMAKE        - Path to cmake executable (default: cmake)"

# ---------------------------------------------------------------------------
# Dependency checks
# ---------------------------------------------------------------------------
ifeq ($(VCPKG_ROOT),)
$(error VCPKG_ROOT is not set. Please set it to your vcpkg installation path.)
endif