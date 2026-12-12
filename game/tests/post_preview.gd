extends SceneTree
## 实际回放第六封信、做客和次日邮路。按键交给正式输入层，所有奖励按正常规则计算。
var game
var clock := 0.0
var frame := 0
var next := 0
var note := 0
var balance := 0
var grain := 0
const TIMES = [4.0,4.42,4.85,5.23,5.9,6.31,6.73,7.15,7.82,8.22,8.6,9.17]
const STEPS = [
	[1.0,"open"], [3.1,"bells"], [10.8,"read"], [14.35,"snow"], [15.9,"album"],
	[18.31,"garden"], [19.18,"select"], [20.52,"place"], [23.18,"visit"],
	[25.42,"share"], [28.15,"home"], [29.4,"dusk"], [30.63,"next"], [31.38,"open"]
]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--demo" not in args or "--showcase" not in args:
		push_error("Use -- --demo --showcase for the post preview")
		quit(1)
		return
	call_deferred("start")

func start() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.state.helper = false
	game.state.music_enabled = DisplayServer.get_name() != "headless"
	game.state.sound = game.state.music_enabled
	balance = game.state.coins
	grain = game.state.inventory[0]
	game.hud.toast_time = 0
	game.hud.refresh()

func play_note() -> void:
	var code := KeyboardFarm.LETTERS.unicode_at(game.hud.bells.keys[note])
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event,true)
	note += 1

func cue(action: String) -> void:
	var hud = game.hud
	match action:
		"open": game.on_action("post",0)
		"bells":
			hud.post_page.tasks[1].pressed.emit()
			hud.bells.recording = true
		"read": hud.bells.back.pressed.emit()
		"snow": hud.post_page.routes[3].pressed.emit()
		"album": hud.post_page.tabs[1].pressed.emit()
		"garden": hud.post_page.tabs[2].pressed.emit()
		"select": hud.post_page.items[2].pressed.emit()
		"place": hud.post_page.place.pressed.emit()
		"visit": game.on_action("post",3)
		"share": hud.post_page.treats[0].pressed.emit()
		"home": hud.close_modal()
		"dusk": game.on_action("time",0)
		"next":
			var post: ValleyPost = game.state.post
			post.advance_to(KeyStatistics.date_before(post.day,-1))
			game.on_action("time",0)
			hud.show_toast("次日清晨  ·  阿麦到了雪松岭")

func _process(delta: float) -> bool:
	if game == null: return false
	clock += delta
	frame += 1
	while next < STEPS.size() and clock >= STEPS[next][0]:
		cue(STEPS[next][1])
		next += 1
	while note < TIMES.size() and clock >= TIMES[note]: play_note()
	if clock > 34.6 and not game.quitting:
		var post: ValleyPost = game.state.post
		print("DEMO post complete at frame %d: %s" % [frame,post.to_dict()])
		if post.today_card() != 18 or post.collected() != 6 or post.leaves != 2 or post.placed != 2 or post.bonds[0] != 2 or game.state.coins != balance-120 or game.state.inventory[0] != grain-1:
			push_error("Post preview reward mismatch")
			quit(1)
			return false
		game.quit_game()
	return false
