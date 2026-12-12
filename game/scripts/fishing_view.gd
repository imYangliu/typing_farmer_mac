class_name FishingView
extends Control
## 同一套 1440 × 900 坐标负责绘景和点水，钓竿从画中人物的手边伸出。
signal pressed_water(point: Vector2)
const DAY = [preload("res://assets/storybook/shallows.jpg"),
	preload("res://assets/storybook/bridge.jpg"), preload("res://assets/storybook/bay.jpg")]
const NIGHT = [preload("res://assets/storybook/shallows-night.jpg"),
	preload("res://assets/storybook/bridge-night.jpg"), preload("res://assets/storybook/bay-night.jpg")]
const HAND = Vector2(445, 598)
const WATER = [Rect2(505, 390, 733, 333), Rect2(505, 470, 740, 252), Rect2(503, 432, 657, 286)]
const FOAM = Color("fff9db")
var model: FishingState
var font: Font
var time := 0.0
var hover := Vector2(-1, -1)
var bend := 0.0
var ripple_time := 0.0
var last_phase := ""
var target := Vector2.ZERO
var fish_pos := Vector2.ZERO
var background: Texture2D
var previous_scene: Texture2D
var fade := 1.0
var catch_art: Texture2D
var warning := false
const FLIGHT = .56

func scenery() -> Texture2D:
	return (NIGHT if model.night else DAY)[model.spot]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func(): hover = Vector2(-1, -1))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover = event.position
		mouse_default_cursor_shape = Control.CURSOR_CROSS if WATER[model.spot].has_point(hover) or model.busy() else Control.CURSOR_ARROW
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and (WATER[model.spot].has_point(event.position) or model.busy()):
			pressed_water.emit(event.position / size)
		accept_event()

func _process(delta: float) -> void:
	if model == null: return
	time += delta
	fade = minf(fade + delta / .42, 1.0)
	if background != scenery():
		previous_scene = background
		background = scenery()
		fade = 0
	ripple_time += delta
	if last_phase != model.phase:
		ripple_time = 0.0
		catch_art = null
		if model.phase == "result" and not model.last_catch.is_empty():
			catch_art = FishArt.texture(model.last_catch.fish)
			if last_phase != "reeling": fish_pos = Vector2(551, 634)
		last_phase = model.phase
	bend = lerpf(bend, model.tension if model.phase == "reeling" else 0.0, 1.0 - exp(-9 * delta))
	queue_redraw()

func _draw() -> void:
	if model == null: return
	draw_texture_rect(scenery(), Rect2(Vector2.ZERO, size), false)
	if previous_scene != null and fade < 1:
		draw_texture_rect(previous_scene, Rect2(Vector2.ZERO, size), false, Color(Color.WHITE, 1.0 - smoothstep(0, 1, fade)))
	water_light()
	var pool := model.school() * size
	if not model.busy():
		if model.phase == "result" and not model.last_catch.is_empty():
			leap()
		else: school(pool)
		if WATER[model.spot].has_point(hover) and model.last_catch.is_empty():
			ring(hover, 20, Color(FOAM, .85), 2.0)
	# 竿稍先回摆再挥出，入水后才有浮漂与鱼影的上下起伏。
	var cast := model.phase == "waiting"
	var arc := clampf((model.clock - .14) / .47, 0, 1) if cast else 1.0
	var windup := sin(PI * minf(model.clock / .32, 1)) if cast else 0.0
	var tip := rod(windup)
	if not model.busy():
		var end := tip + Vector2(sin(time * 1.8) * 11, 119 + sin(time * 3) * 3)
		line_to(tip, end, 7)
		bobber(end, false)
		return
	var pulse := sin(model.clock * 4)
	target = model.aim * size
	var lift := 3.0 * pulse
	if model.phase == "bite":
		lift = 9 + sin(model.clock * 15) * 6
	elif model.phase == "reeling":
		var pull := clampf((model.progress - .12) / .88, 0, 1)
		target = target.lerp(Vector2(534, 644), pull)
		target += Vector2(36 * sin(model.clock * 3.5), 28 * pulse) * (1.0 - pull)
		lift = sin(model.clock * 11) * 4
	var pos := tip.lerp(target, arc) + Vector2(0, -sin(PI * arc) * 175)
	if arc < 1:
		var cast_back := 1.0 - smoothstep(0, .22, model.clock)
		pos += Vector2(-45 * windup, 119 * cast_back)
	if arc >= 1:
		var distance_ := 125.0 * clampf((model.time_left - .08) / 1.6, 0, 1) if cast else 0.0
		fish_pos = pos + Vector2(distance_ + 34, 18 + pulse * 4)
		shadow(fish_pos, 1.15, model.clock * 4.0, true)
		for i in 3:
			var u := fmod(model.clock * (.82 if cast else 1.8) + i / 3.0, 1.0)
			ring(pos, 12 + u * (49 if cast else 62), Color(FOAM, .85 * (1.0-u)), 2.6)
		if cast: splash(pos, model.clock - .61)
		else: splash(pos, fmod(ripple_time, .65))
		pos.y += lift
	line_to(tip, pos, 2 if model.phase == "reeling" else 22)
	bobber(pos, arc == 1)
	if model.phase == "bite":
		var badge := pos - Vector2(0, 81 + absf(sin(time * 9)) * 9)
		draw_circle(badge, 32, Color("fff0b3"), true, -1, true)
		draw_circle(badge, 27, Color("d55a33"), true, -1, true)
		draw_arc(badge, 31, -PI*.5, TAU * model.time_left / 4.0 - PI*.5, 52, Color("ffb128"), 5, true)
		draw_string(font, badge + Vector2(-24, 15), "!", HORIZONTAL_ALIGNMENT_CENTER, 48, 45, Color.WHITE)
	elif model.phase == "reeling":
		var a := -PI * .85
		draw_arc(pos, 48, a, a+PI*.7, 32, Color("244c48"), 9, true)
		draw_arc(pos, 48, a, a+PI*.7*model.tension, 32, Color("ff6943") if warning else Color("ffdf66"), 6, true)

func leap() -> void:
	if catch_art == null or ripple_time >= FLIGHT: return
	# 鱼从上一帧的落点出水，沿抛物线落进收获卡。
	var t := ripple_time / FLIGHT
	splash(fish_pos, ripple_time)
	ring(fish_pos, 10 + 91 * t, Color(FOAM, 1-t), 3)
	var at := fish_pos.lerp(Vector2(887, 411), t) - Vector2(0, 181 * 4 * t * (1 - t))
	var w := lerpf(93, 238, t)
	draw_set_transform(at, sin(t * TAU)*.55)
	draw_texture_rect(catch_art, Rect2(Vector2.ONE * -w * .5, Vector2.ONE * w), false)
	draw_set_transform(Vector2.ZERO)
	for j in 5:
		spark(at + Vector2.from_angle(j * TAU/5 + t) * w * .56, 8*sin(t*PI), FOAM)

func water_light() -> void:
	var water: Rect2 = WATER[model.spot]
	for i in 27:
		var phase := time * (1.45 + .07 * (i % 5)) + i * 2.17
		var pos := water.position + Vector2(32 + fmod(i * 137.1, water.size.x - 80), 9 + fmod(i * 99.3, water.size.y - 21))
		pos += Vector2(sin(phase * .41) * 23, sin(phase) * 2)
		var shine := maxf(0.0, sin(phase))
		draw_line(pos, pos + Vector2(25 * shine, 0), Color(FOAM, shine * .52), 2.6, true)
		if i % 4 == 0: spark(pos, shine * 6, Color(FOAM, shine * .9))
	if model.night:
		for i in 18:
			var a := time * .92 + 4.2 * i
			var pos := Vector2(53 + i * 78 + sin(a) * 27, 318 + 85 * sin(a * .72))
			draw_circle(pos, 9, Color("fee467", .09))
			draw_circle(pos, 2.7, Color("ffeb7e", .7 + .3 * sin(a * 3)))
	if model.spot == 2:
		for i in 11:
			var u := fmod(i * .24 + time * 1.65, 1.0)
			var pos := Vector2(1189 + i*4, 377 + u*34)
			draw_line(pos, pos + Vector2(-1, 11), Color(FOAM, .58*sin(u*PI)), 2, true)
		ring(Vector2(1206, 416), 23 + fmod(time * 25, 36), Color(FOAM, .38), 2)

func school(center: Vector2) -> void:
	var shimmer := Color("ffed90")
	for i in 3:
		var angle := time * .8 + TAU * i / 3
		shadow(center + Vector2(cos(angle) * 52, sin(angle) * 22), .82, angle, sin(angle) > 0)
		var u := fmod(time * .57 + i / 3.0, 1.0)
		ring(center, 43 + 65*u, Color(shimmer, .98 * sin(PI*u)), 3)
		spark(center + Vector2(72*cos(angle), -9 + 28*sin(angle)), 6+3*cos(angle*4), Color("fff6b9"))
	ring(center, 89, Color("fff4bb", .78), 1.7)

func shadow(center: Vector2, extent: float, phase: float, left: bool) -> void:
	var tail := sin(phase * 4) * 5
	var ink := Color("0f5261", .49) if not model.night else Color("0a1d3d", .7)
	draw_set_transform(center, .1 * sin(phase * 2), Vector2(extent if left else -extent, extent))
	draw_colored_polygon(PackedVector2Array([Vector2(-26,0), Vector2(-22,-5), Vector2(-13,-8),
		Vector2(-3,-8), Vector2(4,-12), Vector2(6,-6), Vector2(22,tail-2), Vector2(32,tail*2-9),
		Vector2(30,tail*2), Vector2(32,tail*2+9), Vector2(22,tail+2), Vector2(0,8),
		Vector2(-14,8), Vector2(-23,4)]), ink)
	draw_set_transform(Vector2.ZERO)

func rod(windup: float) -> Vector2:
	var tip := HAND + Vector2(174 - windup * 185 + bend * 47, -181 - windup * 79 + bend * 61 + sin(time * 1.5)*3)
	var mid := HAND.lerp(tip, .49) - Vector2(2, 31 + bend * 81)
	var prev := HAND
	var dark := Color("713e1f") if not model.night else Color("412439")
	for i in range(1, 19):
		var t := i / 18.0
		var next := HAND.lerp(mid,t).lerp(mid.lerp(tip,t),t)
		draw_line(prev, next, dark, 9 - 5*t, true)
		draw_line(prev, next, Color("e39940"), 5 - 4*t, true)
		if i % 4 == 0: draw_circle(next, 5 - 2.8*t, dark, true, -1, true)
		prev = next
	draw_circle(HAND + Vector2(9,-2), 8, dark, true, -1, true)
	draw_circle(HAND + Vector2(9,-2), 5, Color("e2ad5a"))
	return tip

func line_to(tip: Vector2, pos: Vector2, slack: float) -> void:
	var trail := PackedVector2Array()
	for i in 21:
		var t := i/20.0
		trail.append(tip.lerp(pos,t) + Vector2(sin(t*PI)*-slack*.28, sin(t*PI)*slack))
	draw_polyline(trail, Color("284042", .60), 3.0, true)
	draw_polyline(trail, Color(FOAM, .92), 1.6, true)

func bobber(pos: Vector2, wet: bool) -> void:
	if wet: ring(pos + Vector2(0,7), 19, Color("206667", .48), 4)
	var p := pos - Vector2(0, 7)
	draw_line(p + Vector2(0,-23), p, Color("a5351b"), 4, true)
	draw_circle(p, 14, Color("8c3924"), true, -1, true)
	draw_circle(p, 12, FOAM, true, -1, true)
	draw_arc(p, 6, PI, TAU, 20, Color("ef552b"), 12.0, true)
	draw_circle(p + Vector2(-4,-6), 2.5, Color.WHITE, true, -1, true)
	if wet: draw_line(pos + Vector2(-15,5), pos + Vector2(17,5), Color(FOAM, .9), 2.6, true)

func ring(pos: Vector2, radius: float, color: Color, width: float) -> void:
	draw_set_transform(pos, 0, Vector2(1,.41))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, color, width, true)
	draw_set_transform(Vector2.ZERO)

func spark(pos: Vector2, r: float, color: Color) -> void:
	if r <= .1: return
	draw_line(pos - Vector2(r*.68,0), pos + Vector2(r*.68,0), color, 2.8, true)
	draw_line(pos - Vector2(0,r), pos + Vector2(0,r), color, 2.8, true)

func splash(pos: Vector2, age: float) -> void:
	if age < 0 or age > .44: return
	for i in 8:
		var a := age / .44
		var p := pos + Vector2((i - 3.5)*a*20, -(23 + (i*19)%39)*sin(PI*a))
		draw_circle(p, 4*(1.0-a), Color(FOAM,.94), true, -1, true)
