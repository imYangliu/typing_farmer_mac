extends RefCounted
## 只处理绘本里的姿态和运动。所有时间均为秒，暂停或掉帧不会推迟结算。
const AMAI = preload("res://assets/storybook/amai-poses.png")
const PLATE = preload("res://assets/storybook/meadow-plate.jpg")
const HARVEST = preload("res://assets/storybook/harvest-poses.png")
const DOG_CELL = 416
const CROP_CELL = 288
const DURATION = 0.91
const RELEASE = 0.125
const SPROUT_AT = 0.23
const PAWS = [Vector2(130,341), Vector2(128,342), Vector2(131,342),
	Vector2(132,340), Vector2(127,340), Vector2(132,340)]
# 麦秆是斜的，弯腰和挺起时不能按轮廓中心对齐。
const ROOTS = [
	Vector2(83,244), Vector2(77,245), Vector2(128,255), Vector2(144,242),
	Vector2(145,263), Vector2(145,258), Vector2(144,262), Vector2(141,254),
	Vector2(144,245), Vector2(144,248), Vector2(144,252), Vector2(142,241),
]
const SIZE = [0.324, 0.274, 0.304]
const HEIGHT = [69.0, 78.0, 56.0]
static var _spark := PackedVector2Array([
	Vector2(0,-1), Vector2(.24,-.24), Vector2(.8,0), Vector2(.24,.24),
	Vector2(0,1), Vector2(-.24,.24), Vector2(-.8,0), Vector2(-.24,-.24)
])
static var _heart := PackedVector2Array([
	Vector2(0,8), Vector2(-7,1), Vector2(-8,-2), Vector2(-7,-5), Vector2(-5,-6),
	Vector2(-2,-6), Vector2(0,-4), Vector2(2,-6), Vector2(5,-6), Vector2(7,-5),
	Vector2(8,-2), Vector2(7,1)
])

static func dog_pose(clock: float, pet_age: float, alert_age: float) -> int:
	if pet_age < 1.95:
		if pet_age < 0.075: return 1
		if pet_age < 0.21: return 2
		if pet_age < 0.36: return 5
		if pet_age < 1.28: return [3, 4, 3, 5][int((pet_age - 0.36) / 0.115) % 4]
		if pet_age < 1.59: return 5
		if pet_age < 1.8: return 2
		return 1
	# 平时偶尔抬头，成片收获时也会被惊醒。
	var look := minf(fmod(clock + 4.0, 14.7), alert_age)
	if look < 0.13 or (look > 1.5 and look < 1.68): return 1
	if look < 1.5: return 5 if look > 0.55 and look < 1.15 else 2
	return 0

static func draw_dog(canvas: Control, clock: float, pet_age: float, alert_age: float, night := false) -> void:
	# 只补原背景中狗所在的一小块。两张图宽度对应，生成的底图少了一段下方草地。
	var patch := Rect2(1095, 178, 197, 106)
	var factor := canvas.size / Vector2(1344, 1344.0 * 992 / 1586)
	if not night: canvas.draw_texture_rect_region(PLATE, Rect2(patch.position * factor, patch.size * factor), patch)
	var frame := dog_pose(clock, pet_age, alert_age)
	var base := Vector2(1268, 287)
	var cell := Rect2(Vector2(frame % 3, frame / 3) * DOG_CELL, Vector2.ONE * DOG_CELL)
	canvas.draw_set_transform(base + Vector2(31, -5), 0, Vector2(1, .14))
	canvas.draw_circle(Vector2.ZERO, 75, Color("99592459"), true, -1, true)
	canvas.draw_set_transform(Vector2.ZERO)
	var scale := 0.445
	canvas.draw_texture_rect_region(AMAI, Rect2(base - PAWS[frame] * scale, cell.size * scale), cell)
	for j in 3:
		var t := (pet_age - 0.17 - 0.19 * j) / 0.88
		if t <= 0.0 or t >= 1.0: continue
		var at := base + Vector2(-42 + (j - 1) * 15 + sin(t * 5 + j) * 4, -112 - t * 43)
		var radius := (1.1 if j == 1 else .78) * smoothstep(0, .15, t) * (1.0 - smoothstep(.62, 1, t))
		if radius < .05: continue
		canvas.draw_set_transform(at, (j - 1) * .23, Vector2.ONE * radius * 1.25)
		canvas.draw_colored_polygon(_heart, Color("fff4d1"))
		canvas.draw_set_transform(at, (j - 1) * .23, Vector2.ONE * radius)
		canvas.draw_colored_polygon(_heart, Color("ed5952"))
		canvas.draw_circle(Vector2(-4,-3), 1.35, Color("ffd0b3"))
		canvas.draw_set_transform(Vector2.ZERO)

static func crop_region(crop: int, pose: int) -> Rect2:
	return Rect2(Vector2(pose, crop) * CROP_CELL, Vector2.ONE * CROP_CELL)

static func draw_crop(canvas: CanvasItem, crop: int, pose: int, at: Vector2, angle: float, zoom: float = 1.0) -> void:
	var anchor: Vector2 = ROOTS[crop * 4 + pose]
	var offset := Vector2(-15, 0) if crop == 0 and pose < 2 else Vector2.ZERO
	canvas.draw_set_transform(at + offset, angle, Vector2.ONE * SIZE[crop] * zoom)
	canvas.draw_texture_rect_region(HARVEST, Rect2(-anchor, Vector2.ONE * CROP_CELL), crop_region(crop, pose))
	canvas.draw_set_transform(Vector2.ZERO)

static func spark(canvas: CanvasItem, at: Vector2, radius: float, ink: Color, angle := 0.0) -> void:
	if radius < 0.3: return
	canvas.draw_set_transform(at, angle, Vector2.ONE * radius)
	canvas.draw_colored_polygon(_spark, ink)
	canvas.draw_set_transform(Vector2.ZERO)

static func harvest_pose(age: float) -> int:
	if age < .045: return 0
	if age < RELEASE: return 1
	if age < .225: return 2
	return 3

static func wind_angle(at: Vector2, clock: float, crop: int) -> float:
	return sin(clock * 1.85 - at.x * .008 + at.y * .006) * (.025 if crop == 2 else .053)

static func draw_pick(canvas: CanvasItem, at: Vector2, age: float, crop: int, direction: float, batch: bool, clock: float) -> void:
	var pose := harvest_pose(age)
	if pose < 2:
		var angle := lerpf(wind_angle(at, clock, crop), -direction * .055, smoothstep(0, .1, age))
		draw_crop(canvas, crop, pose, at, angle)
		return
	# 离土后走抛物线。整片采收时降低弧顶，减少遮住相邻行的时间。
	var t := (age - RELEASE) / .48
	if t >= 1.0: return
	var arc := 4 * t * (1 - t)
	var height: float = HEIGHT[crop] * (0.64 if batch else 1.0)
	var zoom := 1.0 - smoothstep(.53, 1.0, t)
	var center := at + Vector2(direction * 19 * t, -height * arc - (1.0 - zoom) * 58)
	draw_crop(canvas, crop, pose, center, direction * sin(t * PI) * .19, zoom)
	for side in [-1,1]:
		var point := at + Vector2(side * (11 + t * 33), -33 - height * arc * .75 - side * 7)
		spark(canvas, point, sin(t * PI) * 8.0, Color("fff9cb"), side * t * .65)

static func sprout_scale(age: float) -> float:
	if age <= 0: return 0
	if age < .155: return 1.16 * (1.0 - pow(1.0 - age / .155, 2))
	if age < .29: return lerpf(1.16, .95, smoothstep(.155, .29, age))
	return lerpf(.95, 1, smoothstep(.29, .43, age))

static func key_depth(age: float) -> float:
	if age < 0 or age >= .23: return 0
	if age < .043: return 6 * (1 - pow(1 - age / .043, 2))
	if age < .145: return lerpf(6, -.85, smoothstep(.043, .145, age))
	return lerpf(-.85, 0, smoothstep(.145, .23, age))
