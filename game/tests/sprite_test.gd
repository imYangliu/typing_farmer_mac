extends SceneTree
const PostArt = preload("res://scripts/post_art.gd")
const Journal = preload("res://scripts/storybook_ui.gd")
const Sprite = preload("res://scripts/farmer_sprite.gd")
const Motion = preload("res://scripts/storybook_motion.gd")
const Board = preload("res://scripts/storybook_farm.gd")
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label_: String) -> void:
	if not ok: failures.append(label_)

func check_sheet(sheet: Texture2D, cols: int, rows: int, cell: int) -> void:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(sheet.resource_path)) != OK or image.get_size() != Vector2i(cols, rows) * cell:
		failures.append("incorrect animation sheet dimensions " + sheet.resource_path)
		return
	for row in rows:
		for col in cols:
			var x := col * cell
			var y := row * cell
			# 格边需要透明留白，防止线性采样串入下一帧。
			for k in cell:
				if maxf(maxf(image.get_pixel(x+k,y).a, image.get_pixel(x+k,y+cell-1).a),
					maxf(image.get_pixel(x,y+k).a, image.get_pixel(x+cell-1,y+k).a)) > .25:
					failures.append("clipped sprite at %d,%d in %s" % [col,row,sheet.resource_path])
					break
			check(image.get_region(Rect2i(x,y,cell,cell)).get_used_rect().has_area(), "empty motion frame")

func check_journal() -> void:
	check_sheet(Journal.THINGS,4,3,288)
	check(Journal.COVER.get_size() == Vector2(1122,1402), "welcome portrait aspect")
	for sheet: Texture2D in [Journal.BOOK,Journal.SIGNS]:
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(sheet.resource_path)) != OK:
			failures.append("cannot load " + sheet.resource_path)
			continue
		var cuts: Array = [Journal.BOOK_CUT] if sheet == Journal.BOOK else Journal.CUTS
		for area: Rect2i in cuts:
			# 原画边缘有最高 4/255 的半透明纸纹，检查四边不能切到实色画笔。
			var panel := image.get_region(area)
			var edge := 0.0
			for x in area.size.x:
				edge = maxf(edge,maxf(panel.get_pixel(x,0).a,panel.get_pixel(x,area.size.y-1).a))
			for y in area.size.y:
				edge = maxf(edge,maxf(panel.get_pixel(0,y).a,panel.get_pixel(area.size.x-1,y).a))
			check(edge < .03, "journal or sign edge clipped " + str(area))
			check(panel.get_pixelv(area.size/2).a > .95, "opaque writing area")

func check_storybook() -> void:
	check_journal()
	check_sheet(PostArt.YARD, 3, 4, 288)
	check_sheet(PostArt.GUESTS, 3, 4, 288)
	for pose in 4:
		check(PostArt.friend_pose([.32,.66,.81,1.8][pose]) == [1,0,2,0][pose], "friend poses")
	check(PostArt.STORIES.size() == 24, "one story per card")
	for id in 24:
		var card := PostArt.postcard(id)
		var origin := Vector2(id%2 * 512, roundi((id/2%3)*1024.0/3))
		check(card.atlas.get_size() == Vector2(1024,1024) and card.atlas == PostArt.SHEETS[id/6], "postcard sheet size and season")
		check(card.region == Rect2(origin+Vector2(4,4),Vector2(504,333)) and card.filter_clip, "postcard safety inset")
	check_sheet(FishArt.SHEET, 4, 3, 288)
	check_sheet(FishArt.Art.SHEET, 4, 3, 288)
	check_sheet(Board.COURTYARD, 2, 2, 512)
	var fish := FishingState.new()
	for spot in 3:
		fish.spot = spot
		for night in [false, true]:
			fish.night = night
			var scene: Texture2D = (FishingView.NIGHT if night else FishingView.DAY)[spot]
			check(scene.get_size() == Vector2(1344, 756), "creek hand and shore registration")
			check(FishingView.WATER[spot].has_point(fish.school() * Vector2(1440,900)), "school in clickable water")
	check_sheet(Motion.HARVEST, 4, 3, Motion.CROP_CELL)
	check_sheet(Motion.AMAI, 3, 2, Motion.DOG_CELL)
	for pose in 4:
		check(Motion.harvest_pose([0,.08,.17,.36][pose]) == pose, "harvest pose order")
	check(Motion.dog_pose(0, 10, 10) == 0 and Motion.dog_pose(0, .22, 10) == 5, "puppy reacts to pet")
	check(Motion.key_depth(.043) > 5 and Motion.key_depth(.25) == 0, "key releases")
	check(Motion.sprout_scale(0) == 0 and Motion.sprout_scale(.5) == 1, "sprout settles")
	var board := Board.new()
	var state := ValleyState.new()
	board.state = state
	board.feedback(0, state.act(0))
	board.feedback(0, state.act(0))
	check(board.harvests.has(0) and board.effects[0].start >= Motion.SPROUT_AT, "rapid replant keeps harvest")
	board.feedback(1, state.act(1), true)
	check(board.harvests[1].start > state.elapsed and state.inventory[0] == 6 and state.total_harvests == 2,
		"staggering presentation never delays or duplicates harvests")
	check(board.hotspot_at(Board.MILL_RECT.get_center()) == "" and board.hotspot_at(Board.TABLE_RECT.get_center()) == "", "unbuilt landmarks inactive")
	state.watermill = true
	state.bakery_stage = 2
	check(board.hotspot_at(Board.MILL_RECT.get_center()) == "mill" and board.hotspot_at(Board.TABLE_RECT.get_center()) == "orders", "completed village paths")
	board.free()

func run() -> void:
	check_storybook()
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
		print("SPRITE TEST: storybook atlases, poses, replant timing, four directions and harvest recovery passed")
		quit()
	else:
		for failure in failures: push_error(failure)
		quit(1)
