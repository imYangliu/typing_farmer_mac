extends Control
## The storybook board is the single unified farm view: tactile keystrokes,
## live growth bars, ripe sway, heatmap overlay, and interactive meadow hotspots.
const NIGHT_MEADOW = preload("res://assets/storybook/meadow-night.jpg")
const MEADOW = preload("res://assets/storybook/meadow.png")
const CROPS = preload("res://assets/storybook/crops.png")
const SOIL = preload("res://assets/storybook/soil.png")
const CANAL = preload("res://assets/storybook/canal.png")
const Motion = preload("res://scripts/storybook_motion.gd")
const SEED_ROOT = [Vector2(169,323), Vector2(154,350), Vector2.ZERO, Vector2(145,346),
	Vector2.ZERO, Vector2(144,327), Vector2.ZERO, Vector2(154,320)]
const STEP = 106.0
const INK = Color("694721")
const BAKERY_RECT = Rect2(1170, 95, 240, 155)
const COURTYARD = preload("res://assets/storybook/courtyard.png")
const MILL_RECT = Rect2(5, 345, 177, 177)
const PostArt = preload("res://scripts/post_art.gd")
const POST_RECT = Rect2(28, 530, 228, 226)
const GUEST_RECT = Rect2(1045, 549, 112, 126)
const TABLE_RECT = Rect2(1146, 445, 279, 279)
const DOG_RECT = Rect2(1218, 205, 166, 92)

var state: ValleyState
var font: Font
var hover := -1
var hover_hotspot := ""
var effects: Dictionary = {}
var harvests: Dictionary = {}
var growing := {}
var ripened := {}
var key_bursts: Array = []
var guest_time := -10.0
var pet_time: float = -10.0
var alert_time: float = -10.0
var breeze_start := -10.0
var tile := StyleBoxFlat.new()
var water := StyleBoxFlat.new()
var night := false
var heatmap_overlay := false

func creek_breeze() -> void:
	# 渔获在溪边已经结算。返程只播放水波，不再调用打字或生长逻辑。
	breeze_start = state.elapsed + .16

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for surface in [tile, water]:
		surface.set_corner_radius_all(18)
		surface.corner_detail = 9
		surface.shadow_size = 2
		surface.shadow_offset = Vector2(0, 7)
	tile.draw_center = false
	tile.shadow_size = 0
	water.bg_color = Color("5ecfd0")
	water.border_color = Color("3baab0")
	water.set_border_width_all(3)
	water.shadow_color = Color("2b8e93")

func field(index: int) -> Rect2:
	var row := 0
	var column := index
	if index >= 26:
		row = -1
		column -= 26
	elif index >= 19:
		row = 2
		column -= 19
	elif index >= 10:
		row = 1
		column -= 10
	var x := 160.0 + maxi(0, row) * 34 + column * STEP
	var y := (280.0 if state.expanded else 235.0) + row * 100
	return Rect2(x, y, 102, 92)

func plot_at(point: Vector2) -> int:
	for i in range(state.plot_count()):
		if field(i).has_point(point): return i
	return -1

func hotspot_at(point: Vector2) -> String:
	if DOG_RECT.has_point(point): return "pet"
	if GUEST_RECT.has_point(point) and state.post.guest() >= 0: return "guest"
	if POST_RECT.has_point(point): return "post"
	if state.watermill and MILL_RECT.has_point(point): return "mill"
	if BAKERY_RECT.has_point(point) or (state.bakery_stage > 0 and TABLE_RECT.has_point(point)): return "orders"
	return ""

func feedback(index: int, result: Dictionary, batch := false) -> void:
	# 只错开表现。即使立即手动补种，也要保留上一茬作物的腾空动画。
	var delay := (field(index).get_center().x - 211.0) * .00034 if batch else 0.0
	var start := state.elapsed + delay
	if result.kind == "harvest":
		ripened.erase(index)
		growing.erase(index)
		harvests[index] = {"start":start, "crop":result.crop, "bonus":result.bonus,
			"quality":result.quality, "batch":batch}
		effects.erase(index)
		if batch: alert_time = state.elapsed
	elif result.kind == "water" or result.has("crop"):
		if result.kind == "plant" and harvests.has(index):
			start = maxf(start, harvests[index].start + Motion.SPROUT_AT)
		effects[index] = {"start":start, "kind":result.kind}

func emit_key_burst(index: int) -> void:
	if index < 0 or index >= state.plot_count(): return
	key_bursts.append({"index": index, "start": state.elapsed})
	if key_bursts.size() > 24:
		key_bursts.pop_front()

func trigger_pet() -> void:
	var awake := Motion.dog_pose(state.elapsed, state.elapsed - pet_time, state.elapsed - alert_time) >= 2
	pet_time = state.elapsed - (.18 if awake else 0.0)

func sprite_region(id: int) -> Rect2:
	var cell := CROPS.get_size() / Vector2(4, 3)
	return Rect2(Vector2(id % 4, id / 4) * cell, cell)

func sprite(id: int, center: Vector2, extent: Vector2, tint: Color = Color.WHITE) -> void:
	draw_texture_rect_region(CROPS, Rect2(center - extent / 2, extent), sprite_region(id), tint)

func crop_id(crop: int, growth: float) -> int:
	if crop == 3: return 7
	if growth < 0.25: return 0
	if growth < 1.0: return [1, 3, 5][crop]
	return [2, 4, 6][crop]

func _draw() -> void:
	if state == null: return
	draw_texture_rect(NIGHT_MEADOW if night else MEADOW, Rect2(Vector2.ZERO, size), false)
	Motion.draw_dog(self, state.elapsed, state.elapsed - pet_time, state.elapsed - alert_time, night)

	# 委托会在草地留下真实设施，键帽始终在前景，避免影响播种和收获。
	draw_post()
	if state.watermill:
		draw_landmark(3, MILL_RECT, hover_hotspot == "mill")
		if state.mill_batch > 0 or hover_hotspot == "mill":
			caption("磨粉 · %d 秒" % ceili(state.mill_remaining) if state.mill_batch > 0 else "水车磨坊", Vector2(92, 334), 17, INK)
	if state.bakery_stage > 0:
		draw_landmark(state.bakery_stage - 1, TABLE_RECT, hover_hotspot == "orders")
		if hover_hotspot == "orders":
			caption(["备料台", "面包房", "花田早餐会"][state.bakery_stage-1], Vector2(1285, 452), 18, INK)

	# Ambient golden breeze particles when typing flow is active.
	if state.flow_active:
		for b in range(10):
			var phase := fmod(state.elapsed * (0.28 + (b % 3) * 0.08) + b * 0.13, 1.0)
			var px := phase * size.x
			var py := 120.0 + fmod(b * 97.0, 620.0) + sin(state.elapsed * 2.2 + b) * 18.0
			draw_circle(Vector2(px, py), 4.0 + (b % 3), Color(1.0, 0.95, 0.68, 0.45 * sin(phase * PI)))

	# Interactive hotspot cues for bakery and dog.
	if hover_hotspot == "orders" or state.order_ready():
		var badge_pos := Vector2(1290, 125 + sin(state.elapsed * 3.0) * 4.0)
		draw_circle(badge_pos, 18, Color("fff3cf"))
		draw_arc(badge_pos, 18, 0, TAU, 24, Color("c27b35"), 2.5, true)
		draw_string(font, badge_pos + Vector2(-7, 6), "!" if state.order_ready() else "✉", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("9a4c1b"))
	if hover_hotspot == "pet" and state.elapsed - pet_time > 1.95:
		caption("摸摸阿麦", Vector2(1301, 179), 15, Color("704323"))

	var preview: Array[int] = []
	if hover >= 0 and (state.plots[hover].crop == 3 or (state.selected == 3 and state.plots[hover].crop < 0 and not state.care_mode)):
		preview = state.flower_neighbors(hover)

	# Precompute heatmap values if overlay is active.
	var heat_counts: Dictionary = {}
	var heat_peak: int = 1
	if heatmap_overlay:
		heat_counts = state.statistics.counts(1)
		if heat_counts.is_empty():
			heat_counts = state.statistics.counts(2)
		for v in heat_counts.values():
			heat_peak = maxi(heat_peak, int(v))

	var canal := Rect2(325, field(19).end.y + 12, 720, 82)
	var breeze_age := state.elapsed - breeze_start
	for i in range(state.plot_count()):
		var r := field(i)
		var since_press := state.elapsed - state.key_press_times[i]
		var pressed := since_press < .23
		r.position.y += Motion.key_depth(since_press)

		var soil_tint := Color("fff6dc") if pressed else (Color("fff8e6") if state.flow_active else Color.WHITE)
		if heatmap_overlay:
			var code_key := str(KeyboardFarm.MAC_CODES[i])
			var cnt: int = int(heat_counts.get(code_key, 0))
			var ratio := sqrt(float(cnt) / float(heat_peak)) if cnt > 0 else 0.0
			soil_tint = soil_tint.lerp(Color("7ec684"), ratio * 0.72)

		draw_texture_rect(SOIL, r, false, soil_tint)

		var p: Dictionary = state.plots[i]
		var is_ripe: bool = p.crop >= 0 and p.crop < 3 and p.growth >= 1.0

		# Soft golden border on ripe plots, green on flower preview, cream on hover.
		if i == hover or i in preview or is_ripe:
			tile.border_color = Color("739b4b") if i in preview else (Color("fff6cc") if i == hover else Color(1.0, 0.90, 0.42, 0.65 + 0.35 * sin(state.elapsed * 3.4 + i)))
			tile.set_border_width_all(4 if (i == hover or i in preview) else 3)
			draw_style_box(tile, r)

		draw_set_transform(r.get_center() + Vector2(0, 4), 0, Vector2(1, 0.44))
		draw_circle(Vector2.ZERO, 18, Color("d7a34e"), true, -1, true)
		draw_set_transform(Vector2.ZERO)

		var root := r.get_center() + Vector2(0, 9)
		var age := state.elapsed - float(effects[i].start) if effects.has(i) else 10.0
		if effects.has(i) and age >= .65: effects.erase(i)
		var sprout_age := age if effects.has(i) and effects[i].kind == "plant" else 10.0
		if harvests.has(i):
			sprout_age = minf(sprout_age, state.elapsed - harvests[i].start - Motion.SPROUT_AT)
		# 自然成熟、浇水和打字共用一次成熟反馈。打开已有存档时不重播。
		if is_ripe and growing.erase(i):
			ripened[i] = state.elapsed
		elif p.crop >= 0 and p.growth < 1.0:
			growing[i] = true
		var zoom := Motion.sprout_scale(sprout_age)
		if ripened.has(i):
			var t := (state.elapsed - float(ripened[i])) / .49
			if t >= 1:
				ripened.erase(i)
			else:
				zoom *= 1 + .22 * sin(t * TAU) * (1 - t)
				for side in [-1, 1]:
					Motion.spark(self, root + Vector2((21 + t * 19) * side, -21 - 44 * t), 9 * sin(t * PI), Color("fffada"), side * t)
		if p.crop >= 0 and sprout_age > 0:
			draw_plant(root, p, since_press, zoom)
			if is_ripe:
				var glint := maxf(0, sin(state.elapsed * 2.7 + i * 1.3))
				Motion.spark(self, r.position + Vector2(83, 19), 2 + glint * 4, Color("fff8d5"), .18)
		if effects.has(i) and age >= 0.0:
			if effects[i].kind == "water":
				draw_splash(root, age)
			else:
				draw_soil(root, age, 0.65)
		if state.space_pulse > 0:
			var wave := .70 - state.space_pulse - root.distance_to(canal.get_center()) / 1850.0
			draw_splash(root, wave, .65)

		if breeze_age >= 0 and breeze_age < 1.7 and p.crop in [0,1,2]:
			var crest := breeze_age - root.distance_to(canal.get_center()) / 645.0
			if crest > 0 and crest < .6:
				var u := crest / .6
				draw_splash(root, crest, .86)
				Motion.spark(self, root + Vector2(24, -14 - 48*u), 12*sin(PI*u), Color("caffef"), u*2)
				tile.border_color = Color("93ffeb", .95*sin(u*PI))
				tile.set_border_width_all(4)
				draw_style_box(tile, r)
		if float(p.get("flower_care", 0)) >= 0.49999:
			sprite(10, r.position + Vector2(20, 20), Vector2(19, 19))

		# Subtle growth progress bar along the bottom of growing tiles.
		if p.crop >= 0 and p.crop < 3 and p.growth < 1.0 and sprout_age > 0:
			var bar_rect := Rect2(r.position.x + 34, r.end.y - 17, 56, 6)
			draw_rect(bar_rect, Color(0.42, 0.28, 0.12, 0.30), true)
			var fill_w := bar_rect.size.x * clampf(float(p.growth), 0.0, 1.0)
			var fill_col := Color("63b868") if p.watered_until > state.elapsed else Color("e8a838")
			draw_rect(Rect2(bar_rect.position, Vector2(fill_w, bar_rect.size.y)), fill_col, true)

		if state.show_keys:
			draw_string(font, r.position + Vector2(10, 79), KeyboardFarm.LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
		if heatmap_overlay:
			var cnt_val: int = int(heat_counts.get(str(KeyboardFarm.MAC_CODES[i]), 0))
			if cnt_val > 0:
				draw_string(font, r.position + Vector2(56, 22), str(cnt_val), HORIZONTAL_ALIGNMENT_RIGHT, 38, 13, Color("295432"))

	# Spacebar irrigation canal (storybook gouache sprite + animated water pulse).
	if state.space_pulse > 0:
		canal.position.y += Motion.key_depth(.70 - state.space_pulse)
	var ripple := state.space_pulse > 0 or (breeze_age > 0 and breeze_age < .9)
	draw_texture_rect(CANAL, canal, false, Color("f2ffff") if ripple else Color.WHITE)
	if ripple:
		var sp := 1.0 - clampf(state.space_pulse / 0.7, 0.0, 1.0) if state.space_pulse > 0 else breeze_age / .9
		# 水纹从空格中央往两端扩散，和田里的水滴共用一次脉冲。
		for i in 3:
			var t := sp * 1.35 - i * .16
			if t <= 0.0 or t >= 1.0: continue
			var half_width := 18 + 304 * (1.0 - pow(1 - t, 2))
			draw_ellipse(canal.get_center() - Vector2(0, 5), half_width, 15 * sqrt(t),
				Color(1, 1, .98, sin(PI * t) * .76), false, 1.6, true)
			for side in [-1,1]:
				Motion.spark(self, canal.get_center() + Vector2(side * half_width, -5), sin(t * PI) * 7, Color("f6fffb"))
	if state.show_keys:
		draw_string(font, canal.position + Vector2(36, 48), "SPACE · 全田灌溉", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("155c63"))

	# Keystroke leaf/sparkle bursts.
	var keep_bursts: Array = []
	for burst in key_bursts:
		var bt := (state.elapsed - float(burst.start)) / 0.36
		if bt >= 1.0: continue
		keep_bursts.append(burst)
		var c := field(int(burst.index)).get_center()
		sprite(10, c + Vector2(-16 * bt, -20 - 24 * bt), Vector2.ONE * (20.0 * (1.0 - bt * 0.5)), Color(1, 1, 1, 1.0 - bt))
		sprite(8, c + Vector2(16 * bt, -16 - 20 * bt), Vector2.ONE * (16.0 * (1.0 - bt * 0.5)), Color(1, 1, 1, 1.0 - bt))
	key_bursts = keep_bursts

	# 抛起的作物画在键盘前景，不随新芽下沉。
	for i in harvests.keys():
		var picked: Dictionary = harvests[i]
		var age := state.elapsed - float(picked.start)
		if age >= Motion.DURATION:
			harvests.erase(i)
			continue
		var press_offset := Motion.key_depth(state.elapsed - state.key_press_times[i]) if age < Motion.RELEASE else 0.0
		var root := field(i).get_center() + Vector2(0, 9 + press_offset)
		var side := 1.0 if i % 2 == 0 else -1.0
		Motion.draw_pick(self, root, age, picked.crop, side, picked.batch, state.elapsed)
		if age <= Motion.RELEASE: continue
		draw_soil(root, age - Motion.RELEASE, .72 if picked.batch else 1.0)
		if not picked.batch and age > .28:
			var amount := "+%d 金" % picked.bonus
			if picked.quality > 0: amount = "★ " + amount
			var pos := root + Vector2(0, -24 - smoothstep(.28, .85, age) * 16)
			var alpha := smoothstep(.28, .39, age) * (1 - smoothstep(.6, Motion.DURATION, age))
			caption(amount, pos, 18, Color("844517"), alpha)

	if night:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1b2257", .16))
		for i in 12:
			var a := state.elapsed * .84 + i * 1.7
			var p := Vector2(76 + i*113 + sin(a)*29, 714 + sin(a*1.65)*26)
			draw_circle(p, 9, Color("ffe39d", .1))
			draw_circle(p, 2.6, Color("ffeb8c", .67 + .3*sin(a*3)))

func draw_guest(id: int) -> void:
	# 水渠右端留给来访的朋友。落地时脚底和影子保持对齐。
	var age := state.elapsed - guest_time
	var hover_guest := hover_hotspot == "guest"
	var pose := PostArt.friend_pose(age)
	if pose == 0 and hover_guest: pose = 2
	var t := fmod(state.elapsed, 5.2)
	var hop := sin(t*PI/.41)*9 if t < .41 else 0.0
	if pose == 2: hop = absf(sin(age * 8))*12
	var p := GUEST_RECT.get_center()
	draw_set_transform(p + Vector2(0,47),0,Vector2(1,.2))
	draw_circle(Vector2.ZERO,35,Color("623219",.22),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(PostArt.GUESTS, Rect2(p-Vector2(60,53+hop),Vector2(120,120)),PostArt.gift_region(id*3+pose))
	if hover_guest:
		caption(ValleyPost.FRIENDS[id] + (" · 做客" if state.post.treated < 0 else " · 吃饱了"),p-Vector2(0,72),17, INK)
	elif state.post.treated < 0 and state.post.bonds[id] < ValleyPost.LEVELS.back():
		var food := p + Vector2(34,-52 + 3*sin(state.elapsed*3))
		draw_circle(food,21,Color("fff3d5"),true,-1,true)
		sprite([2,4,6][ValleyPost.FAVORITES[id]], food, Vector2.ONE*35)

func draw_post() -> void:
	var guest := state.post.guest()
	if guest >= 0: draw_guest(guest)
	# 摆件和季节特效都留在田边，避免遮住键帽。
	var gift := state.post.placed
	var id := maxi(0, gift)
	var clock := state.elapsed
	var center := POST_RECT.get_center() + Vector2(0, -4)
	var width := (214.0 if gift >= 0 else 153.0) + (9 if hover_hotspot == "post" else 0)
	draw_set_transform(center + Vector2(0,width*.36), 0, Vector2(1,.13))
	draw_circle(Vector2.ZERO, width*.36, Color("623219",.17), true,-1,true)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(PostArt.YARD, Rect2(center - Vector2.ONE*width*.5, Vector2.ONE*width), PostArt.gift_region(id))
	if gift >= 0:
		var season := gift / 3
		for i in 13:
			var t := fmod(i * .383 + clock * (.125 + .016 * (i%3)), 1.0)
			var p := Vector2(17+fmod(i * 117.3,267)+sin(t*TAU+i)*14, 520+219*t)
			var color := Color(PostArt.COLORS[season], .93*sin(t*PI))
			match season:
				0,2:
					draw_set_transform(p, 3*t+i, Vector2(1,.54))
					draw_circle(Vector2.ZERO, 5.7, color,true,-1,true)
					draw_set_transform(Vector2.ZERO)
				1: Motion.spark(self, p, 5+2*sin(clock*3+i), color, t)
				3: draw_circle(p, 3, color, true,-1,true)
	if state.post.unread >= 0:
		var at := Vector2(231, 554+5*sin(clock*3.4))
		draw_circle(at, 23, Color("fff3bd"),true,-1,true)
		draw_circle(at, 19, Color("c95430"),true,-1,true)
		draw_string(font, at+Vector2(-10,10),"!",HORIZONTAL_ALIGNMENT_CENTER,20,30,Color.WHITE)

func draw_landmark(id: int, rect: Rect2, hovered: bool) -> void:
	var source := Rect2(Vector2(id % 2, id / 2) * 512, Vector2(512, 512))
	var pad := 4.0 if hovered else 0.0
	draw_texture_rect_region(COURTYARD, rect.grow(pad), source)
	# 蒸汽沿着杯口或烟囱升起。背景贴图保持静止。
	if id not in [1, 2]: return
	var base := rect.position + rect.size * (Vector2(.34,.14) if id == 1 else Vector2(.39,.45))
	for i in 3:
		var t := fmod(state.elapsed * .58 + i / 3.0, 1.0)
		var p := base + Vector2(sin(t * TAU) * 6, -45 * t)
		draw_circle(p, 3 + t * 6, Color("fff5dd", .6*sin(t*PI)), true, -1, true)

func draw_plant(root: Vector2, p: Dictionary, since_press: float, zoom: float) -> void:
	# 风沿田垄移动，麦根和南瓜始终贴着土面。
	var angle := Motion.wind_angle(root, state.elapsed, p.crop)
	if since_press < .38:
		angle += sin(since_press * 25) * (1.0 - since_press / .38) * .17
	if p.growth >= 1.0 and p.crop < 3:
		Motion.draw_crop(self, p.crop, 0, root, angle, zoom)
		return
	var id := crop_id(p.crop, p.growth)
	var region := sprite_region(id)
	var scale_factor: float = .25 if p.crop == 3 else .19 + .07 * p.growth
	draw_set_transform(root, angle, Vector2.ONE * zoom * scale_factor)
	draw_texture_rect_region(CROPS, Rect2(-SEED_ROOT[id], region.size), region)
	draw_set_transform(Vector2.ZERO)

func draw_soil(root: Vector2, age: float, strength: float) -> void:
	var t := age / .32
	if t < 0 or t >= 1: return
	for j in 4:
		var side := 1.0 if j % 2 == 0 else -1.0
		var dx := (8 + (22 + 4 * j) * t) * side
		var dy := -4 * t * (1 - t) * (13 + 6 * j) + 8 * t
		var at := root + Vector2(dx, dy) * strength
		sprite(11, at, Vector2(20,26) * strength * (1 - t * t))
	if strength >= .9:
		for side in [-1, 1]:
			var at := root + Vector2((7 + 28 * t) * side, -9 * t)
			sprite(9, at, Vector2(43, 54) * sin(PI * t), Color(1, 1, 1, .85 * (1 - t)))

func draw_splash(root: Vector2, age: float, strength := 1.0) -> void:
	if age < 0 or age > .32: return
	var t := age / .32
	draw_set_transform(root, 0, Vector2(1, .35))
	draw_arc(Vector2.ZERO, (12 + 24 * t) * strength, 0, TAU, 28, Color(.83, .99, 1, 1 - t), 3, true)
	draw_set_transform(Vector2.ZERO)
	for side in [-1, 1]:
		var pos := root + Vector2(side * (16 + 25 * t), -t * (1 - t) * (121 + 27 * side)) * strength
		sprite(8, pos, Vector2(31, 44) * strength * sin(PI * t))

func caption(value: String, at: Vector2, point_size: int, color: Color, alpha := 1.0) -> void:
	var x := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x
	var pos := (at - Vector2(x / 2, 0)).round()
	draw_string_outline(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size, 5, Color(1, .97, .82, alpha))
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size, Color(color, alpha))
