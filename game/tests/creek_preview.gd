extends SceneTree
## 在隔离的展示农场中回放同一段操作。只固定抽样种子，收线、长度、奖励都由正式规则计算。
var game
var fish: FishingState
var clock := 0.0
var frame := 0
var landed := -1.0
var coins_before := 0
var down := false
var next := 0
const START = [
	[.26, "pet"], [.57, KEY_W], [1.15, KEY_E], [2.00, "pond"], [3.75, "bridge"],
	[5.13, "book"], [5.85, "star"], [7.11, "travel"], [8.85, KEY_SPACE]
]
const RETURN = [
	[2.80, "book"], [4.85, "home"], [6.85, "time"], [7.80, "mill"], [9.65, "inventory"],
	[11.65, "orders"], [14.04, "deliver"], [14.85, "pet"]
]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--demo" not in args or "--showcase" not in args:
		push_error("Use -- --demo --showcase for the creek preview")
		quit(1)
		return
	call_deferred("start")

func start() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	fish = game.state.fishing
	fish.rng.seed = 4
	game.state.helper = false
	game.state.bakery_stage = 2
	game.state.music_enabled = DisplayServer.get_name() != "headless"
	game.state.sound = game.state.music_enabled
	game.hud.toast_time = 0
	game.hud.refresh()

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	root.push_input(event, true)

func cue(value: Variant) -> void:
	if value is int:
		if value == KEY_SPACE: coins_before = game.state.coins
		key(value, true)
		key(value, false)
		return
	var pond = game.hud.pages.pond
	match value:
		"bridge": pond.move_to(1)
		"book": pond.open_book()
		"star": pond.select_entry(11)
		"travel": pond.follow_hint()
		"home":
			pond.close_book()
			game.hud.close_modal()
		_: game.on_action(value, 0)

func _process(delta: float) -> bool:
	if game == null: return false
	clock += delta
	frame += 1
	if landed < 0 and fish.phase == "result":
		if down: key(KEY_SPACE, false)
		landed = clock
		next = 0
		print("DEMO landing %.2fs: %s, wallet +%d" % [landed, fish.last_catch, game.state.coins - coins_before])
		if fish.last_catch.get("fish",-1) != 11 or game.state.coins - coins_before != 100:
			push_error("Unexpected demo catch")
			quit(1)
			return false
	var cues := START if landed < 0 else RETURN
	var elapsed := clock if landed < 0 else clock - landed
	while next < cues.size() and elapsed >= cues[next][0]:
		cue(cues[next][1])
		next += 1
	if fish.phase == "bite" and fish.time_left < 3.36:
		down = true
		key(KEY_SPACE, true)
	elif fish.phase == "reeling":
		if down and fish.tension >= .77:
			down = false
			key(KEY_SPACE, false)
		elif not down and fish.tension <= .36:
			down = true
			key(KEY_SPACE, true)
	if landed > 0 and elapsed > 16.74 and not game.quitting:
		print("DEMO complete at frame %d: bakery %d" % [frame, game.state.bakery_stage])
		game.quit_game()
	return clock > 42.0
