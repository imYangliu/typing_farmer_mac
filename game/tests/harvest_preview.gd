extends SceneTree
## Close-up of the real worker job and harvest transaction. Always isolated demo data.
var scene
var time: float = 0
var snapshot: String = ""
var shot: bool = false
func _initialize() -> void:
	if "--demo" not in OS.get_cmdline_user_args():
		push_error("Harvest preview requires -- --demo")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--preview-image="): snapshot = arg.trim_prefix("--preview-image=")
	call_deferred("setup")
func setup() -> void:
	root.size = Vector2i(1280,800)
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.state.sound = false
	scene.state.music_enabled = false
	scene.hud.visible = false
	scene.people.player.visible = false
	for i in scene.state.plot_count():
		scene.state.plots[i].crop = -1
		scene.state.plots[i].growth = 0.0
	for i in [15,16,17]:
		scene.state.plots[i].crop = i-15
		scene.state.plots[i].growth = 1.0
		scene.world.refresh_plot(i,scene.state.plots[i],false)
	for i in scene.state.plot_count(): scene.world.refresh_plot(i,scene.state.plots[i],false)
	scene.state.workers[0].hired = true
	scene.state.workers[1].hired = false
	var target: Vector3 = scene.world.plot_position(15)
	scene.people.workers[0].position = target+Vector3(0,.04,.7)
	scene.people.workers[0].caption.visible = false
	var focus: Vector3 = target+Vector3(0,.72,.55)
	scene.camera.position = focus+Vector3(-3.0,2.3,-3.4)
	scene.camera.look_at(focus)
	scene.camera.size = 3.7
	# Slow motion permits pose review without slowing the actual game's 1.8-second action.
func _process(delta: float) -> bool:
	if scene == null: return false
	time += delta
	scene.people.step(delta*.65,Vector2.ZERO,scene.camera,true)
	if not snapshot.is_empty() and time > 1.8 and not shot:
		shot = true
		capture.call_deferred()
	return false
func capture() -> void:
	await process_frame
	root.get_texture().get_image().save_png(snapshot)
	quit()
