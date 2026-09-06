extends Node3D

const State = preload("res://scripts/farm_state.gd")
const World = preload("res://scripts/world.gd")
const People = preload("res://scripts/farm_people.gd")
const Music = preload("res://scripts/farm_music.gd")
var music: FarmMusic
var fish_hold_sources: Dictionary = {}
var previous_fish_phase: String = "idle"
var people: FarmPeople
var held_directions: Dictionary = {}
const HUD = preload("res://scripts/hud.gd")
var state = State.new()
var world: ValleyWorld
var hud: ValleyHUD
var camera: Camera3D
var hovered: int = -1
var dragging: bool = false
var camera_focus: Vector3 = Vector3(-0.1,0,1.0)
var zoom: float = 14.2
var ui_clock: float = 0
var save_clock: float = 0
var helper_clock: float = 0
var bridge_clock: float = 0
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
var previous_focus_sessions: int = 0
var previous_flour: int = 0
var last_pet: float = -100.0
var quitting: bool = false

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
		state.inventory = [8,5,0]
		state.help_seen = true
		for i in range(12):
			state.plots[i].crop = i%3
			state.plots[i].growth = 1.0 if i%4 < 2 else 0.35+i*0.035
	else:
		load_save()
	if showcase and demo:
		state.order_index = 3
		state.watermill = true
		state.expanded = true
		state.helper = true
		state.workers[0].hired = true
		state.workers[1].hired = true
		state.bakery_stage = 3
		state.flour = 2
		state.quality = [2,0,0]
		for i in range(KeyboardFarm.TOTAL_COUNT):
			state.plots[i].crop = (i/12) as int
			state.plots[i].growth = 0.55 if i%4 == 0 else 1.0
	if showcase and demo:
		for i in [3,14,22]:
			state.plots[i].crop = 3
			state.plots[i].growth = 1.0
	if showcase and demo:
		for day in range(7):
			for code in KeyboardFarm.MAC_CODES + [49,36,51,55,56,48]:
				state.statistics.record(code,12+((code*19+day*31)%110)*(7-day),KeyStatistics.date_before(KeyStatistics.today(),day))
		state.fishing.collection = [3,2,1,0,2,3,1,0,0,2,0,0]
		state.fishing.records = [9.2,22.8,45.2,0.0,32.0,16.4,40.3,0.0,0.0,12.1,0.0,0.0]
	if demo and starter:
		state = State.new()
		state.help_seen = true
	previous_flour = state.flour
	configure_rendering()
	get_viewport().size_changed.connect(configure_rendering)
	world = World.new()
	add_child(world)
	world.build()
	if evening: world.set_evening(true)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom
	camera.far = 140
	camera.near = 0.1
	add_child(camera)
	position_camera()
	camera.current = true
	hud = HUD.new()
	add_child(hud)
	hud.setup(state)
	if demo: hud.input_status = "试玩示例数据 · 不写入正式存档" if showcase else "试玩模式 · 不连接桌面键盘"
	hud.action.connect(on_action)
	hud.fishing_input_reset.connect(release_fishing_input)
	music = Music.new()
	add_child(music)
	music.setup(state,smoke or not snapshot_path.is_empty())
	hud.music = music
	people = People.new()
	add_child(people)
	people.setup(world,state)
	people.harvested.connect(feedback)
	hud.people = people
	var spawn: Vector3 = people.player.position
	if absf(spawn.x) > 7 or spawn.z < -5 or spawn.z > 10:
		camera_focus = Vector3(clampf(spawn.x,-3,8),0,clampf(spawn.z-1.5,-3,5))
		position_camera()
	for i in range(5):
		var player = AudioStreamPlayer.new()
		player.volume_db = -14
		add_child(player)
		voices.append(player)
	get_tree().auto_accept_quit = false
	previous_focus_sessions = state.focus_sessions
	if not demo:
		start_bridge()
	if not state.help_seen:
		hud.show_modal("help")
	else:
		hud.show_toast("欢迎回到溪谷。田地和阿麦都在等你。")
	if smoke:
		call_deferred("run_scene_smoke")
	elif not snapshot_path.is_empty():
		call_deferred("capture_snapshot")

func configure_rendering() -> void:
	# Pixel art comes from the assets, not a low-resolution full-scene buffer.
	# Render at native Retina resolution; MSAA smooths geometry without blurring textures.
	get_viewport().msaa_3d = Viewport.MSAA_2X
	get_viewport().scaling_3d_scale = 1.0

func position_camera() -> void:
	camera.position = camera_focus+Vector3(4,30,32)
	camera.look_at(camera_focus)
	camera.size = zoom

func _process(delta: float) -> void:
	if world == null or hud == null:
		return
	state.tick(delta)
	state.fishing.night = world.night
	var fishing_active: bool = hud.modal_kind == "pond" and (demo or smoke or DisplayServer.window_is_focused())
	if not fishing_active: fish_hold_sources.clear()
	state.fishing.holding = not fish_hold_sources.is_empty()
	state.fishing.tick(delta,fishing_active)
	if state.fishing.phase != previous_fish_phase:
		if state.fishing.phase == "bite": play("sfx_water",1.3)
		if state.fishing.phase == "result" and not state.fishing.last_catch.is_empty():
			play("sfx_harvest",1.1)
			save_game()
		previous_fish_phase = state.fishing.phase
		hud.pages.refresh()
	var music_scene: String = "pond" if hud.modal_kind == "pond" else "bakery" if hud.modal_kind in ["orders","mill"] else "night" if world.night else "day"
	music.step(delta,music_scene)
	if get_viewport().gui_get_hovered_control() != null:
		hovered = -1
		hud.prop_hint = ""
	world.animate(delta,state,hovered if hovered >= 0 else int(people.nearby.get("plot",-1)) if people != null else -1)
	hud.update(delta,camera,world,hovered)
	ui_clock += delta
	save_clock += delta
	helper_clock += delta
	bridge_clock += delta
	if ui_clock >= 0.25:
		ui_clock = 0
		hud.refresh()
		if state.flour > previous_flour:
			hud.show_toast("面粉磨好了 · +%d 袋，已收入背包" % (state.flour-previous_flour),5)
			world.floating_text(Vector3(7.6,1,-3),"面粉已入库")
			play("sfx_harvest")
		previous_flour = state.flour
		if state.focus_sessions > previous_focus_sessions:
			previous_focus_sessions = state.focus_sessions
			hud.show_toast("专注完成 · 送你 25 金币，起来活动一下吧。",7)
			play("sfx_harvest")
	if save_clock >= 5:
		save_clock = 0
		save_game()
	if bridge_clock >= 0.25:
		bridge_clock = 0
		poll_bridge()
	if state.helper and helper_clock >= 16:
		helper_clock = 0
		for i in range(state.plot_count()):
			if state.plots[i].crop >= 0 and state.plots[i].crop < 3 and state.plots[i].growth >= 1:
				var old_crop: int = int(state.plots[i].crop)
				var result = state.harvest(i,true)
				feedback(i,result)
				# The helper uses the same rules and pays the same seed cost as a player.
				var selected = state.selected
				state.selected = old_crop
				state.plant(i)
				state.selected = selected
				world.floating_text(world.dog.position,"阿麦帮你收好啦")
				break
	Engine.max_fps = 60 if DisplayServer.window_is_focused() else (2 if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED else 5)

func pick(screen: Vector2) -> Dictionary:
	var ray = PhysicsRayQueryParameters3D.create(camera.project_ray_origin(screen), camera.project_ray_origin(screen)+camera.project_ray_normal(screen)*120)
	ray.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_ray(ray)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		fish_hold_sources.erase("mouse")
	if event is InputEventKey and event.physical_keycode == KEY_SPACE:
		if not event.pressed: fish_hold_sources.erase("space")
		if hud != null and hud.modal_kind == "pond":
			if event.pressed and not event.echo: on_action("fish_down",1)
			state.fishing.holding = not fish_hold_sources.is_empty()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.physical_keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		if event.pressed and hud != null and hud.modal_kind == "" and not event.ctrl_pressed and not event.meta_pressed and not event.alt_pressed:
			held_directions[event.physical_keycode] = true
		else: held_directions.erase(event.physical_keycode)
		get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	if people == null or camera == null or hud == null: return
	var blocked: bool = hud.modal_kind != "" or (not smoke and not demo and not DisplayServer.window_is_focused())
	if blocked: held_directions.clear()
	var direction = Vector2(int(held_directions.has(KEY_RIGHT))-int(held_directions.has(KEY_LEFT)),int(held_directions.has(KEY_DOWN))-int(held_directions.has(KEY_UP))).limit_length()
	people.step(delta,direction,camera,blocked)
	# A soft follow starts only while walking. Mouse pan remains useful while standing still.
	if direction.length() > 0 and not blocked:
		var p: Vector3 = people.player.position
		var desired = Vector3(clampf(p.x,-3,8),0,clampf(p.z-1.5,-3,5))
		camera_focus = camera_focus.lerp(desired,1-exp(-delta*2.0))
		position_camera()

func interact_nearby() -> void:
	if people == null or hud.modal_kind != "": return
	var target = people.nearest_interaction()
	if target.has("plot"):
		# Enter is contextual; the mouse watering tool does not prevent keyboard harvesting.
		player_act(int(target.plot),true)
	elif target.has("action"): on_action(str(target.action),0)
	else: hud.show_toast("再靠近一点 · 农田、建筑、职工和阿麦都可以交互",2)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER]:
			interact_nearby()
			return
		if event.keycode == KEY_ESCAPE:
			hud.close_modal()
			return
		if hud.modal_kind != "":
			return
		if not event.ctrl_pressed and not event.meta_pressed and not event.alt_pressed:
			var code: int = KeyboardFarm.mac_for_local(event.physical_keycode)
			var target: int = state.typing(1,code) if code >= 0 else -1
			if target >= 0:
				world.burst(world.plot_position(target)+Vector3(0,0.7,0),Color("bade87"),2)
	if hud.modal_kind != "":
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom = maxf(12.5,zoom-1.0)
			position_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom = minf(37.0,zoom+1.0)
			position_camera()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = event.pressed
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var hit = pick(event.position)
			if hit:
				if hit.collider.has_meta("plot"):
					var index: int = int(hit.collider.get_meta("plot"))
					player_act(index)
				elif hit.collider.has_meta("dog"):
					pet()
				elif hit.collider.has_meta("action"):
					on_action(str(hit.collider.get_meta("action")),0)
	if event is InputEventMouseMotion:
		if dragging and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			var right = camera.global_transform.basis.x
			var forward = Vector3(right.z,0,-right.x)
			camera_focus -= right*event.relative.x*zoom/1440.0
			camera_focus -= forward*event.relative.y*zoom/1000.0
			camera_focus.x = clampf(camera_focus.x,-5.0,6.0)
			camera_focus.z = clampf(camera_focus.z,-5.0,6.0)
			position_camera()
		var hit = pick(event.position)
		hovered = int(hit.collider.get_meta("plot")) if hit and hit.collider.has_meta("plot") else -1
		hud.prop_hint = str(hit.collider.get_meta("hint","")) if hit else ""
		if hit: hud.prop_anchor = hit.collider.global_position+Vector3(0,0.8,0)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hit else Input.CURSOR_ARROW)

func player_act(index: int, ignore_care: bool = false) -> Dictionary:
	var care: bool = state.care_mode
	if ignore_care: state.care_mode = false
	var result: Dictionary = state.act(index)
	state.care_mode = care
	var target: Vector3 = world.plot_position(index)
	if result.get("ok",false) and people.player.position.distance_to(target) < 1.6:
		people.player.interact_toward(target)
	feedback(index,result)
	return result

func feedback(index: int, result: Dictionary) -> void:
	if not result.get("ok",false):
		if result.has("message"):
			hud.show_toast(result.message,2)
		return
	var pos = world.plot_position(index)+Vector3(0,0.6,0)
	match result.get("kind",""):
		"harvest":
			hud.harvest_feedback(camera.unproject_position(pos),int(result.crop))
			world.burst(pos,Color("f2ca68"),12)
			world.floating_text(pos,result.message)
			play("sfx_harvest",1.0+state.combo*0.04)
			if result.bonus > 0:
				hud.show_toast("连收 ×%d · 额外 +1 金币" % state.combo,1.8)
			elif state.order_ready():
				hud.show_toast("订单收成准备好了！诺拉正在等你。",4)
		"water":
			world.burst(pos,Color("97dbe0"),8)
			play("sfx_water")
		"plant":
			if not result.has("crop"): hud.show_toast(result.message)
			world.burst(pos,Color("aad084"),5)
			play("sfx_water",1.35)
	world.refresh_plot(index,state.plots[index],index>=state.plot_count())
	hud.refresh()
	save_game()

func play(name_: String, pitch: float = 1.0) -> void:
	if not state.sound or not snapshot_path.is_empty() or smoke:
		return
	var voice = voices[voice_cursor%voices.size()]
	voice_cursor += 1
	voice.stream = load("res://assets/audio/"+name_+".wav")
	voice.pitch_scale = pitch
	voice.play()

func pet() -> void:
	if state.elapsed-last_pet < 1:
		return
	last_pet = state.elapsed
	world.floating_text(world.dog.position,"♥ 阿麦很喜欢你",Color("f5c6a4"))
	world.burst(world.dog.position+Vector3(0,1,0),Color("efba9d"),6)
	play("sfx_pet")

func on_action(name_: String, value: int) -> void:
	match name_:
		"seed":
			if value < 0 or value > 3 or (value == 3 and not state.flowers_unlocked): return
			state.care_mode = false
			state.selected = value
			hud.show_toast("选好了%s，点一块空田播种吧。" % State.CROPS[value].name)
		"farm_view":
			hud.close_modal()
			camera_focus = Vector3(-0.1,0,1.0)
			zoom = 14.2
			position_camera()
		"idle":
			if not bridge_authorized:
				hud.show_modal("settings")
				hud.show_toast("先开启桌面键盘权限，工作时才能累计按键。",6)
			else:
				save_game()
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
		"overview":
			hud.close_modal()
			camera_focus = Vector3(0,0,0.2)
			zoom = 21.0
			position_camera()
		"travel":
			if value == 0: on_action("farm_view",0)
			elif value == 1:
				people.player.position = people.navigation.safe_spawn(Vector2(-4,-2.5))
				camera_focus = Vector3(-2,0,-1.0)
				zoom = 17.5
				position_camera()
				hud.show_modal("orders")
			elif value == 2: hud.show_modal("pond")
		"fish", "fish_down":
			if hud.modal_kind != "pond": return
			if state.fishing.phase == "bite": state.fishing.reel()
			elif state.fishing.phase in ["idle","result"]:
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
		"music_volume": state.music_volume = clampf(value/100.0,0,1)
		"orders":
			hud.show_modal("orders")
		"build", "inventory", "settings", "focus", "mill", "staff", "statistics", "atlas", "pond":
			hud.show_modal(name_)
		"hire":
			var result = state.hire_worker(value)
			hud.show_modal("staff")
			if result.ok: play("sfx_harvest")
		"worker_active", "worker_replant":
			state.toggle_worker(value,"active" if name_ == "worker_active" else "replant")
			hud.show_modal("staff")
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
			hud.show_toast("选择一块嫩苗照料 · 剩余 %d 次；每 120 次打字积攒 1 次" % state.care_charges,5)
		"harvest_all":
			for i in range(state.plot_count()):
				if state.plots[i].crop >= 0 and state.plots[i].crop < 3 and state.plots[i].growth >= 1:
					feedback(i,state.harvest(i))
		"deliver":
			var result = state.deliver()
			hud.close_modal()
			hud.show_toast(result.get("message",""),6)
			if result.ok:
				play("sfx_harvest")
				world.burst(Vector3(-4,1.2,-2.5),Color("efd295"),22)
				world.floating_text(Vector3(-4,0,-2.5),"谢谢你！")
		"watermill", "expanded", "helper":
			var result = state.upgrade(name_)
			hud.close_modal()
			if name_ == "watermill" and result.ok: hud.show_modal("mill")
			hud.show_toast(result.message,5)
			if result.ok:
				play("sfx_harvest")
				world.burst(Vector3(7,1,-3) if name_ == "watermill" else Vector3(0,0.5,3),Color("cfe49b"),24)
		"sell":
			var coins: int = state.sell_surplus()
			hud.close_modal()
			hud.show_toast("出售多余收成，获得 %d 金币。订单所需已留好。" % coins if coins > 0 else "这些收成刚好留给订单，再收获一些吧。",4)
			if coins > 0: play("sfx_harvest")
		"pet": pet()
		"keys": state.show_keys = not state.show_keys
		"time":
			if hud.modal_kind != "pond" or state.fishing.phase not in ["waiting","bite","reeling"]:
				world.set_evening(not world.night)
				state.fishing.night = world.night
		"sound":
			state.sound = not state.sound
			hud.show_modal("settings")
		"ontop":
			var top: bool = DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP,not top)
			hud.close_modal()
			hud.show_toast("已取消窗口置顶" if top else "农场已置顶")
		"permission": request_permission()
		"focus_toggle":
			if state.focus_remaining <= 0:
				state.focus_remaining = 1500
			state.focus_running = not state.focus_running
			hud.show_modal("focus")
		"focus_stop":
			state.focus_running = false
			state.focus_remaining = 0
			hud.show_modal("focus")
		"quit": quit_game()
	hud.refresh()
	save_game()

func load_save() -> void:
	var candidates = [save_path,save_path+".bak"]
	for path in candidates:
		if not FileAccess.file_exists(path):
			continue
		var file = FileAccess.open(path,FileAccess.READ)
		if file:
			var payload = parse_json(file.get_as_text())
			if payload is Dictionary and state.restore(payload):
				return

func save_game() -> void:
	if demo:
		return
	# Temp + backup + atomic rename protects the previous save during interrupted writes.
	var file = FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	if file == null:
		if not save_error_shown:
			hud.show_toast("暂时无法保存，请检查磁盘空间。",8)
			save_error_shown = true
		return
	file.store_string(JSON.stringify(state.to_dict()))
	file.flush()
	file.close()
	if FileAccess.file_exists(save_path):
		var primary = parse_json(FileAccess.get_file_as_string(save_path))
		var verifier = State.new()
		if primary is Dictionary and verifier.restore(primary, false):
			if DirAccess.copy_absolute(save_path,save_path+".bak") != OK:
				return
		else:
			# Never replace a known-good backup with a damaged primary after recovery.
			DirAccess.copy_absolute(save_path,save_path+".corrupt")
	var error = DirAccess.rename_absolute(save_path+".tmp",save_path)
	if error != OK and not save_error_shown:
		hud.show_toast("存档替换失败，上一份进度仍保留。",8)
		save_error_shown = true

func bridge_executable() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://native/ValleyInputBridge")
	return OS.get_executable_path().get_base_dir().path_join("ValleyInputBridge")

func start_bridge() -> void:
	if OS.get_name() != "macOS":
		return
	bridge_path = ProjectSettings.globalize_path("user://input-session-%d.json" % OS.get_process_id())
	bridge_command = bridge_path+".command"
	var exe = bridge_executable()
	if not FileAccess.file_exists(exe):
		hud.input_status = "桌面桥接未安装 · 仍可在游戏内打字"
		return
	bridge_pid = OS.create_process(exe,["--output",bridge_path,"--parent",str(OS.get_process_id())])

func poll_bridge() -> void:
	if demo or bridge_path.is_empty() or not FileAccess.file_exists(bridge_path):
		return
	var text_ = FileAccess.get_file_as_string(bridge_path)
	var data = parse_json(text_)
	if not data is Dictionary:
		return
	consume_bridge_counts(data)
	bridge_authorized = bool(data.get("authorized",false)) and bool(data.get("listening",false))
	hud.input_status = "桌面陪伴已连接 · 物理键位已映射" if bridge_authorized else "桌面键盘未连接 · 游戏内打字仍可生长"
	if bool(data.get("paused",false)):
		hud.input_status = "桌面陪伴已暂停 · 可从菜单栏恢复"
	if is_instance_valid(hud.settings_status):
		hud.settings_status.text = hud.input_status
	var menu_seq: int = int(data.get("menu_seq",0))
	if menu_seq > bridge_menu_seq:
		bridge_menu_seq = menu_seq
		match data.get("menu_action",""):
			"show":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_move_to_foreground()
			"quit": quit_game()

func request_permission() -> void:
	if demo:
		hud.close_modal()
		hud.show_toast("试玩模式不连接全局键盘。正式启动后可开启。",5)
		return
	if bridge_pid <= 0 or not OS.is_process_running(bridge_pid):
		start_bridge()
	bridge_seq += 1
	var file = FileAccess.open(bridge_command,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"request":bridge_seq}))
		hud.close_modal()
		hud.show_toast("请在 macOS 的输入监控设置中允许溪谷农场。",6)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		held_directions.clear()
		fish_hold_sources.clear()
		state.fishing.holding = false
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

func quit_game() -> void:
	if quitting: return
	quitting = true
	set_process(false)
	set_physics_process(false)
	save_game()
	if music != null: music.shutdown()
	for voice in voices:
		voice.stop()
		voice.stream = null
	# Allow the audio mixer to release stopped stream playbacks before engine shutdown.
	await get_tree().create_timer(0.15).timeout
	if bridge_pid > 0 and OS.is_process_running(bridge_pid):
		OS.kill(bridge_pid)
	for path in [bridge_path,bridge_command]:
		if not path.is_empty() and FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	get_tree().quit()

func capture_snapshot() -> void:
	var fishing_capture: bool = snapshot_modal in ["pond-reeling","pond-catch"]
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
		if capture_kind == "pond-catch":
			state.fishing.progress = 1.0
			state.fishing.land()
	if snapshot_modal == "flowers":
		state.selected = 3
		state.plots[13].crop = -1
		hovered = 13
	await get_tree().process_frame
	if snapshot_modal in ["orders","build","inventory","focus","settings","help","mill","staff","statistics","atlas","pond"]:
		hud.show_modal(snapshot_modal)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	hud.toast_time = 0
	hud.toast_panel.visible = false
	await RenderingServer.frame_post_draw
	var image = get_viewport().get_texture().get_image()
	var error = image.save_png(snapshot_path)
	print("Snapshot: ",snapshot_path," ",image.get_size()," error=",error)
	get_tree().quit(0 if error == OK else 1)

func run_scene_smoke() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame
	var failures: Array[String] = []
	# Hit-test actual projected plot centers, not just state methods.
	for i in range(KeyboardFarm.TOTAL_COUNT):
		var hit = pick(camera.unproject_position(world.plot_position(i)+Vector3(0,0.3,0)))
		if not hit or int(hit.collider.get_meta("plot",-1)) != i:
			failures.append("plot ray %d" % i)
	on_action("watermill",0)
	if not state.watermill or state.coins != 75:
		failures.append("watermill transaction")
	on_action("harvest_all",0)
	if state.total_harvests < 4:
		failures.append("harvest effect integration")
	for kind in ["orders","build","inventory","settings","focus","help","mill","staff","statistics","atlas","pond"]:
		hud.show_modal(kind)
		await get_tree().process_frame
		if hud.modal_kind != kind: failures.append("modal " + kind)
		hud.close_modal()
	await get_tree().process_frame # Let the previous modal finish queue_free before routing input.
	await smoke_click(hud.seed_buttons[1].get_global_rect().get_center())
	if state.selected != 1: failures.append("seed icon click routing")
	await smoke_click(hud.inventory_button.get_global_rect().get_center())
	if hud.modal_kind != "inventory": failures.append("backpack icon click routing")
	var count_before: int = state.total_harvests
	await smoke_click(Vector2(340,580))
	if hud.modal_kind != "" or state.total_harvests != count_before: failures.append("modal shade consumes click")
	await smoke_click(hud.quest_button.get_global_rect().get_center())
	if hud.modal_kind != "orders": failures.append("letter icon click routing")
	hud.close_modal()
	await get_tree().process_frame
	for action_name in ["inventory","build"]:
		var point: Vector3 = world.landscape.prop_targets[action_name]
		var screen: Vector2 = camera.unproject_position(point)
		var hit = pick(screen)
		if not hit or str(hit.collider.get_meta("action","")) != action_name:
			failures.append("prop ray " + action_name)
		await smoke_click(screen)
		if hud.modal_kind != action_name: failures.append("prop action " + action_name)
		hud.close_modal()
		await get_tree().process_frame
	state.plots[2].crop = 0
	state.plots[2].growth = 0.3
	state.plots[2].care_after = 0.0
	state.care_charges = 3
	var keys_before: int = state.total_keys
	await smoke_click(camera.unproject_position(world.landscape.prop_targets["water_all"]))
	if not state.care_mode or state.care_charges != 3: failures.append("well selects targeted care without spending")
	await smoke_click(camera.unproject_position(world.plot_position(2)))
	if state.plots[2].watered_until <= state.elapsed or state.total_keys != keys_before or state.care_charges != 2:
		failures.append("targeted care transaction")
	await smoke_click(camera.unproject_position(world.plot_position(2)))
	if state.care_charges != 2: failures.append("care cooldown spends once")
	state.care_mode = false
	hud.show_modal("orders")
	await get_tree().process_frame
	await smoke_click(hud.order_buttons[0].get_global_rect().get_center())
	if state.order_choice != 0: failures.append("market card click")
	await smoke_click(hud.order_buttons[1].get_global_rect().get_center())
	if state.order_choice != 1 or hud.modal_kind != "orders": failures.append("order choice UI")
	hud.close_modal()
	await get_tree().process_frame
	await smoke_click(camera.unproject_position(world.landscape.prop_targets["mill"]))
	if hud.modal_kind != "mill": failures.append("mill world interaction")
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
	world.animate(0.1,state,-1)
	if state.bakery_stage != 2 or not world.landscape.bread_display.visible or not world.landscape.customer.visible:
		failures.append("bakery world progression")
	state.selected = 3
	state.plots[13].crop = -1
	world.animate(0.1,state,13)
	if not world.flower_rims[12].visible or world.flower_rims[0].visible: failures.append("flower placement preview")
	await run_people_smoke(failures)
	await run_pages_smoke(failures)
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
	save_game()
	var backup = parse_json(FileAccess.get_file_as_string(save_path+".bak"))
	if not backup is Dictionary or int(backup.get("coins",0)) != 101:
		failures.append("preserve good backup after recovery")
	for suffix in ["", ".bak", ".corrupt", ".tmp"]:
		if FileAccess.file_exists(save_path+suffix): DirAccess.remove_absolute(save_path+suffix)
	demo = true
	if failures.is_empty():
		print("SCENE SMOKE PASSED: 36 ray casts, harvest, watermill, 11 modal surfaces, HUD icon clicks + modal click isolation, farm props, targeted care, order choice, flour processing and visible bakery progression, atomic save + backup recovery")
	else:
		push_error(str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)

func smoke_click(position_: Vector2) -> void:
	var motion = InputEventMouseMotion.new()
	motion.position = position_
	get_viewport().push_input(motion,true)
	for pressed in [true,false]:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position_
		get_viewport().push_input(event,true)
		await get_tree().process_frame

func parse_json(text_: String) -> Variant:
	var json = JSON.new()
	return json.data if json.parse(text_) == OK else null

func smoke_key(code: int, pressed: bool) -> void:
	var event = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	get_viewport().push_input(event,true)
	await get_tree().physics_frame

func physics_frames(count: int) -> void:
	for _frame in range(count): await get_tree().physics_frame

func run_people_smoke(failures: Array[String]) -> void:
	hud.close_modal()
	await get_tree().process_frame
	state.helper = false
	state.care_mode = false
	var keys_before: int = state.total_keys
	people.player.position = Vector3(0,0.04,6.8)
	var start: Vector3 = people.player.position
	await smoke_key(KEY_RIGHT,true)
	await physics_frames(24)
	await smoke_key(KEY_RIGHT,false)
	var moved: float = people.player.position.distance_to(start)
	if moved < 0.7: failures.append("arrow key actually moves player")
	var stopped: Vector3 = people.player.position
	await physics_frames(6)
	if people.player.position.distance_to(stopped) > 0.02: failures.append("key release stops player")
	var resting_phase: float = people.player.phase
	await physics_frames(6)
	if not is_equal_approx(people.player.phase,resting_phase): failures.append("idle animation has no sliding stride")
	people.player.position = start
	await smoke_key(KEY_RIGHT,true)
	await smoke_key(KEY_DOWN,true)
	await physics_frames(22)
	await smoke_key(KEY_RIGHT,false)
	await smoke_key(KEY_DOWN,false)
	if people.player.position.distance_to(start) > moved*1.15: failures.append("diagonal speed normalization")
	hud.show_modal("inventory")
	stopped = people.player.position
	await smoke_key(KEY_UP,true)
	await physics_frames(10)
	if people.player.position.distance_to(stopped) > 0.02: failures.append("modal blocks player movement")
	hud.close_modal()
	await physics_frames(3)
	if people.player.position.distance_to(stopped) > 0.02: failures.append("no stuck held movement after modal")
	await smoke_key(KEY_UP,false)
	await smoke_key(KEY_LEFT,true)
	_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await physics_frames(2)
	if not held_directions.is_empty(): failures.append("focus loss clears movement")
	await smoke_key(KEY_LEFT,false)
	people.player.position = Vector3(-5.8,0.04,-2.4)
	await smoke_key(KEY_UP,true)
	await physics_frames(55)
	await smoke_key(KEY_UP,false)
	if people.player.position.z < -3.25: failures.append("building physical collision")
	var nav = people.navigation
	var river_x: float = world.landscape.creek_center(0)
	people.player.position = Vector3(river_x-1.5,0.04,0)
	await smoke_key(KEY_RIGHT,true)
	await physics_frames(50)
	await smoke_key(KEY_RIGHT,false)
	if people.player.position.x >= river_x: failures.append("cannot walk across unbridged river")
	for i in range(KeyboardFarm.TOTAL_COUNT):
		var goal: Vector3 = world.plot_position(i)
		var route = nav.path(Vector3(-2.8,0,-3.5),goal+Vector3(0,0,0.4))
		if route.is_empty() or route[-1].distance_to(Vector2(goal.x,goal.z)) > 0.85: failures.append("reachable worker plot %d" % i)
	var bridge_x: float = world.landscape.creek_center(3.6)
	var path = nav.path(Vector3(bridge_x-2.6,0,3.6),Vector3(bridge_x+2.6,0,3.6))
	if path.is_empty(): failures.append("bridge has traversable route")
	for point in path:
		if absf(point.x-bridge_x) < 1.0 and absf(point.y-3.6) > 0.6: failures.append("river route stays on bridge")
	people.player.position = Vector3(-3.5,0.04,7.5)
	await smoke_key(KEY_ENTER,true)
	await smoke_key(KEY_ENTER,false)
	if hud.modal_kind != "staff": failures.append("Enter opens nearby recruitment board")
	state.coins = 240
	hud.refresh()
	await get_tree().process_frame
	await smoke_click(hud.hire_buttons[0].get_global_rect().get_center())
	await smoke_click(hud.hire_buttons[1].get_global_rect().get_center())
	if state.coins != 0 or not state.workers[0].hired or not state.workers[1].hired: failures.append("hire buttons transact once")
	hud.close_modal()
	await get_tree().process_frame
	for i in range(state.plot_count()):
		state.plots[i].crop = -1
		state.plots[i].growth = 0.0
	for i in [0,25]:
		state.plots[i].crop = 0
		state.plots[i].growth = 1.0
	state.plots[14].crop = 3
	state.plots[14].growth = 1.0
	for job in people.jobs:
		job.target = -1
		job.wait = 0.0
		job.work = 0.0
	var harvested_before: int = state.total_harvests
	await physics_frames(5)
	if people.jobs[0].target == people.jobs[1].target: failures.append("workers reserve different ripe fields")
	for _frame in range(850):
		await get_tree().physics_frame
		if state.total_harvests >= harvested_before+2: break
	if state.total_harvests != harvested_before+2 or state.workers[0].harvests != 1 or state.workers[1].harvests != 1:
		failures.append("workers physically reach and harvest their own targets: "+str(people.jobs))
	await physics_frames(100)
	if state.total_harvests != harvested_before+2: failures.append("deposit recovery never duplicates worker harvest reward")
	if state.plots[14].crop != 3: failures.append("workers preserve flower layout")
	state.toggle_worker(0,"active")
	state.toggle_worker(1,"active")
	people.player.position = world.plot_position(8)+Vector3(0,0.04,0.25)
	state.selected = 0
	await smoke_key(KEY_ENTER,true)
	await smoke_key(KEY_ENTER,false)
	if state.plots[8].crop != 0: failures.append("Enter plants nearby empty field")
	if state.total_keys != keys_before: failures.append("movement and interaction never inflate typing telemetry")
	print("PEOPLE SMOKE: arrow movement, key release, diagonal speed, modal/focus isolation, house/river collision, bridge path, Enter interaction, two hires and physical harvest")

func consume_bridge_counts(data: Dictionary) -> void:
	var session_ = data.get("session","")
	var keys = data.get("key_counts",{})
	var day_keys = data.get("day_keys",{})
	if not session_ is String or session_.is_empty() or not KeyStatistics.valid_counts(keys) or not day_keys is Dictionary or day_keys.size() > 31: return
	for date in day_keys:
		if not date is String or not KeyStatistics.valid_date(date) or not KeyStatistics.valid_counts(day_keys[date]): return
	if session_ != bridge_session:
		bridge_session = session_
		bridge_last_keys.clear()
		bridge_last_days.clear()
		bridge_last_count = 0
	# Monotonic high-water marks prevent replayed/stale files from duplicating statistics.
	# Growth is capped per poll; raw statistics are not, including after background stalls.
	var budget: int = 120
	for key in keys:
		var count: int = int(keys[key])
		var delta: int = maxi(0,count-int(bridge_last_keys.get(key,0)))
		if delta > 0:
			if day_keys.is_empty(): state.statistics.record(int(key),delta)
			var growth: int = mini(budget,delta)
			if growth > 0: state.typing(growth,int(key),false)
			budget -= growth
		bridge_last_keys[key] = maxi(count,int(bridge_last_keys.get(key,0)))
	for date in day_keys:
		if not bridge_last_days.has(date): bridge_last_days[date] = {}
		for key in day_keys[date]:
			var count: int = int(day_keys[date][key])
			var previous: int = int(bridge_last_days[date].get(key,0))
			state.statistics.record(int(key),maxi(0,count-previous),date)
			bridge_last_days[date][key] = maxi(count,previous)
	var dates = bridge_last_days.keys()
	dates.sort()
	while dates.size() > 31: bridge_last_days.erase(dates.pop_front())

func run_pages_smoke(failures: Array[String]) -> void:
	on_action("farm_view",0)
	await get_tree().process_frame
	var left = camera.unproject_position(world.plot_position(26))
	var right = camera.unproject_position(world.plot_position(35))
	if right.x-left.x < 700: failures.append("farm occupies majority of viewport width")
	await smoke_click(hud.nav_buttons[2].get_global_rect().get_center())
	if hud.modal_kind != "statistics": failures.append("heatmap navigation click")
	state.statistics = KeyStatistics.new()
	consume_bridge_counts({"session":"test-a","key_counts":{"0":250,"12":10},"day_keys":{KeyStatistics.today():{"0":250,"12":10}}})
	if state.statistics.lifetime.get("0",0) != 250: failures.append("uncapped first bridge batch")
	consume_bridge_counts({"session":"test-a","key_counts":{"0":250,"12":10},"day_keys":{KeyStatistics.today():{"0":250,"12":10}}})
	consume_bridge_counts({"session":"test-a","key_counts":{"0":200,"12":9},"day_keys":{KeyStatistics.today():{"0":200,"12":9}}})
	consume_bridge_counts({"session":"test-a","key_counts":{"0":251,"12":10},"day_keys":{KeyStatistics.today():{"0":251,"12":10}}})
	if state.statistics.lifetime.get("0",0) != 251: failures.append("replayed/stale bridge batches ignored")
	consume_bridge_counts({"session":"test-b","key_counts":{"0":2},"day_keys":{KeyStatistics.today():{"0":2}}})
	if state.statistics.lifetime.get("0",0) != 253: failures.append("new bridge session starts at zero")
	consume_bridge_counts({"session":"test-b","key_counts":{"0":"broken"}})
	if state.statistics.lifetime.get("0",0) != 253: failures.append("invalid bridge rejected")
	hud.refresh()
	if hud.pages.heatmap.counts.get("0",0) != 253: failures.append("live heatmap updates from bridge")
	await smoke_click(hud.pages.period_buttons[1].get_global_rect().get_center())
	if hud.pages.period != 1 or hud.modal_kind != "statistics": failures.append("weekly heatmap tab")
	var yesterday = KeyStatistics.date_before(KeyStatistics.today(),1)
	consume_bridge_counts({"session":"test-c","key_counts":{"49":5},"day_keys":{yesterday:{"49":3},KeyStatistics.today():{"49":2}}})
	if state.statistics.days.get(yesterday,{}).get("49",0) != 3 or state.statistics.days.get(KeyStatistics.today(),{}).get("49",0) != 2: failures.append("bridge preserves midnight day attribution")

	hud.close_modal()
	await get_tree().process_frame
	await smoke_click(hud.nav_buttons[1].get_global_rect().get_center())
	if hud.modal_kind != "atlas": failures.append("atlas navigation click")
	await smoke_click(hud.pages.travel_buttons[2].get_global_rect().get_center())
	if hud.modal_kind != "pond": failures.append("travel to playable creek")
	var keys_before = state.total_keys
	var position_before = people.player.position
	smoke_key(KEY_RIGHT,true)
	await physics_frames(8)
	smoke_key(KEY_RIGHT,false)
	if people.player.position.distance_to(position_before) > 0.05: failures.append("pond isolates movement")
	await smoke_click(hud.pages.spot_buttons[2].get_global_rect().get_center())
	if state.fishing.spot != 2: failures.append("fishing spot button")
	var surface = hud.pages.fish_view.get_global_rect()
	await smoke_click(surface.position+surface.size*Vector2(0.72,0.48))
	if state.fishing.phase != "waiting" or state.fishing.aim.distance_to(Vector2(0.72,0.48)) > 0.02: failures.append("water click sets casting position")
	state.fishing.tick(4,true)
	var count_before_fish: int = state.fishing.collection.reduce(func(a,b): return a+b,0)
	smoke_key(KEY_SPACE,true)
	await physics_frames(6)
	if state.fishing.phase != "reeling" or not state.fishing.holding: failures.append("space hold starts tug")
	var pressure = state.fishing.tension
	smoke_key(KEY_SPACE,false)
	await physics_frames(12)
	if state.fishing.holding or state.fishing.tension >= pressure: failures.append("space release relieves tension")
	for i in range(1200):
		if state.fishing.phase != "reeling": break
		if state.fishing.tension < 0.35 and not fish_hold_sources.has("space"): smoke_key(KEY_SPACE,true)
		if state.fishing.tension > 0.65 and fish_hold_sources.has("space"): smoke_key(KEY_SPACE,false)
		await get_tree().physics_frame
	smoke_key(KEY_SPACE,false)
	if state.fishing.phase != "result" or state.fishing.collection.reduce(func(a,b): return a+b,0) != count_before_fish+1: failures.append("interactive tension cycle lands one fish")
	await smoke_click(hud.pages.fish_cards[6].get_global_rect().get_center())
	if hud.pages.selected_fish != 6: failures.append("illustrated collection cards select details")
	if state.total_keys != keys_before: failures.append("fishing/movement excluded from typing")
	var before_collection = state.fishing.collection.duplicate()
	on_action("fish",0)
	var waiting = state.fishing.time_left
	on_action("atlas",0)
	await physics_frames(8)
	if state.fishing.time_left != waiting or state.fishing.collection != before_collection: failures.append("leaving creek pauses minigame")
	await smoke_click(hud.pages.travel_buttons[1].get_global_rect().get_center())
	if hud.modal_kind != "orders": failures.append("bakery destination opens real orders")
	on_action("farm_view",0)
	await get_tree().process_frame
	people.player.position = people.navigation.safe_spawn(Vector2(8.8,5.8))
	interact_nearby()
	if hud.modal_kind != "pond": failures.append("physical fishing stool Enter interaction")
	hud.close_modal()
	var master_mute = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0,true)
	music.silent = false
	state.music_enabled = true
	music.step(1.6,"day")
	var old_voice = music.active
	if not music.players[old_voice].playing or not is_equal_approx(music.gains[old_voice],1.0): failures.append("BGM fade in")
	music.step(0.1,"day")
	if music.active != old_voice: failures.append("same scene music not restarted")
	music.step(0.2,"night")
	if music.active == old_voice or music.gains[old_voice] <= 0 or music.gains[music.active] <= 0: failures.append("day/night crossfade")
	music.step(2.0,"night")
	if music.players[old_voice].playing: failures.append("faded track released")
	for context in ["pond","bakery"]:
		music.step(2.0,context)
		if music.current_path != "res://assets/audio/music/"+context+".mp3" or not music.players[music.active].playing: failures.append(context+" scene music")
	if music.track_for("missing-a") != music.track_for("missing-b"): failures.append("missing scene fallback")
	state.music_enabled = false
	music.step(2.0,"pond")
	if music.players[0].playing or music.players[1].playing: failures.append("BGM mute stops both voices")
	music.silent = true
	music.shutdown()
	await get_tree().create_timer(0.25).timeout
	AudioServer.set_bus_mute(0,master_mute)
	print("PAGES SMOKE: enlarged farm, heatmap periods, lossless/replay-safe bridge, map travel, water casting, held Space/release tension, illustrated collection, modal input isolation, physical creek interaction and BGM crossfade/mute")

func release_fishing_input() -> void:
	fish_hold_sources.clear()
	state.fishing.holding = false
