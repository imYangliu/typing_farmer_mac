SWIFT ?= swift

APP_TARGET := TypingFarmerMac
SELFTEST_TARGET := TypingFarmerCoreSelfTest
MAC_SUPPORT_SELFTEST_TARGET := TypingFarmerMacSupportSelfTest
SNAPSHOT_PATH ?= /tmp/typing-farmer-snapshot.png
SNAPSHOT_PIXEL_WIDTH ?= 2080
SNAPSHOT_PIXEL_HEIGHT ?= 1360
PANEL_SNAPSHOT_PREFIX ?= /tmp/typing-farmer
PANEL_SNAPSHOT_PIXEL_WIDTH ?= 720
PANEL_SNAPSHOT_PIXEL_HEIGHT ?= 1280

# Standalone Command Line Tools ship Swift Testing outside SwiftPM's default
# framework and runtime search paths. Full Xcode toolchains do not need this.
SELECTED_DEVELOPER_DIR := $(shell /usr/bin/xcode-select -p 2>/dev/null)
CLT_TEST_FRAMEWORKS_DIR := $(SELECTED_DEVELOPER_DIR)/Library/Developer/Frameworks
CLT_TEST_INTEROP_DIR := $(SELECTED_DEVELOPER_DIR)/Library/Developer/usr/lib
CLT_TEST_FRAMEWORK := $(if $(findstring /CommandLineTools,$(SELECTED_DEVELOPER_DIR)),$(wildcard $(CLT_TEST_FRAMEWORKS_DIR)/Testing.framework))
ifneq ($(CLT_TEST_FRAMEWORK),)
SWIFT_TEST_FLAGS ?= \
	-Xswiftc -F -Xswiftc $(CLT_TEST_FRAMEWORKS_DIR) \
	-Xlinker -F$(CLT_TEST_FRAMEWORKS_DIR) \
	-Xlinker -rpath -Xlinker $(CLT_TEST_FRAMEWORKS_DIR) \
	-Xlinker -rpath -Xlinker $(CLT_TEST_INTEROP_DIR)
else
SWIFT_TEST_FLAGS ?=
endif

.PHONY: help build release test selftest check snapshot snapshot-panels run package clean

help:
	@printf "Typing Farmer Mac\n"
	@printf "\n"
	@printf "Targets:\n"
	@printf "  make build     Build debug binaries\n"
	@printf "  make release   Build release binaries\n"
	@printf "  make test      Run Swift tests\n"
	@printf "  make selftest  Run core and macOS support self-tests\n"
	@printf "  make check     Build, test, and run both self-tests\n"
	@printf "  make snapshot  Render and verify the deterministic UI snapshot\n"
	@printf "  make snapshot-panels  Render and verify all control-panel tabs\n"
	@printf "  make run       Build and run the macOS app bundle\n"
	@printf "  make package   Build a local release app bundle without launching it\n"
	@printf "  make clean     Remove SwiftPM build artifacts\n"

build:
	$(SWIFT) build

release:
	$(SWIFT) build -c release

test:
	$(SWIFT) test $(SWIFT_TEST_FLAGS)

selftest:
	$(SWIFT) run $(SELFTEST_TARGET)
	$(SWIFT) run $(MAC_SUPPORT_SELFTEST_TARGET)

check: build test selftest

snapshot:
	$(SWIFT) run $(APP_TARGET) --snapshot "$(SNAPSHOT_PATH)"
	@test -s "$(SNAPSHOT_PATH)"
	@actual_width="$$(/usr/bin/sips -g pixelWidth "$(SNAPSHOT_PATH)" | /usr/bin/awk '/pixelWidth:/ { print $$2 }')"; \
	actual_height="$$(/usr/bin/sips -g pixelHeight "$(SNAPSHOT_PATH)" | /usr/bin/awk '/pixelHeight:/ { print $$2 }')"; \
	if [ "$$actual_width" != "$(SNAPSHOT_PIXEL_WIDTH)" ] || [ "$$actual_height" != "$(SNAPSHOT_PIXEL_HEIGHT)" ]; then \
		printf "Snapshot size mismatch: expected %sx%s, got %sx%s\n" \
			"$(SNAPSHOT_PIXEL_WIDTH)" "$(SNAPSHOT_PIXEL_HEIGHT)" "$$actual_width" "$$actual_height"; \
		exit 1; \
	fi; \
	printf "Snapshot verified: %s (%sx%s)\n" "$(SNAPSHOT_PATH)" "$$actual_width" "$$actual_height"

snapshot-panels:
	@set -e; \
	for tab in farm focus settings; do \
		output="$(PANEL_SNAPSHOT_PREFIX)-$${tab}-panel.png"; \
		$(SWIFT) run $(APP_TARGET) --snapshot "$$output" \
			--snapshot-surface control-panel --snapshot-tab "$$tab"; \
		test -s "$$output"; \
		actual_width="$$(/usr/bin/sips -g pixelWidth "$$output" | /usr/bin/awk '/pixelWidth:/ { print $$2 }')"; \
		actual_height="$$(/usr/bin/sips -g pixelHeight "$$output" | /usr/bin/awk '/pixelHeight:/ { print $$2 }')"; \
		if [ "$$actual_width" != "$(PANEL_SNAPSHOT_PIXEL_WIDTH)" ] \
			|| [ "$$actual_height" != "$(PANEL_SNAPSHOT_PIXEL_HEIGHT)" ]; then \
			printf "Panel snapshot size mismatch for %s: expected %sx%s, got %sx%s\n" \
				"$$tab" "$(PANEL_SNAPSHOT_PIXEL_WIDTH)" "$(PANEL_SNAPSHOT_PIXEL_HEIGHT)" \
				"$$actual_width" "$$actual_height"; \
			exit 1; \
		fi; \
		printf "Panel snapshot verified: %s (%sx%s)\n" \
			"$$output" "$$actual_width" "$$actual_height"; \
	done

run:
	./script/build_and_run.sh

package:
	./script/build_and_run.sh --package

clean:
	$(SWIFT) package clean

.PHONY: snapshot-journal
snapshot-journal:
	@set -e; for tab in 集市 布置 图鉴 目标 统计; do \
		$(SWIFT) run $(APP_TARGET) --snapshot "/tmp/typing-farmer-journal-$$tab.png" --snapshot-surface journal --snapshot-journal-tab "$$tab"; \
	done
	$(SWIFT) run $(APP_TARGET) --snapshot /tmp/typing-farmer-mini.png --snapshot-compact --snapshot-width 572 --snapshot-height 374

.PHONY: valley valley-demo valley-test valley-package valley-snapshot
valley:
	./script/valley.sh run
valley-demo:
	./script/valley.sh demo
valley-test:
	./script/valley.sh test
valley-package:
	./script/valley.sh package
valley-snapshot:
	./script/valley.sh snapshot /tmp/valley-farm.png
