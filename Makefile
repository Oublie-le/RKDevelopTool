APP_NAME := RKDevelopTool
BUILD_DIR := build
APP_DIR := $(BUILD_DIR)/$(APP_NAME).app
CONTENTS := $(APP_DIR)/Contents
MACOS_DIR := $(CONTENTS)/MacOS
RESOURCES_DIR := $(CONTENTS)/Resources
MODULE_CACHE := $(abspath $(BUILD_DIR))/module-cache
SOURCE_BINARY := $(BUILD_DIR)/$(APP_NAME)
CLANG := xcrun clang
COMMON_FLAGS := -fobjc-arc -fmodules -Wall -Wextra -Wno-deprecated-declarations -Isrc
APP_ARCH_FLAGS := -arch arm64 -arch x86_64
UPGRADE_TOOL_PATH ?=

.PHONY: all source-build app check-upgrade-tool test test-vendor runner-test clean run

all: source-build

source-build: $(SOURCE_BINARY)

$(SOURCE_BINARY): src/main.m src/RKToolCore.m src/RKToolCore.h
	@mkdir -p "$(BUILD_DIR)" "$(MODULE_CACHE)"
	CLANG_MODULE_CACHE_PATH="$(MODULE_CACHE)" $(CLANG) $(COMMON_FLAGS) $(APP_ARCH_FLAGS) -framework Cocoa src/main.m src/RKToolCore.m -o "$@"
	@echo "Built source executable $@"

check-upgrade-tool:
	@if [ -z "$(strip $(UPGRADE_TOOL_PATH))" ]; then \
		echo "error: make app requires an explicitly supplied Rockchip upgrade_tool." >&2; \
		echo "usage: make app UPGRADE_TOOL_PATH=/absolute/path/to/upgrade_tool" >&2; \
		exit 2; \
	fi
	@case "$(UPGRADE_TOOL_PATH)" in \
		/*) ;; \
		*) echo "error: UPGRADE_TOOL_PATH must be an absolute path: $(UPGRADE_TOOL_PATH)" >&2; exit 2 ;; \
	esac
	@if [ ! -f "$(UPGRADE_TOOL_PATH)" ] || [ ! -x "$(UPGRADE_TOOL_PATH)" ]; then \
		echo "error: UPGRADE_TOOL_PATH is not an executable file: $(UPGRADE_TOOL_PATH)" >&2; \
		exit 2; \
	fi
	@if ! lipo "$(UPGRADE_TOOL_PATH)" -verify_arch arm64 x86_64 >/dev/null 2>&1; then \
		echo "error: upgrade_tool must contain both arm64 and x86_64 slices." >&2; \
		exit 2; \
	fi

app: check-upgrade-tool source-build
	@mkdir -p "$(MACOS_DIR)" "$(RESOURCES_DIR)" "$(MODULE_CACHE)"
	cp "$(SOURCE_BINARY)" "$(MACOS_DIR)/$(APP_NAME)"
	cp Resources/Info.plist "$(CONTENTS)/Info.plist"
	cp Resources/AppIcon.icns "$(RESOURCES_DIR)/AppIcon.icns"
	cp Resources/config.ini "$(RESOURCES_DIR)/config.ini"
	cp "$(UPGRADE_TOOL_PATH)" "$(RESOURCES_DIR)/upgrade_tool"
	chmod 755 "$(MACOS_DIR)/$(APP_NAME)" "$(RESOURCES_DIR)/upgrade_tool"
	codesign --force --deep --sign - "$(APP_DIR)"
	@touch "$(APP_DIR)"
	@echo "Built $(APP_DIR)"

test: $(BUILD_DIR)/parser_tests $(BUILD_DIR)/runner_tests $(BUILD_DIR)/fake_upgrade_tool
	"$(BUILD_DIR)/parser_tests"
	"$(BUILD_DIR)/runner_tests" "$(abspath $(BUILD_DIR))/fake_upgrade_tool"

test-vendor: check-upgrade-tool
	"$(UPGRADE_TOOL_PATH)" -v
	"$(UPGRADE_TOOL_PATH)" LD | grep -E '^List of rockusb connected\([0-9]+\)'

runner-test: $(BUILD_DIR)/runner_tests $(BUILD_DIR)/fake_upgrade_tool
	"$(BUILD_DIR)/runner_tests" "$(abspath $(BUILD_DIR))/fake_upgrade_tool"

$(BUILD_DIR)/parser_tests: tests/parser_tests.m src/RKToolCore.m src/RKToolCore.h
	@mkdir -p "$(BUILD_DIR)" "$(MODULE_CACHE)"
	CLANG_MODULE_CACHE_PATH="$(MODULE_CACHE)" $(CLANG) $(COMMON_FLAGS) -framework Foundation tests/parser_tests.m src/RKToolCore.m -o "$@"

$(BUILD_DIR)/runner_tests: tests/runner_tests.m tests/fake_upgrade_tool.c src/main.m src/RKToolCore.m src/RKToolCore.h
	@mkdir -p "$(BUILD_DIR)" "$(MODULE_CACHE)"
	CLANG_MODULE_CACHE_PATH="$(MODULE_CACHE)" $(CLANG) $(COMMON_FLAGS) -Wno-nullability-completeness -framework Cocoa tests/runner_tests.m src/RKToolCore.m -o "$@"

$(BUILD_DIR)/fake_upgrade_tool: tests/fake_upgrade_tool.c
	@mkdir -p "$(BUILD_DIR)"
	$(CLANG) -Wall -Wextra tests/fake_upgrade_tool.c -o "$@"

run: app
	open "$(APP_DIR)"

clean:
	rm -rf "$(BUILD_DIR)"
