# Makefile for PapyrusTweaks (SKSE plugin)
# Requires: CMake 3.22+, Visual Studio 2019/2022 (Desktop C++), vcpkg
# Usage: make [release|debug|clean|clean-all]

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
PROJECT_ROOT    := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
DEV_ROOT        := $(abspath $(PROJECT_ROOT)/..)
BUILD_DIR       := $(PROJECT_ROOT)/build
BUILD_TYPE      := Release
CLIB_ROOT       := $(DEV_ROOT)/CommonLibSSE-NG
CLIB_BUILD_DIR  := $(CLIB_ROOT)/build-ae-static
CLIB_INSTALL    := $(CLIB_ROOT)/install
CLIB_CONFIG     := $(CLIB_INSTALL)/lib/cmake/CommonLibSSE/CommonLibSSEConfig.cmake
VCPKG_ROOT      ?= $(DEV_ROOT)/vcpkg
ifeq ($(strip $(VCPKG_ROOT)),)
VCPKG_ROOT      := $(DEV_ROOT)/vcpkg
endif
VCPKG_INSTALLED := $(VCPKG_ROOT)/installed/x64-windows-static
VCPKG_TOOLCHAIN := $(VCPKG_ROOT)/scripts/buildsystems/vcpkg.cmake
VCPKG_PORTS     := fmt spdlog directxtk simpleini xbyak
CMAKE           ?= cmake

# PapyrusTweaks itself finds dependencies through CMAKE_PREFIX_PATH.
# CommonLibSSE-NG is built separately and does need the vcpkg toolchain.

# ---------------------------------------------------------------------------
# Targets
# ---------------------------------------------------------------------------
.PHONY: all release debug ensure-deps check-vcpkg-ports ensure-clib-install clean clean-all help

all: release

release: ensure-deps
	@echo "=== PapyrusTweaks: Release build ==="
	$(CMAKE) -S "$(PROJECT_ROOT)" -B "$(BUILD_DIR)" -DCMAKE_BUILD_TYPE=Release
	$(CMAKE) --build "$(BUILD_DIR)" --config Release

debug: ensure-deps
	@echo "=== PapyrusTweaks: Debug build ==="
	$(CMAKE) -S "$(PROJECT_ROOT)" -B "$(BUILD_DIR)" -DCMAKE_BUILD_TYPE=Debug
	$(CMAKE) --build "$(BUILD_DIR)" --config Debug

ensure-deps: check-vcpkg-ports ensure-clib-install

check-vcpkg-ports:
	@missing=""; \
	for port in $(VCPKG_PORTS); do \
		if [ ! -d "$(VCPKG_INSTALLED)/share/$$port" ]; then \
			missing="$$missing $$port"; \
		fi; \
	done; \
	if [ -n "$$missing" ]; then \
		echo "Missing vcpkg static ports:$$missing" >&2; \
		echo "Install them with:" >&2; \
		echo "  vcpkg install --triplet x64-windows-static $(VCPKG_PORTS)" >&2; \
		exit 1; \
	fi

ensure-clib-install:
ifeq ($(wildcard $(CLIB_CONFIG)),)
	@if [ ! -d "$(CLIB_ROOT)" ]; then \
		echo "CommonLibSSE-NG source not found: $(CLIB_ROOT)" >&2; \
		exit 1; \
	fi
	@if [ ! -f "$(VCPKG_TOOLCHAIN)" ]; then \
		echo "Building CommonLibSSE-NG requires the vcpkg toolchain: $(VCPKG_TOOLCHAIN)" >&2; \
		exit 1; \
	fi
	@echo "Building and installing CommonLibSSE-NG (AE, static) into $(CLIB_INSTALL)"
	$(CMAKE) -S "$(CLIB_ROOT)" -B "$(CLIB_BUILD_DIR)" -A x64 \
		-DCMAKE_TOOLCHAIN_FILE="$(VCPKG_TOOLCHAIN)" \
		-DVCPKG_TARGET_TRIPLET=x64-windows-static \
		-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded \
		-DCMAKE_INSTALL_PREFIX="$(CLIB_INSTALL)" \
		-DENABLE_SKYRIM_SE=OFF \
		-DENABLE_SKYRIM_AE=ON \
		-DENABLE_SKYRIM_VR=OFF \
		-DBUILD_TESTS=OFF \
		-DSKSE_SUPPORT_XBYAK=ON \
		-DCOMMONLIB_ENABLE_IPO=OFF
	$(CMAKE) --build "$(CLIB_BUILD_DIR)" --config Release --target install
	@if [ ! -f "$(CLIB_CONFIG)" ]; then \
		echo "CommonLibSSE-NG install did not produce $(CLIB_CONFIG)" >&2; \
		exit 1; \
	fi
else
	@echo "CommonLibSSE-NG install found: $(CLIB_INSTALL)"
endif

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
	@echo "  VCPKG_ROOT - vcpkg root (default: ../vcpkg); its toolchain is used when"
	@echo "               CommonLibSSE-NG must be built and installed"
	@echo "  CMAKE      - Path to cmake executable (default: cmake)"

# ---------------------------------------------------------------------------
# Dependency checks
# ---------------------------------------------------------------------------
