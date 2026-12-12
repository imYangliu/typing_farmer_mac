extends RefCounted
## 原画只读。纸页、木牌和画册附件由 Godot 统一裁切，各个页面共用纹理。
const BOOK = preload("res://assets/storybook/ui-journal.png")
const SIGNS = preload("res://assets/storybook/ui-planks.png")
const THINGS = preload("res://assets/storybook/ui-trinkets.png")
const COVER = preload("res://assets/storybook/ui-welcome.png")
const BRUSH = preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const INK = Color("4b2c1c")
const PINE = Color("23533c")
const NOTE = Color("69492f")
const WHITE = Color("fffae1")
const PAPER = 0
const HONEY = 1
const GREEN = 2
const WALNUT = 3
const JOURNAL = 4
enum { DAISIES, BUNDLE, TAPE, SEAL, SPRING, SUMMER, AUTUMN, WINTER, BELL, KEY, CHECK, PIN }
# 实测四行之间的空白不等，按各自边界留 2 像素，不可以把高度直接四等分。
const CUTS := [Rect2i(49,49,926,210),Rect2i(49,288,926,210),Rect2i(49,526,926,211),Rect2i(49,764,926,212)]
const BOOK_CUT := Rect2i(26,57,1161,755)
var textures: Array[Texture2D] = []
var ornaments: Array[AtlasTexture] = []

func _init() -> void:
	# 九宫格的边距按逻辑像素计。只在初始化时做一次缩小，保持所有按钮的钉子和纸边等大。
	var signs := SIGNS.get_image()
	for i in 4:
		textures.append(cut(signs,CUTS[i],.26 if i < 3 else .42))
	textures.append(cut(BOOK.get_image(),BOOK_CUT,.68))
	for i in 12:
		var icon := AtlasTexture.new()
		icon.atlas = THINGS
		icon.region = Rect2(Vector2(i%4, i/4)*288, Vector2.ONE*288)
		icon.filter_clip = true
		ornaments.append(icon)

func cut(source: Image, area: Rect2i, scale: float) -> Texture2D:
	# 无显示器的导出包可能只载入原始纹理的尺寸，仍可进行布局与输入测试。
	if source == null or source.is_empty(): return ImageTexture.new()
	var part := source.get_region(area)
	part.resize(roundi(area.size.x*scale),roundi(area.size.y*scale), Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(part)

func surface(kind: int, x := 16, y := 11, tint := Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = textures[kind]
	box.modulate_color = tint
	var edge: int = [12,19,16,25,0][kind]
	for side in 4:
		box.set_texture_margin(side, edge)
		box.set_content_margin(side, x if side % 2 == 0 else y)
	if kind == JOURNAL:
		# 把皮封和书签留在内容外面。左上角的绿叶在原画里占了更多空间。
		for side in 4:
			box.set_texture_margin(side,[96,141,104,75][side])
			box.set_expand_margin(side,[46,15,23,47][side])
	return box

func face(b: Button, kind: int, x := 16, y := 11) -> void:
	var light := kind in [GREEN,WALNUT]
	b.add_theme_stylebox_override("normal",surface(kind,x,y))
	var hover := surface(kind,x,y, Color(1.19,1.23,1.14) if light else Color(1.05,1.07,1.04))
	hover.expand_margin_top = 2
	b.add_theme_stylebox_override("hover",hover)
	var down := surface(kind,x,y,Color(.86,.86,.82))
	down.expand_margin_top = -2
	b.add_theme_stylebox_override("pressed",down)
	b.add_theme_stylebox_override("disabled",surface(PAPER,x,y,Color("dacdb4")))
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(state, WHITE if light else INK)
	b.add_theme_color_override("font_disabled_color",Color("69533e"))

# 手册与相册里的插图已经能表达内容，只给被选中的那一格铺底色。
func sample(b: Button, selected: bool) -> void:
	for state in ["normal","hover","pressed","disabled"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(10)
		box.bg_color = Color("c9dec0",.71) if selected else Color("e7be74",.28) if state in ["hover","pressed"] else Color.TRANSPARENT
		box.set_content_margin_all(6)
		b.add_theme_stylebox_override(state,box)
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(state,PINE if selected else INK)

func ornament(parent: Control, index: int, where: Rect2, angle := 0.0) -> TextureRect:
	var view := TextureRect.new()
	view.texture = ornaments[index]
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.position = where.position
	view.size = where.size
	view.pivot_offset = where.size/2.0
	view.rotation_degrees = angle
	parent.add_child(view)
	return view

func rule(parent: Control, vertical := false) -> void:
	var line := Control.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size = Vector2(2,2)
	line.draw.connect(func():
		var edge := Vector2(0,line.size.y) if vertical else Vector2(line.size.x,0)
		line.draw_dashed_line(Vector2.ZERO, edge, Color("ad804e",.48),1.6,5.0))
	parent.add_child(line)

func hang(parent: Control, at: Vector2, width: float) -> void:
	# 绳子接在木牌两端，绘制在控件后面，不占用点按区域。
	var cords := Control.new()
	cords.position = Vector2(at.x,0)
	cords.size = Vector2(width,at.y+12)
	cords.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cords.draw.connect(func():
		for x in [16.0,width-16.0]:
			var start := Vector2(x,-2)
			var end := Vector2(x,cords.size.y)
			cords.draw_line(start,end,Color("724321"),6,true)
			cords.draw_dashed_line(start-Vector2(1,0),end-Vector2(1,0),Color("dbac64"),2,4,true))
	parent.add_child(cords)
