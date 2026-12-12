extends Node
## Single-view desktop typing companion coordinator:
## drives the storybook keyboard board, global macOS typing bridge, audio, and atomic saves.

const State = preload("res://scripts/farm_state.gd")
const PostArt = preload("res://scripts/post_art.gd")
const Music = preload("res://scripts/farm_music.gd")
const HUD = preload("res://scripts/hud.gd")

var music: FarmMusic
var fish_hold_sources: Dictionary = {}
var previous_fish_phase: String = "idle"
var state: ValleyState = State.new()
var hud: ValleyHUD
var hovered: int = -1
var sweeping: bool = false
var sweep_last: int = -1
var night: bool = false
var ui_clock: float = 0.0
var save_clock: float = 0.0
var helper_clock: float = 0.0
var bridge_clock: float = 0.0
var bridge_pid: int = -1
var bridge_last_count: int = -1
var bridge_last_keys: Dictionary = {}
var bridge_last_days: Dictionary = {}
var bridge_session: String = ""
var bridge_path: String
var bridge_command: String
var bridge_seq: int = 0
var bridge_authorized: bool = false
var bridge_menu_seq: int = 0
var save_path: String = "user://valley-v6.json"
var demo: bool = false
var snapshot_path: String = ""
var smoke: bool = false
var evening: bool = false
var showcase: bool = false
var starter: bool = false
var snapshot_modal: String = ""
var voices: Array[AudioStreamPlayer] = []
var voice_cursor: int = 0
var save_error_shown: bool = false
var previous_flour: int = 0
var last_pet: float = -100.0
var quitting: bool = false
var post_checked_at := -1
var saved_window_size: Vector2i = Vector2i(1440, 900)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--demo": demo = true
		if arg == "--smoke": smoke = true
		if arg == "--evening": evening = true
		if arg == "--showcase": showcase = true
		if arg == "--starter":
			starter = true
			demo = true
		if arg.begins_with("--snapshot-modal="): snapshot_modal = arg.trim_prefix("--snapshot-modal=")
		if arg.begins_with("--snapshot="): snapshot_path = arg.trim_prefix("--snapshot=")

	if demo or not snapshot_path.is_empty() or smoke:
		demo = true
		state.order_index = 2
		state.order_choice = 1
		state.bakery_stage = 1
		state.flowers_unlocked = true
		state.coins = 135
		state.inventory = [8, 5, 0]
		state.help_seen = true
		for i in range(12):
			state.plots[i].crop = i % 3
			state.plots[i].growth = 1.0 if i % 4 < 2 else 0.35 + i * 0.035
	else:
		load_save()

	if showcase and demo:
		# 展示农场预演前五天，只走游戏内日历和奖励，不接触系统日期或真实存档。
		var today := KeyStatistics.today()
		state.post = ValleyPost.new(KeyStatistics.date_before(today,5))
		for offset in range(5,0,-1):
			state.post.advance_to(KeyStatistics.date_before(today,offset))
			state.post.work(200,0)
		state.post.unread = -1
		state.post.advance_to(today)
		if snapshot_modal in ["post-open","album","yard","guests","spring-home"]:
			state.post.work(200,0)
			state.post.unread = -1
			if snapshot_modal == "post-open": snapshot_modal = "post"
		state.order_index = 3
		state.watermill = true
		state.expanded = true
		state.helper = true
		state.bakery_stage = 3
		state.flour = 2
		if snapshot_modal == "spring-home": state.place_souvenir(2)
		state.quality = [2, 0, 0]
		for i in range(KeyboardFarm.TOTAL_COUNT):
			state.plots[i].crop = (i / 12) as int
			state.plots[i].growth = 0.55 if i % 4 == 0 else 1.0
		for i in [3, 14, 22]:
			state.plots[i].crop = 3
			state.plots[i].growth = 1.0
		for day in range(7):
			for code in KeyboardFarm.MAC_CODES + [49, 36, 51, 55, 56, 48]:
				state.statistics.record(code, 12 + ((code * 19 + day * 31) % 110) * (7 - day), KeyStatistics.date_before(KeyStatistics.today(), day))
		state.fishing.collection = [3, 2, 1, 0, 2, 3, 1, 0, 0, 2, 0, 0]
		state.fishing.records = [9.2, 22.8, 45.2, 0.0, 32.0, 16.4, 40.3, 0.0, 0.0, 12.1, 0.0, 0.0]

	if demo and starter:
		state = State.new()
		state.help_seen = snapshot_modal != "welcome"

	state.post.advance_to(KeyStatistics.today())
	state.post.delivered.connect(post_arrival, CONNECT_DEFERRED)
	night = evening
	state.fishing.night = night
	previous_flour = state.flour
	get_viewport().disable_3d = true

	hud = HUD.new()
	add_child(hud)
	hud.board.night = night
	hud.demo_mode = demo
	hud.setup(state)
	if demo:
		hud.input_status = "试玩示例数据 · 不写入正式存档" if showcase else "试玩模式 · 不连接桌面键盘"
	hud.action.connect(on_action)
	hud.fishing_input_reset.connect(release_fishing_input)

	music = Music.new()
	add_child(music)
	music.setup(state, smoke or not snapshot_path.is_empty())
	hud.music = music

	for i in range(6):
		var player = AudioStreamPlayer.new()
		player.volume_db = -14
		add_child(player)
		voices.append(player)

	get_tree().auto_accept_quit = false
	if not demo:
		start_bridge()
	if not state.help_seen:
		hud.show_modal("help")
	elif state.post.unread >= 0:
		hud.show_toast("阿麦把信留在左下角的四季邮局了。",4.0)
	elif not state.post.delivered_today() and state.post.total() > 0:
		var id := state.post.today_card()
		hud.show_toast("阿麦到了%s  ·  今天的信《%s》" % [ValleyPost.ROUTES[id/6],PostArt.STORIES[id][0]],4.0)
	else:
		hud.show_toast("欢迎回到指尖溪谷 · 打字即可生长，成熟敲键自动收割。")

	if smoke:
		call_deferred("run_scene_smoke")
	elif not snapshot_path.is_empty():
		call_deferred("capture_snapshot")

func sync_post() -> void:
	# 游戏可能一直挂在桌面。输入和恢复窗口后都按本地自然日换题。
	var now := int(Time.get_unix_time_from_system())
	if now == post_checked_at: return
	post_checked_at = now
	if not state.post.advance_to(KeyStatistics.today()): return
	if hud.modal_kind in ["post", "bells"]: hud.show_modal("post")
	hud.refresh()
	hud.show_toast("新一天的邮路准备好了  ·  去四季邮局看看", 4.2)
	save_game()

func post_arrival(first: bool) -> void:
	# 收获、续种与奖励都完成后再保存，避免保存中间状态。
	if quitting: return
	hud.refresh()
	if hud.modal_kind == "":
		hud.show_toast("阿麦送来了明信片  ·  金叶 +1  ·  点左下角拆信" if first else "今日邮路完成 %d/3  ·  金叶 +1" % state.post.done_count(),4.4)
		if first: hud.board.trigger_pet()
	save_game()

func _process(delta: float) -> void:
	if hud == null: return
	sync_post()
	state.tick(delta)
	state.fishing.night = night
	var fishing_active: bool = hud.modal_kind == "pond" and not hud.pages.pond.journal.visible and (demo or smoke or DisplayServer.window_is_focused())
	if not fishing_active: fish_hold_sources.clear()
	state.fishing.holding = not fish_hold_sources.is_empty()
	state.fishing.tick(delta, fishing_active)

	if state.fishing.phase != previous_fish_phase:
		if state.fishing.phase == "bite": play("sfx_water", 1.3)
		if state.fishing.phase == "result" and not state.fishing.last_catch.is_empty():
			var fish_res := state.claim_fish_reward(state.fishing.last_catch)
			if fish_res.ok:
				# 只在状态切到收获时入账，卡片和返程汇总均复用这笔实际金额。
				state.fishing.last_catch.coins = fish_res.coins
				state.fishing.last_catch.post = state.post.fish_at(state.fishing.spot,night)
				if is_instance_valid(hud.pages.pond):
					hud.pages.pond.haul += 1
					hud.pages.pond.earnings += fish_res.coins
			play("sfx_harvest", 1.12)
			save_game()
		previous_fish_phase = state.fishing.phase
		hud.pages.refresh()

	var music_scene: String = "pond" if hud.modal_kind == "pond" else "bakery" if hud.modal_kind in ["orders", "mill"] else "night" if night else "day"
	music.step(delta, music_scene)

	if get_viewport().gui_get_hovered_control() != null:
		hovered = -1
		hud.board.hover_hotspot = ""

	hud.board.hover = hovered if hud.modal_kind == "" else -1
	hud.board.night = night
	hud.board.queue_redraw()
	hud.update(delta, hovered)

	ui_clock += delta
	save_clock += delta
	helper_clock += delta
	bridge_clock += delta

	if ui_clock >= 0.25:
		ui_clock = 0.0
		hud.refresh()
		if state.flour > previous_flour:
			hud.show_toast("面粉磨好了 · +%d 袋，已收入仓库" % (state.flour - previous_flour), 5.0)
			play("sfx_harvest")
		previous_flour = state.flour

	if save_clock >= 5.0:
		save_clock = 0.0
		save_game()

	if bridge_clock >= 0.25:
		bridge_clock = 0.0
		poll_bridge()

	if state.helper and helper_clock >= 16.0:
		helper_clock = 0.0
		for i in range(state.plot_count()):
			if state.ripe(i):
				var res := state.harvest_and_replant(i, true)
				feedback(i, res)
				break

	# Keep background refresh snappy when visible as a desktop companion, low-power when minimized.
	var mode := DisplayServer.window_get_mode()
	Engine.max_fps = 60 if DisplayServer.window_is_focused() else (2 if mode == DisplayServer.WINDOW_MODE_MINIMIZED else 15)

func _input(event: InputEvent) -> void:
	if hud != null and (event is InputEventKey or event is InputEventMouseButton): sync_post()
	if hud != null and hud.modal_kind == "bells" and event is InputEventKey:
		if event.pressed and not event.echo and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
			if event.keycode == KEY_ESCAPE: hud.dismiss()
			else: hud.bells.hit(KeyboardFarm.index_for_mac(KeyboardFarm.mac_for_local(event.physical_keycode)))
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		fish_hold_sources.erase("mouse")
		sweeping = false
		sweep_last = -1
	if event is InputEventKey and event.physical_keycode == KEY_SPACE:
		if not event.pressed: fish_hold_sources.erase("space")
		if hud != null and hud.modal_kind == "pond":
			if event.pressed and not event.echo: on_action("fish_down", 1)
			state.fishing.holding = not fish_hold_sources.is_empty()
			get_viewport().set_input_as_handled()
			return

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			hud.dismiss()
			return
		# 第一屏允许直接照图试敲，按键仍然走正常的收获逻辑。
		if hud.modal_kind == "help" and not state.help_seen and event.physical_keycode in [KEY_Q, KEY_W] and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
			hud.close_modal()
		if hud.modal_kind != "":
			return
		if not event.ctrl_pressed and not event.meta_pressed and not event.alt_pressed:
			var code: int = KeyboardFarm.mac_for_local(event.physical_keycode)
			if code >= 0:
				var target: int = state.typing(1, code)
				handle_typing_visuals(target)
	if hud.modal_kind != "":
		return
	if event is InputEventMouse:
		var local_pos: Vector2 = hud.board.get_global_transform_with_canvas().affine_inverse() * event.position
		hovered = hud.board.plot_at(local_pos)
		var spot: String = hud.board.hotspot_at(local_pos) if hovered < 0 else ""
		hud.board.hover_hotspot = spot
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if (hovered >= 0 or not spot.is_empty()) else Input.CURSOR_ARROW)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if hovered >= 0:
				sweeping = true
				sweep_last = hovered
				player_act(hovered)
			elif spot in ["orders", "mill", "post"]:
				on_action(spot, 0)
			elif spot == "guest":
				on_action("post", 3)
			elif spot == "pet":
				pet()
		elif event is InputEventMouseMotion and sweeping and hovered >= 0 and hovered != sweep_last:
			sweep_last = hovered
			# Sweep-drag harvests ripe tiles or plants empty tiles seamlessly.
			if state.ripe(hovered) or state.plots[hovered].crop == -1:
				player_act(hovered)

func handle_typing_visuals(target: int) -> void:
	if target >= 0:
		hud.board.emit_key_burst(target)
	var events := state.drain_harvest_events()
	for ev in events:
		feedback(int(ev.index), ev, false)
	if not events.is_empty():
		hud.refresh()
		save_game()

func player_act(index: int, ignore_care: bool = false) -> Dictionary:
	var care: bool = state.care_mode
	if ignore_care: state.care_mode = false
	var result: Dictionary = state.act(index)
	state.care_mode = care
	feedback(index, result)
	return result

func feedback(index: int, result: Dictionary, commit: bool = true) -> void:
	if not result.get("ok", false):
		if result.has("message"):
			hud.show_toast(result.message, 2.0)
		return
	hud.board.feedback(index, result)
	match result.get("kind", ""):
		"harvest":
			play("sfx_harvest", 1.0 + state.combo * 0.045)
			if int(result.get("combo_bonus", 0)) > 0:
				hud.show_toast("连收 ×%d · 额外 +%d 金币" % [state.combo, int(result.combo_bonus)], 1.8)
			elif state.order_ready():
				hud.show_toast("订单收成准备好了！点左上信件或右上角面包房交付。", 4.0)
		"water":
			play("sfx_water")
		"plant":
			if not result.has("crop"): hud.show_toast(result.message)
			play("sfx_water", 1.35)
	if commit:
		hud.refresh()
		save_game()

func play(name_: String, pitch: float = 1.0) -> void:
	if not state.sound or not snapshot_path.is_empty() or smoke:
		return
	var voice = voices[voice_cursor % voices.size()]
	voice_cursor += 1
	voice.stream = load("res://assets/audio/" + name_ + ".wav")
	voice.pitch_scale = pitch
	voice.play()

func pet() -> void:
	if state.elapsed - last_pet < 0.8:
		return
	last_pet = state.elapsed
	hud.board.trigger_pet()
	play("sfx_pet")

func on_action(name_: String, value: int) -> void:
	match name_:
		"first_harvest":
			if hud.modal_kind != "help" or state.help_seen or value not in [0,1]: return
			hud.close_modal()
			player_act(value)
		"post":
			hud.show_modal("post",value)
		"post_route":
			state.post.plan(value)
		"post_treat":
			if state.treat_guest(value):
				hud.board.guest_time = state.elapsed
				play("sfx_pet",1.14)
		"post_place":
			if state.place_souvenir(value):
				hud.close_modal()
				hud.show_toast("「%s」摆好了  ·  在四季邮局可随时更换" % ValleyPost.GIFTS[value])
				play("sfx_harvest")
		"post_rain":
			if state.rain_for_leaves():
				hud.close_modal()
				hud.board.creek_breeze()
				hud.show_toast("金叶唤雨  ·  生长中的作物 +35%")
				play("sfx_water")
			elif is_instance_valid(hud.post_page):
				hud.post_page.message.text = "没有正在生长的作物，金叶已保留。"
		"bells":
			hud.show_modal("bells")
		"tune_end":
			pass
		"post_fish":
			if not state.fishing.busy():
				state.fishing.select_spot(state.post.spot())
				night = state.post.night()
				state.fishing.night = night
			hud.show_modal("pond")
		"seed":
			if value < 0 or value > 3 or (value == 3 and not state.flowers_unlocked): return
			state.care_mode = false
			state.selected = value
			hud.show_toast("已选%s，点空田或按住划过播种。" % State.CROPS[value].name, 2.2)
		"plant_all":
			var res := state.plant_all()
			if res.ok:
				for idx in res.planted:
					hud.board.feedback(idx, {"kind": "plant", "crop": res.crop}, res.planted.size() > 1)
				play("sfx_water", 1.35)
			hud.show_toast(res.message, 2.4)
		"heatmap_overlay":
			hud.board.heatmap_overlay = not hud.board.heatmap_overlay
			hud.show_toast("已开启农田热力叠加 · 高频键种高价作物，冷门键摆花圃" if hud.board.heatmap_overlay else "已关闭农田热力叠加", 3.2)
		"compact":
			hud.compact_mode = not hud.compact_mode
			if not smoke and snapshot_path.is_empty():
				if hud.compact_mode:
					saved_window_size = DisplayServer.window_get_size()
					DisplayServer.window_set_size(Vector2i(960, 600))
					DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
				else:
					DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)
					DisplayServer.window_set_size(saved_window_size)
			if hud.modal_kind == "settings": hud.show_modal("settings")
			hud.show_toast("已切换小窗置顶伴侣模式" if hud.compact_mode else "已恢复标准窗口", 2.5)
		"auto_replant":
			state.auto_replant = not state.auto_replant
			hud.show_modal("settings")
		"fish", "fish_down":
			if hud.modal_kind != "pond" or hud.pages.pond.journal.visible: return
			if state.fishing.phase == "bite": state.fishing.reel()
			elif state.fishing.phase in ["idle", "result"]:
				if value != 2: state.fishing.aim = state.fishing.school()
				if state.fishing.cast(): play("sfx_water")
			if state.fishing.phase == "reeling": fish_hold_sources["space" if value == 1 else "mouse"] = true
			state.fishing.holding = not fish_hold_sources.is_empty()
		"fish_up":
			fish_hold_sources.erase("space" if value == 1 else "mouse")
			state.fishing.holding = not fish_hold_sources.is_empty()
		"fish_spot":
			state.fishing.select_spot(value)
		"music_toggle":
			state.music_enabled = not state.music_enabled
			hud.show_modal("settings")
		"music_volume":
			state.music_volume = clampf(value / 100.0, 0, 1)
		"orders", "build", "inventory", "settings", "mill", "statistics", "pond":
			hud.show_modal(name_)
		"choose_order":
			state.choose_order(value)
			hud.show_modal("orders")
		"mill_start":
			var result = state.start_milling(value)
			hud.show_modal("mill")
			if result.ok: play("sfx_water")
		"water_all", "care":
			state.care_mode = true
			hud.close_modal()
			hud.show_toast("选择一块嫩苗照料 · 剩余 %d 次；每 120 次打字积攒 1 次" % state.care_charges, 4.0)
		"harvest_all":
			# 每格即时入账。一批只播一次提示和音效，防止几十个音符同时叠加。
			var ready: Array[int] = []
			for i in range(state.plot_count()):
				if state.ripe(i): ready.append(i)
			if ready.size() == 1:
				feedback(ready[0], state.harvest(ready[0]), false)
			elif not ready.is_empty():
				var bounty := 0
				for i in ready:
					var pick := state.harvest(i)
					hud.board.feedback(i, pick, true)
					bounty += int(pick.bonus)
				play("sfx_harvest", 1.14)
				var hint := "  ·  订单可交付" if state.order_ready() else ""
				hud.show_toast("收获 %d 块田  ·  +%d 金币%s" % [ready.size(), bounty, hint], 2.4)
		"deliver":
			var result = state.deliver()
			hud.close_modal()
			hud.show_toast(result.get("message", ""), 5.0)
			if result.ok:
				play("sfx_harvest")
		"watermill", "expanded", "helper":
			var result = state.upgrade(name_)
			hud.close_modal()
			if name_ == "watermill" and result.ok: hud.show_modal("mill")
			hud.show_toast(result.message, 4.5)
			if result.ok:
				play("sfx_harvest")
		"sell":
			var coins_earned: int = state.sell_surplus()
			hud.close_modal()
			hud.show_toast("出售多余收成，获得 %d 金币。订单所需已留好。" % coins_earned if coins_earned > 0 else "这些收成刚好留给订单，再收获一些吧。", 3.8)
			if coins_earned > 0: play("sfx_harvest")
		"pet": pet()
		"keys": state.show_keys = not state.show_keys
		"time":
			if hud.modal_kind != "pond" or state.fishing.phase not in ["waiting", "bite", "reeling"]:
				night = not night
				state.fishing.night = night
				state.fishing.clear_result()
		"sound":
			state.sound = not state.sound
			hud.show_modal("settings")
		"permission": request_permission()
		"quit": quit_game()
	hud.refresh()
	save_game()

func load_save() -> void:
	var candidates = [save_path, save_path + ".bak"]
	for path in candidates:
		if not FileAccess.file_exists(path): continue
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			var payload = parse_json(file.get_as_text())
			if payload is Dictionary and state.restore(payload):
				return

func save_game() -> void:
	if demo: return
	var file = FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		if not save_error_shown:
			hud.show_toast("暂时无法保存，请检查磁盘空间。", 8.0)
			save_error_shown = true
		return
	file.store_string(JSON.stringify(state.to_dict()))
	file.flush()
	file.close()
	if FileAccess.file_exists(save_path):
		var primary = parse_json(FileAccess.get_file_as_string(save_path))
		var verifier = State.new()
		if primary is Dictionary and verifier.restore(primary, false):
			if DirAccess.copy_absolute(save_path, save_path + ".bak") != OK:
				return
		else:
			DirAccess.copy_absolute(save_path, save_path + ".corrupt")
	var error = DirAccess.rename_absolute(save_path + ".tmp", save_path)
	if error != OK and not save_error_shown:
		hud.show_toast("存档替换失败，上一份进度仍保留。", 8.0)
		save_error_shown = true

func bridge_executable() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://native/ValleyInputBridge")
	return OS.get_executable_path().get_base_dir().path_join("ValleyInputBridge")

func start_bridge() -> void:
	if OS.get_name() != "macOS": return
	bridge_path = ProjectSettings.globalize_path("user://input-session-%d.json" % OS.get_process_id())
	bridge_command = bridge_path + ".command"
	var exe = bridge_executable()
	if not FileAccess.file_exists(exe):
		hud.input_status = "桌面桥接未安装 · 仍可在游戏内打字"
		return
	bridge_pid = OS.create_process(exe, ["--output", bridge_path, "--parent", str(OS.get_process_id())])

func poll_bridge() -> void:
	if demo or bridge_path.is_empty() or not FileAccess.file_exists(bridge_path): return
	var text_ = FileAccess.get_file_as_string(bridge_path)
	var data = parse_json(text_)
	if not data is Dictionary: return
	consume_bridge_counts(data)
	bridge_authorized = bool(data.get("authorized", false)) and bool(data.get("listening", false))
	hud.input_status = "桌面陪伴已连接 · 物理键位已映射" if bridge_authorized else "桌面键盘未连接 · 游戏内打字仍可生长"
	if bool(data.get("paused", false)):
		hud.input_status = "桌面陪伴已暂停 · 可从菜单栏恢复"
	if is_instance_valid(hud.settings_status):
		hud.settings_status.text = hud.input_status
	var menu_seq: int = int(data.get("menu_seq", 0))
	if menu_seq > bridge_menu_seq:
		bridge_menu_seq = menu_seq
		match data.get("menu_action", ""):
			"show":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_move_to_foreground()
			"quit": quit_game()

func request_permission() -> void:
	if demo:
		hud.close_modal()
		hud.show_toast("试玩模式不连接全局键盘。正式启动后可开启。", 5.0)
		return
	if bridge_pid <= 0 or not OS.is_process_running(bridge_pid):
		start_bridge()
	bridge_seq += 1
	var file = FileAccess.open(bridge_command, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"request": bridge_seq}))
		hud.close_modal()
		hud.show_toast("请在 macOS 的输入监控设置中允许溪谷农场。", 6.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		fish_hold_sources.clear()
		state.fishing.holding = false
		sweeping = false
		sweep_last = -1
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

func quit_game() -> void:
	if quitting: return
	quitting = true
	set_process(false)
	save_game()
	if music != null: music.shutdown()
	for voice in voices:
		voice.stop()
		voice.stream = null
	await get_tree().create_timer(0.15).timeout
	if bridge_pid > 0 and OS.is_process_running(bridge_pid):
		OS.kill(bridge_pid)
	for path in [bridge_path, bridge_command]:
		if not path.is_empty() and FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	get_tree().quit()

func capture_snapshot() -> void:
	var postal_page: int = {"album":1,"yard":2,"guests":3}.get(snapshot_modal,0)
	if postal_page > 0: snapshot_modal = "post"
	var open_book := snapshot_modal == "pond-book"
	if snapshot_modal in ["pond-bridge", "pond-bay", "pond-book"]:
		state.fishing.spot = 1 if snapshot_modal == "pond-bridge" else 2
		snapshot_modal = "pond"
	var fishing_capture: bool = snapshot_modal in ["pond-reeling", "pond-catch", "pond-bite", "pond-warning"]
	if fishing_capture:
		var capture_kind: String = snapshot_modal
		snapshot_modal = "pond"
		state.fishing.spot = 2
		state.fishing.cast()
		state.fishing.hooked = 6
		state.fishing.phase = "reeling"
		state.fishing.progress = 0.60
		state.fishing.tension = 0.54
		state.fishing.time_left = 20.0
		state.fishing.result = "按住收线 · 松手缓压"
		if capture_kind == "pond-bite":
			state.fishing.phase = "bite"
			state.fishing.time_left = 3.6
		if capture_kind == "pond-warning": state.fishing.tension = .92
		if capture_kind == "pond-catch":
			state.fishing.progress = 1.0
			state.fishing.land()
	if snapshot_modal == "mill-working":
		state.watermill = true
		state.start_milling(1)
		state.advance_mill(8)
		snapshot_modal = "mill"
	if snapshot_modal == "flowers":
		state.selected = 3
		state.plots[13].crop = -1
		hovered = 13
	await get_tree().process_frame
	if snapshot_modal == "welcome" and starter:
		await get_tree().create_timer(.35).timeout
	if snapshot_modal in ["bells","post","orders", "build", "inventory", "settings", "help", "mill", "statistics", "pond"]:
		hud.show_modal(snapshot_modal,postal_page)
		if open_book: hud.pages.pond.open_book()
		await get_tree().create_timer(.98 if state.fishing.phase == "result" else .35).timeout
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	hud.toast_time = 0.0
	hud.toast_panel.visible = false
	await RenderingServer.frame_post_draw
	var image = get_viewport().get_texture().get_image()
	var error = image.save_png(snapshot_path)
	print("Snapshot: ", snapshot_path, " ", image.get_size(), " error=", error)
	get_tree().quit(0 if error == OK else 1)

func consume_bridge_counts(data: Dictionary) -> void:
	var session_ = data.get("session", "")
	var keys = data.get("key_counts", {})
	var day_keys = data.get("day_keys", {})
	if not session_ is String or session_.is_empty() or not KeyStatistics.valid_counts(keys) or not day_keys is Dictionary or day_keys.size() > 31: return
	for date in day_keys:
		if not date is String or not KeyStatistics.valid_date(date) or not KeyStatistics.valid_counts(day_keys[date]): return
	if session_ != bridge_session:
		bridge_session = session_
		bridge_last_keys.clear()
		bridge_last_days.clear()
		bridge_last_count = 0
	var budget: int = 120
	var last_target: int = -1
	for key in keys:
		var count: int = int(keys[key])
		var delta: int = maxi(0, count - int(bridge_last_keys.get(key, 0)))
		if delta > 0:
			# 休眠唤醒后的批次可能跨午夜。只有今天实际增加的键数能推进新信。
			var today := state.post.day
			var current := delta
			if day_keys.is_empty():
				state.statistics.record(int(key), delta)
			else:
				var prior := int(bridge_last_days.get(today,{}).get(key,0))
				current = clampi(int(day_keys.get(today,{}).get(key,0))-prior,0,delta)
			state.post.work(current,0)
			var growth: int = mini(budget, delta)
			if growth > 0:
				# 同一批里空格只触发水波，不能覆盖前一个有收获的键位。
				var target := state.typing(growth, int(key), false, delta-current)
				if target >= 0: last_target = target
			budget -= growth
		bridge_last_keys[key] = maxi(count, int(bridge_last_keys.get(key, 0)))
	if last_target >= 0:
		handle_typing_visuals(last_target)
	for date in day_keys:
		if not bridge_last_days.has(date): bridge_last_days[date] = {}
		for key in day_keys[date]:
			var count: int = int(day_keys[date][key])
			var previous: int = int(bridge_last_days[date].get(key, 0))
			state.statistics.record(int(key), maxi(0, count - previous), date)
			bridge_last_days[date][key] = maxi(count, previous)
	var dates = bridge_last_days.keys()
	dates.sort()
	while dates.size() > 31: bridge_last_days.erase(dates.pop_front())

func run_scene_smoke() -> void:
	await get_tree().process_frame
	var failures: Array[String] = []
	# 指向生长中的南瓜，等容器完成布局后检查纸签和进度条。
	var pumpkin: Rect2 = hud.board.field(2)
	var hover_event := InputEventMouseMotion.new()
	hover_event.position = pumpkin.get_center()
	get_viewport().push_input(hover_event, true)
	await get_tree().process_frame
	await get_tree().process_frame
	if not hud.tooltip.visible or hud.tooltip_label.get_line_count() != 1 or hud.tooltip.get_rect().intersects(pumpkin):
		failures.append("crop hint stays on one line above the hovered plot")
	if not hud.tooltip_bar.visible or hud.tooltip_bar.size.x < pumpkin.size.x:
		failures.append("crop hint has room for the growth bar")

	# 1. Storybook click harvest yields immediate coin bounty + click plant.
	var harvest_before := int(state.total_harvests)
	var coins_before := int(state.coins)
	await smoke_click(hud.board.field(0).get_center())
	if state.total_harvests != harvest_before + 1 or state.coins <= coins_before:
		failures.append("storybook harvest click and immediate coin bounty")
	await smoke_click(hud.board.field(0).get_center())
	if state.plots[0].crop != state.selected:
		failures.append("storybook planting click")

	# 2. Typing on a ripe key directly harvests and auto-replants.
	state.plots[1].crop = 0
	state.plots[1].growth = 1.0
	var h_before := state.total_harvests
	await smoke_key(KEY_W, true)
	await smoke_key(KEY_W, false)
	if state.total_harvests != h_before + 1 or state.plots[1].crop != 0 or state.plots[1].growth >= 1.0:
		failures.append("typing ripe key auto-harvests and replants")

	# 3. Bulk plant_all fills empty plots.
	state.selected = 0
	on_action("plant_all", 0)
	var empty_after := 0
	for i in range(state.plot_count()):
		if state.plots[i].crop == -1: empty_after += 1
	if empty_after != 0:
		failures.append("plant_all fills empty plots")

	# 4. Watermill upgrade, mill processing, and order delivery.
	state.coins = 135
	on_action("watermill", 0)
	if not state.watermill or state.coins != 75:
		failures.append("watermill transaction")
	on_action("harvest_all", 0)
	for kind in ["orders", "build", "inventory", "settings", "help", "mill", "statistics", "pond"]:
		hud.show_modal(kind)
		await get_tree().process_frame
		if hud.modal_kind != kind: failures.append("modal " + kind)
		hud.close_modal()
	await get_tree().process_frame

	# 5. HUD icon routing & modal shade click isolation.
	await smoke_click(hud.seed_buttons[1].get_global_rect().get_center())
	if state.selected != 1: failures.append("seed icon click routing")
	await smoke_click(hud.inventory_button.get_global_rect().get_center())
	if hud.modal_kind != "inventory": failures.append("backpack icon click routing")
	var count_before: int = state.total_harvests
	await smoke_click(Vector2(20, 20))
	if hud.modal_kind != "" or state.total_harvests != count_before:
		failures.append("modal shade consumes click")
	await smoke_click(hud.quest_button.get_global_rect().get_center())
	if hud.modal_kind != "orders": failures.append("letter icon click routing")
	await smoke_click(hud.order_buttons[0].get_global_rect().get_center())
	if state.order_choice != 0: failures.append("market card click")
	await smoke_click(hud.order_buttons[1].get_global_rect().get_center())
	if state.order_choice != 1: failures.append("community card click")
	hud.close_modal()
	await get_tree().process_frame

	# 6. Direct mill nav click & flour production.
	await smoke_click(hud.nav_buttons[0].get_global_rect().get_center())
	if hud.modal_kind != "mill": failures.append("mill nav click")
	state.inventory[0] = 12
	hud.refresh()
	await smoke_click(hud.mill_buttons[1].get_global_rect().get_center())
	if state.mill_batch != 3: failures.append("mill start UI")
	for _i in range(10): state.tick(5)
	hud.refresh()
	if state.flour < 3 or hud.mill_buttons[0].disabled: failures.append("live mill completion UI")
	hud.show_modal("orders")
	await get_tree().process_frame
	await smoke_click(hud.delivery_button.get_global_rect().get_center())
	if state.bakery_stage != 2: failures.append("bakery order progression")

	# 7. Heatmap overlay, statistics bridge safety, and fishing economy reward.
	on_action("heatmap_overlay", 0)
	if not hud.board.heatmap_overlay: failures.append("heatmap overlay toggle")
	await smoke_click(hud.nav_buttons[2].get_global_rect().get_center())
	if hud.modal_kind != "statistics": failures.append("heatmap navigation click")
	state.statistics = KeyStatistics.new()
	consume_bridge_counts({"session": "test-a", "key_counts": {"0": 250, "12": 10}, "day_keys": {KeyStatistics.today(): {"0": 250, "12": 10}}})
	if state.statistics.lifetime.get("0", 0) != 250: failures.append("uncapped first bridge batch")
	consume_bridge_counts({"session": "test-a", "key_counts": {"0": 200, "12": 9}, "day_keys": {KeyStatistics.today(): {"0": 200, "12": 9}}})
	consume_bridge_counts({"session": "test-a", "key_counts": {"0": 251, "12": 10}, "day_keys": {KeyStatistics.today(): {"0": 251, "12": 10}}})
	if state.statistics.lifetime.get("0", 0) != 251: failures.append("replayed/stale bridge batches ignored")
	state.plots[0].crop = 0
	state.plots[0].growth = 1.0
	hud.board.harvests.erase(0)
	var before_batch := state.total_harvests
	consume_bridge_counts({"session":"harvest-space", "key_counts":{"12":1, "49":1}})
	if state.total_harvests != before_batch + 1 or not hud.board.harvests.has(0) or state.space_pulse <= 0:
		failures.append("harvest and irrigation feedback in the same bridge batch")
	hud.close_modal()
	await get_tree().process_frame

	await smoke_click(hud.nav_buttons[1].get_global_rect().get_center())
	if hud.modal_kind != "pond": failures.append("pond navigation click")
	await smoke_fishing(failures)
	await smoke_post(failures)
	await smoke_welcome(failures)

	# 8. Atomic save + backup recovery.
	var temp_dir: String = OS.get_environment("TMPDIR")
	if temp_dir.is_empty(): temp_dir = "/tmp"
	save_path = temp_dir.path_join("valley-save-check-%d.json" % OS.get_process_id())
	demo = false
	state.coins = 101
	save_game()
	state.coins = 202
	save_game()
	var broken = FileAccess.open(save_path, FileAccess.WRITE)
	broken.store_string("broken JSON")
	broken.close()
	load_save()
	if state.coins != 101: failures.append("backup recovery")
	for suffix in ["", ".bak", ".corrupt", ".tmp"]:
		if FileAccess.file_exists(save_path + suffix): DirAccess.remove_absolute(save_path + suffix)
	demo = true

	# 9. BGM crossfade & mute.
	var master_mute = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	music.silent = false
	state.music_enabled = true
	music.step(1.6, "day")
	var old_voice = music.active
	if not music.players[old_voice].playing: failures.append("BGM fade in")
	music.step(0.2, "night")
	if music.active == old_voice: failures.append("day/night crossfade")
	state.music_enabled = false
	music.step(2.0, "pond")
	if music.players[0].playing or music.players[1].playing: failures.append("BGM mute stops both voices")
	music.silent = true
	music.shutdown()
	await get_tree().create_timer(0.2).timeout
	AudioServer.set_bus_mute(0, master_mute)

	if failures.is_empty():
		print("SCENE SMOKE PASSED: first harvest by click and key, single-view companion, typing auto-harvest/replant, plant_all, immediate coin bounty, fishing journal, reel, reward and return, heatmap overlay, bridge safety, daily mail, bells, souvenirs, atomic save + backup recovery, BGM")
	else:
		push_error(str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)

func smoke_fishing(failures: Array[String]) -> void:
	var page = hud.pages.pond
	var fish: FishingState = state.fishing
	var balance := state.coins
	var keys := state.total_keys
	await smoke_click(page.book.get_global_rect().get_center())
	await smoke_key(KEY_SPACE, true)
	await smoke_key(KEY_SPACE, false)
	if not page.journal.visible or fish.phase != "idle": failures.append("handbook blocks casting")
	await smoke_key(KEY_ESCAPE, true)
	await smoke_key(KEY_ESCAPE, false)
	if hud.modal_kind != "pond" or page.journal.visible: failures.append("escape returns to water")
	await smoke_click(page.book.get_global_rect().get_center())
	await smoke_click(page.cards[11].get_global_rect().get_center())
	await smoke_click(page.destination.get_global_rect().get_center())
	if fish.spot != 2 or not night or page.journal.visible: failures.append("handbook travel to moonlit mill")
	await smoke_click(Vector2(804, 560))
	if fish.phase != "waiting" or fish.at_school() or not fish.aim.is_equal_approx(Vector2(804,560) / Vector2(1440,900)):
		failures.append("clicked cast point")
	var pause_time := fish.time_left
	hud.close_modal()
	await get_tree().process_frame
	if fish.time_left != pause_time: failures.append("pause on return to board")
	hud.show_modal("pond")
	page = hud.pages.pond
	fish.tick(4, true)
	await get_tree().process_frame
	await smoke_key(KEY_SPACE, true)
	if fish.phase != "reeling" or not fish.holding: failures.append("space hooks fish")
	for i in 160:
		if fish.phase != "reeling": break
		if fish.holding and fish.tension > .73: await smoke_key(KEY_SPACE, false)
		elif not fish.holding and fish.tension < .35: await smoke_key(KEY_SPACE, true)
		fish.tick(.1, true)
	await smoke_key(KEY_SPACE, false)
	await get_tree().process_frame
	var reward := state.coins - balance
	if reward <= 0 or fish.last_catch.get("coins",0) != reward or page.earnings != reward or page.haul != 1 or not page.catch_panel.visible:
		failures.append("single fishing reward, wallet and card agree")
	if not page.catch_reward.text.contains("+%d 金币" % reward): failures.append("catch amount text")
	await smoke_click(page.book.get_global_rect().get_center())
	await smoke_key(KEY_ESCAPE, true)
	await smoke_key(KEY_ESCAPE, false)
	await smoke_key(KEY_ESCAPE, true)
	await smoke_key(KEY_ESCAPE, false)
	if state.total_keys != keys or hud.modal_kind != "" or not hud.toast_label.text.contains("+%d 金币" % reward):
		failures.append("return receipt and fishing input isolation")
	hud.show_modal("pond")
	await smoke_key(KEY_SPACE, true)
	await smoke_key(KEY_SPACE, false)
	if not fish.at_school() or fish.phase != "waiting" or state.coins != balance + reward:
		failures.append("space aims at golden ripple without duplicate payout")
	hud.close_modal()

func smoke_post(failures: Array[String]) -> void:
	# 明天的邮局只存在于隔离试玩里。日期不影响真实存档或系统时间。
	var post := state.post
	post.advance_to(KeyStatistics.date_before(post.day, -1))
	post.unread = -1
	var old := KeyStatistics.date_before(post.day,1)
	state.plots[0].crop = 0
	state.plots[0].growth = 1.0
	var midnight := {"session":"midnight", "key_counts":{"12":120}, "day_keys":{old:{"12":118},post.day:{"12":2}}}
	consume_bridge_counts(midnight)
	consume_bridge_counts(midnight)
	if post.keys != 2 or post.harvests > 1 or post.delivered_today(): failures.append("late key batch credited to correct date")
	await smoke_click(hud.post_button.get_global_rect().get_center())
	if hud.modal_kind != "post":
		failures.append("open post office from farm")
		return
	var page = hud.post_page
	await smoke_click(page.routes[2].get_global_rect().get_center())
	if post.route != 2: failures.append("choose today's delivery")
	var count := state.total_keys
	var wallet := post.leaves
	var total := post.total()
	await smoke_click(page.tasks[1].get_global_rect().get_center())
	if hud.modal_kind != "bells":
		failures.append("start daily melody")
		return
	var bells = hud.bells
	await smoke_click(bells.field.get_global_position()+bells.rect(bells.keys[0]).get_center())
	if bells.progress != 1: failures.append("mouse note")
	var wrong := KeyboardFarm.LETTERS.unicode_at(bells.keys[0])
	await smoke_key(wrong,true)
	await smoke_key(wrong,false)
	if bells.misses != 1 or bells.progress != 1: failures.append("miss keeps place")
	for i in range(1,ValleyPost.NOTES):
		var code := KeyboardFarm.LETTERS.unicode_at(bells.keys[i])
		await smoke_key(code,true)
		await smoke_key(code,false)
	if state.total_keys != count or post.leaves != wallet+1 or post.unread != 12 or post.best_ms < 1000 or post.total() != total+1:
		failures.append("melody reward, miss penalty and input isolation")
	await smoke_key(KEY_ESCAPE,true)
	await smoke_key(KEY_ESCAPE,false)
	if hud.modal_kind != "post" or post.unread != -1:
		failures.append("unseal on return")
		return
	page = hud.post_page
	await smoke_click(page.routes[3].get_global_rect().get_center())
	if post.tomorrow != 3 or post.route != 2: failures.append("route for tomorrow")
	await smoke_click(page.tabs[1].get_global_rect().get_center())
	if page.tab != 1 or page.selection != 12: failures.append("collection open on received card")
	await smoke_click(page.tabs[2].get_global_rect().get_center())
	if page.tab != 2 or page.items.size() != 12:
		failures.append("courtyard grid")
		return
	await smoke_click(page.items[6].get_global_rect().get_center())
	await smoke_click(page.place.get_global_rect().get_center())
	if hud.modal_kind != "" or post.placed != 6 or post.leaves != wallet+1: failures.append("switch free gift")
	hud.show_modal("post")
	await get_tree().process_frame
	# 原来的鱼竿还在水里时保留它，空闲后可一键前往当日的目标水域。
	await smoke_click(hud.post_page.tasks[2].get_global_rect().get_center())
	if hud.modal_kind != "pond" or state.fishing.spot != 2 or not state.fishing.busy(): failures.append("resume outstanding cast")
	state.fishing.miss("test")
	hud.close_modal()
	hud.show_modal("post")
	await get_tree().process_frame
	await smoke_click(hud.post_page.tasks[2].get_global_rect().get_center())
	if hud.modal_kind != "pond" or state.fishing.spot != post.spot() or night != post.night():
		failures.append("daily fishing shortcut")
		return
	await smoke_key(KEY_SPACE,true)
	await smoke_key(KEY_SPACE,false)
	state.fishing.tick(4,true)
	await get_tree().process_frame
	await smoke_key(KEY_SPACE,true)
	state.fishing.progress = 1
	state.fishing.land()
	await smoke_key(KEY_SPACE,false)
	await get_tree().process_frame
	if not state.fishing.last_catch.get("post",false) or not post.catch_done or post.leaves != wallet+2 or post.total() != total+1:
		failures.append("daily fish pays one additional leaf and no second card")
	hud.close_modal()
	post.plan(2)
	for i in 5:
		post.advance_to(KeyStatistics.date_before(post.day,-1))
		post.work(200,0)
	await get_tree().process_frame
	state.inventory[2] = 10
	await smoke_click(hud.board.GUEST_RECT.get_center())
	if hud.modal_kind != "post" or hud.post_page.tab != 3 or hud.post_page.treats.size() != 3:
		failures.append("click visitor near canal")
		return
	await smoke_click(hud.post_page.treats[2].get_global_rect().get_center())
	if post.bonds[2] != 2 or state.inventory[2] != 9 or not hud.post_page.treats.is_empty():
		failures.append("guest receives favorite once")
	hud.close_modal()

func smoke_welcome(failures: Array[String]) -> void:
	state.care_mode = false
	for i in 2:
		state.plots[i].crop = 0
		state.plots[i].growth = 1.0
	var keys := state.total_keys
	var harvests := state.total_harvests
	state.help_seen = false
	hud.show_modal("help")
	await get_tree().process_frame
	await get_tree().process_frame
	if hud.dashboard.visible or hud.welcome_keys.size() != 2:
		failures.append("welcome hides dashboard and shows two ripe fields")
		return
	await smoke_click(hud.welcome_keys[0].get_global_rect().get_center())
	if not state.help_seen or hud.modal_kind != "" or not hud.dashboard.visible or state.total_keys != keys or state.total_harvests != harvests+1 or state.plots[0].crop != -1:
		failures.append("welcome click harvests Q only once and returns to farm")

	state.help_seen = false
	hud.show_modal("help")
	await smoke_key(KEY_W,true)
	await smoke_key(KEY_W,false)
	if not state.help_seen or hud.modal_kind != "" or state.total_keys != keys+1 or state.total_harvests != harvests+2 or state.plots[1].crop != 0 or state.ripe(1):
		failures.append("welcome keyboard harvests W once and replants")

	state.help_seen = false
	hud.show_modal("help")
	await smoke_key(KEY_ESCAPE,true)
	await smoke_key(KEY_ESCAPE,false)
	hud.show_modal("help")
	if not state.help_seen or not hud.welcome_keys.is_empty() or state.total_harvests != harvests+2:
		failures.append("skip switches to reference help without another harvest")
	hud.close_modal()

func smoke_click(position_: Vector2) -> void:
	var motion = InputEventMouseMotion.new()
	motion.position = position_
	get_viewport().push_input(motion, true)
	for pressed in [true, false]:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = position_
		get_viewport().push_input(event, true)
	await get_tree().process_frame

func smoke_key(code: int, pressed: bool) -> void:
	var event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	get_viewport().push_input(event, true)
	await get_tree().process_frame

func parse_json(text_: String) -> Variant:
	var json = JSON.new()
	return json.data if json.parse(text_) == OK else null

func release_fishing_input() -> void:
	fish_hold_sources.clear()
	state.fishing.holding = false
