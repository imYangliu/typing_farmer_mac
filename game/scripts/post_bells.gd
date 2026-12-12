extends Control
## 只处理小游戏窗口内的即时操作，既不写入键位统计，也不触发农田动作。
const Art = preload("res://scripts/village_art.gd")
const UI = preload("res://scripts/storybook_ui.gd")
const SOIL = preload("res://assets/storybook/soil.png")
const SONGS = [
	[0,2,4,5, 4,2,1,2, 0,1,2,0],
	[2,4,5,7, 4,5,4,2, 1,2,4,2],
	[0,1,2,4, 5,4,2,1, 2,1,0,0],
	[7,5,4,2, 4,5,7,5, 4,2,1,0],
]
const GREEN = Color("246e54")
const INK = Color("603b1d")
const RED = Color("b13d22")
static var sounds := {}
var hud
var post: ValleyPost
var keys: Array[int]
var field: Control
var label: Label
var speed: Label
var again: Button
var back: Button
var players: Array[AudioStreamPlayer] = []
var ring: StyleBoxTexture
var correct: StyleBoxTexture
var mistake: StyleBoxFlat
var progress := 0
var time := 0.0
var duration := 0.0
var misses := 0
var error_key := -1
var error_at := -10.0
var last_at := -10.0
var running := false
var fresh := false
var recording := false

func setup(owner_hud) -> void:
	hud = owner_hud
	post = hud.state.post
	keys = post.melody()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page: VBoxContainer = hud.sheet(self,1190,"风铃小径",Art.LETTER,leave,"回邮局",hud.paint.ornaments[UI.BELL])

	var line: HBoxContainer = hud.row(page)
	label = hud.label("",21,GREEN)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(label)
	speed = hud.label("",21,INK)
	line.add_child(speed)
	ring = hud.paint.surface(UI.HONEY,0,0)
	correct = hud.paint.surface(UI.GREEN,0,0)
	mistake = hud.bar_style(Color("ef9b6b"))
	field = Control.new()
	field.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	field.custom_minimum_size = Vector2(1118,442)
	field.draw.connect(paint)
	field.gui_input.connect(click_key)
	page.add_child(field)
	var footer: HBoxContainer = hud.row(page,14)
	var description: Label = hud.label("首音开始计时  ·  错音加 1 秒  ·  每日首次完成得 1 片金叶",17,INK)
	description.size_flags_horizontal = SIZE_EXPAND_FILL
	footer.add_child(description)
	again = hud.button("重新开始",restart)
	footer.add_child(again)
	back = hud.button("回邮局",leave,true)
	footer.add_child(back)
	for i in 4:
		var player := AudioStreamPlayer.new()
		player.volume_db = -13
		add_child(player)
		players.append(player)
	restart()

func leave() -> void:
	hud.action.emit("post",0)

func restart() -> void:
	progress = 0
	misses = 0
	duration = 0
	running = false
	last_at = -10.0
	error_at = -10.0
	back.text = "回邮局"
	again.text = "重新开始"
	label.add_theme_color_override("font_color",GREEN)
	label.text = "按亮起的字母键，也可以点击琴键"
	speed.text = "今日最快  %.2f 秒" % (post.best_ms/1000.0) if post.best_ms else "今天的新曲子"
	field.queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	time += delta
	if running and (DisplayServer.window_is_focused() or DisplayServer.get_name() == "headless" or recording):
		duration += delta
		speed.text = "%d / 12      %.2f 秒" % [progress,duration + misses]
	field.queue_redraw()

func rect(index: int) -> Rect2:
	var row := 0 if index < 10 else (1 if index < 19 else 2)
	var col: int = index - [0,10,19][row]
	return Rect2(45 + [0,47,103][row] + col*104, 118 + row*108, 96,91)

func click_key(event: InputEvent) -> void:
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	field.mouse_default_cursor_shape = CURSOR_ARROW
	for i in 26:
		if rect(i).has_point(event.position):
			field.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				hit(i)
			break

func hit(index: int) -> void:
	if progress == keys.size() or index < 0 or index >= 26: return
	if index != keys[progress]:
		error_at = time
		error_key = index
		if running: misses += 1
		label.text = ("错音 +1 秒    " if running else "") + "接着敲 " + KeyboardFarm.LETTERS[keys[progress]]
		label.add_theme_color_override("font_color",RED)
		return
	running = true
	last_at = time
	chime(SONGS[post.day_number % SONGS.size()][progress])
	progress += 1
	label.add_theme_color_override("font_color",GREEN)
	if progress < keys.size():
		label.text = "下一音    " + KeyboardFarm.LETTERS[keys[progress]]
		return
	running = false
	var ms := maxi(1, roundi((duration + misses) * 1000))
	fresh = not post.delivered_today()
	var best := post.best_ms == 0 or ms < post.best_ms
	var first := post.best_ms == 0
	post.finish_tune(ms)
	label.text = "一曲完成！" + ("  金叶 +1" if first else ("  今日新纪录" if best else "  再试一次吧"))
	speed.text = "%.2f 秒    ·    个人最快 %.2f 秒" % [ms/1000.0,post.record_ms/1000.0]
	again.text = "再弹一遍"
	back.text = "拆开来信" if fresh else "回邮局"
	hud.action.emit("tune_end",0)

func chime(note: int) -> void:
	if not hud.state.sound or DisplayServer.get_name() == "headless": return
	if not sounds.has(note):
		# 短起音和衰减的泛音模拟小风铃。每个音只合成一次。
		var wav := AudioStreamWAV.new()
		wav.mix_rate = 22050
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		var frequency := 392.0*pow(2.0, [0,2,4,7,9,12,14,16][note]/12.0)
		var data := PackedByteArray()
		data.resize(2*15435)
		for i in 15435:
			var t := i / 22050.0
			var a := TAU*frequency*t
			var gain := minf(1,t*200)*exp(-6*t)*minf(1,(.7-t)*25)
			data.encode_s16(i*2, int(21800*gain*(sin(a)+.24*sin(2.01*a)+.1*sin(3*a))))
		wav.data = data
		sounds[note] = wav
	var player := players[progress%4]
	player.stream = sounds[note]
	player.play()

func paint() -> void:
	var pulse := (sin(time * 5.0) + 1.0) * .5
	field.draw_line(Vector2(78,52),Vector2(1056,52),Color("c6a16a"),4,true)
	for i in keys.size():
		var p := Vector2(78+i*86+(i/4)*16, 52)
		var color := GREEN if i < progress else (Color("d57532") if i == progress else Color("ebd6a8"))
		field.draw_circle(p,30 if i != progress else 33 + pulse*3,color,true,-1,true)
		write(KeyboardFarm.LETTERS[keys[i]], p + Vector2(0,9), 26, Color("fffbe8") if i <= progress else INK)
	for index in 26:
		var key := rect(index)
		var active := progress < keys.size() and index == keys[progress]
		var wrong := error_key == index and time-error_at < .32
		if wrong: key.position.x += sin((time-error_at)*52)*6
		if active:
			key.position.y -= 4+4*pulse
			field.draw_style_box(ring,key.grow(5))
		if progress > 0 and index == keys[progress-1] and time-last_at < .3:
			key.position.y += 8*sin((time-last_at)*PI/.30)
			for j in 6:
				var r := (time-last_at)/.3
				var p := key.get_center()+Vector2.from_angle(j*TAU/6)*r*78
				field.draw_circle(p, 6*(1-r),GREEN)
		if active or wrong:
			field.draw_style_box(mistake if wrong else correct,key)
		else:
			field.draw_texture_rect(SOIL,key,false,Color(1,.96,.88,.84))
		write(KeyboardFarm.LETTERS[index],key.get_center()+Vector2(0,9),38,Color.WHITE if active else INK)
		if active:
			var p := key.get_center()+Vector2(31,-33)
			field.draw_circle(p,14,Color("ffdc72"),true,-1,true)
			write(str(progress+1),p+Vector2(0,6),16,INK)

func write(text_: String, at: Vector2, point_size: int, color: Color) -> void:
	field.draw_string(hud.body_font,at-Vector2(42,0),text_,HORIZONTAL_ALIGNMENT_CENTER,84,point_size,color)
