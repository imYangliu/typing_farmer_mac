GODOT_BIN ?= $(CURDIR)/.tools/godot/Godot.app/Contents/MacOS/Godot
SNAPSHOT_PATH ?= /tmp/valley-farm.png
export GODOT_BIN

.PHONY: help setup run demo test check build package snapshot valley valley-demo valley-test valley-package valley-snapshot
help:
	@echo "溪谷农场 · Godot"
	@echo "  make setup     Install the pinned engine and macOS export template"
	@echo "  make run       Run the game with macOS input bridge"
	@echo "  make demo      Run isolated demo progress"
	@echo "  make test      Check input bridge, rules, music loops and scene interactions"
	@echo "  make package   Export and sign dist/ValleyFarmer.app"
	@echo "  make snapshot  Render the game to SNAPSHOT_PATH"

setup:
	./script/setup_valley.sh
run:
	./script/valley.sh run
demo:
	./script/valley.sh demo
test:
	./script/valley.sh test
check: test
build: package
package:
	./script/valley.sh package
snapshot:
	./script/valley.sh snapshot "$(SNAPSHOT_PATH)"

# Keep the previously documented Godot command names as convenience aliases.
valley: run
valley-demo: demo
valley-test: test
valley-package: package
valley-snapshot: snapshot
