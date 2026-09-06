extends SceneTree
## Deterministic visual review of the real game; never reads or writes player progress.
var scene
var elapsed: float = 0.0

func _initialize() -> void:
	if "--demo" not in OS.get_cmdline_user_args():
		push_error("Motion preview requires -- --demo --showcase")
		quit(1)
		return
	call_deferred("setup")

func setup() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.state.sound = false
	scene.state.music_enabled = false
	scene.camera_focus = Vector3(0,0,0)
	scene.zoom = 17.8
	scene.position_camera()
	scene.people.player.position = Vector3(-0.5,0.04,6.2)
	scene.state.mill_batch = 3
	scene.state.mill_remaining = 45
	scene.hud.toast_time = 0
	scene.hud.toast_panel.visible = false

func _process(delta: float) -> bool:
	if scene == null or scene.people == null: return false
	elapsed += delta
	var cycle: float = fmod(elapsed,7.0)
	var direction = Vector2.RIGHT if cycle < 1.3 else Vector2.LEFT if cycle >= 1.7 and cycle < 4.3 else Vector2.RIGHT if cycle >= 4.7 and cycle < 6.0 else Vector2.ZERO
	scene.people.step(delta,direction,scene.camera,false)
	return false
