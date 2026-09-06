extends SceneTree
## Standalone film director: the shipped scene and all growth/harvest rules stay unchanged.
## Refuse to instantiate the scene without demo isolation, before its _ready can load a save.
var valley: Node3D
var frame: int = -1
var events: Array = []
var output_dir: String = ""
const KEYS = [0, 1, 2, 3]

func _initialize() -> void:
	if "--demo" not in OS.get_cmdline_user_args():
		push_error("Trailer capture requires --demo; no scene or save was opened.")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="): output_dir = arg.trim_prefix("--capture-dir=")
	seed(20260906)
	# Set the root size before MovieWriter initializes; CLI dimensions can be replaced by project overrides.
	root.size = Vector2i(1920,1080)
	root.content_scale_size = Vector2i(1920,1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	call_deferred("start_capture")

func start_capture() -> void:
	valley = load("res://main.tscn").instantiate()
	root.add_child(valley)
	current_scene = valley
	# Drive the same state and visuals at a fixed step; disable desktop focus throttling.
	valley.set_process(false)
	valley.set_physics_process(false)
	valley.set_process_input(false)
	valley.state.helper = false
	for worker in valley.state.workers: worker.active = false
	valley.state.music_enabled = false
	valley.state.show_keys = true
	valley.state.sound = true
	for i in KEYS:
		valley.state.plots[i] = {"crop":0,"growth":0.04,"flower_care":0.0,"watered_until":0.0,"care_after":0.0}
	valley.hud.toast_time = 0
	print("TRAILER: isolated demo, viewport ",root.content_scale_size)
	frame = 0

func _process(_delta: float) -> bool:
	if frame < 0: return false
	if frame >= 600:
		var f = FileAccess.open(output_dir.path_join("events.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify({"fps":60,"frames":600,"events":events,"harvests":valley.state.total_harvests},"  "))
		print("TRAILER COMPLETE: ",valley.state.total_harvests," harvests; bridge pid ",valley.bridge_pid)
		quit(0 if valley.state.total_harvests == 4 and valley.bridge_pid == -1 else 1)
		return false
	valley.state.tick(1.0/60.0)
	# Seven real rule inputs per beat compress repeated typing; the film labels this acceleration.
	if frame >= 42 and frame <= 294 and (frame-42)%9 == 0:
		var index: int = KEYS[((frame-42)/9 as int)%KEYS.size()]
		valley.state.typing(7,KeyboardFarm.MAC_CODES[index],false)
		valley.world.burst(valley.world.plot_position(index)+Vector3(0,0.7,0),Color("bade87"),2)
		events.append({"frame":frame,"kind":"key","label":KeyboardFarm.LABELS[index],"index":index})
	if frame >= 324 and frame <= 369 and (frame-324)%15 == 0:
		var index: int = KEYS[(frame-324)/15 as int]
		var result: Dictionary = valley.state.harvest(index)
		valley.feedback(index,result)
		events.append({"frame":frame,"kind":"harvest","index":index,"ok":result.get("ok",false)})
	# Replant through the existing action so the closing farm is already beginning another cycle.
	if frame == 390:
		valley.state.selected = 0
		for index in KEYS: valley.feedback(index,valley.state.plant(index))
	var pull: float = smoothstep(355.0,510.0,float(frame))
	valley.camera_focus = Vector3(-3.7,0,0.15).lerp(Vector3(-0.1,0,0.15),pull)
	valley.zoom = lerpf(7.1,13.7,pull)
	valley.position_camera()
	valley.world.animate(1.0/60.0,valley.state,-1)
	valley.hud.update(1.0/60.0,valley.camera,valley.world,-1)
	# Keep the game's own physical key labels, remove menu chrome only in this film instance.
	for child in valley.hud.root.get_children():
		if child is CanvasItem: child.visible = (child is Label and child in valley.hud.key_labels) or child == valley.hud.space_label
	frame += 1
	return false
