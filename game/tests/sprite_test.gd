extends SceneTree
const Sprite = preload("res://scripts/farmer_sprite.gd")
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label_: String) -> void:
	if not ok: failures.append(label_)
func run() -> void:
	for worker in [false,true]:
		var actor = Sprite.new(); root.add_child(actor); actor.setup(worker)
		check(actor.appearance.mesh is QuadMesh,"actor is a flat sprite")
		for direction in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
			actor.step(.2,direction*2.2)
			var expected: int = [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT].find(direction)
			check(actor.facing == expected,"world movement selects correct facing")
			for _frame in 4:
				actor.step(.13,direction*2.2)
				var frame: Vector4 = actor.paint.get_shader_parameter("frame")
				check(frame.x >= 0 and frame.y >= 0 and frame.x+frame.z <= 1 and frame.y+frame.w <= 1,"atlas window is bounded")
		var phase: float = actor.phase
		actor.step(.3,Vector3.ZERO)
		check(actor.phase == phase and actor.frame_index%4 == 1,"idle keeps direction and stops stride")
		actor.step(.3,Vector3.ZERO,.3,Vector3.LEFT)
		check(actor.facing == 2 and actor.harvest_pose > .5,"pickup faces field and bends sprite")
		actor.step(.5,Vector3.ZERO)
		check(is_zero_approx(actor.harvest_pose),"interrupted work returns to idle")
		actor.queue_free()
	await process_frame
	if failures.is_empty():
		print("SPRITE TEST: flat characters, four directions, bounded frames, idle stride and harvest recovery passed")
		quit()
	else:
		for failure in failures: push_error(failure)
		quit(1)
