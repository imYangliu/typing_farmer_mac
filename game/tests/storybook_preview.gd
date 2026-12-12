extends SceneTree
## 播放同一组农田操作，便于逐帧对照真实场景。必须使用隔离进度。
var game
var clock := 0.0
var cursor := 0
const CUES = [
	[0.42, "pet"], [1.05, KEY_D], [1.70, KEY_F], [2.35, KEY_G],
	[3.14, KEY_SPACE], [3.94, KEY_W], [4.12, KEY_E], [4.31, KEY_R],
	[4.72, "water"], [5.20, KEY_SPACE], [6.08, "harvest_all"],
	[7.30, "plant_all"], [7.75, "pet"], [8.65, KEY_SPACE],
]

func _initialize() -> void:
	if "--demo" not in OS.get_cmdline_user_args():
		push_error("Use -- --demo for the storybook preview")
		quit(1)
		return
	call_deferred("setup")

func setup() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var state: ValleyState = game.state
	state.order_choice = -1
	for i in state.plot_count():
		var p: Dictionary = state.plots[i]
		p.crop = 3 if i in [5, 11, 18] else (i + 1) % 3
		p.growth = 0.36 if i in [1, 2, 3, 9, 20, 23] else 1.0
	state.plots[2].growth = 0.93
	game.hud.toast_time = 0.0
	game.hud.refresh()

func _process(delta: float) -> bool:
	if game == null: return false
	clock += delta
	while cursor < CUES.size() and clock >= CUES[cursor][0]:
		var cue = CUES[cursor][1]
		cursor += 1
		if cue is int:
			for down in [true, false]:
				var event := InputEventKey.new()
				event.keycode = cue
				event.physical_keycode = cue
				event.pressed = down
				root.push_input(event, true)
		elif cue == "water":
			game.player_act(1)
		else:
			game.on_action(cue, 0)
	return clock >= 9.70
