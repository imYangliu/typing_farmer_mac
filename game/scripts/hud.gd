class_name ValleyHUD
extends CanvasLayer

signal fishing_input_reset
signal action(name_: String, value: int)
const Art = preload("res://scripts/village_art.gd")
const UI = preload("res://scripts/storybook_ui.gd")
var paint := UI.new()
var dashboard: Control
var medium_font: Font
const Pages = preload("res://scripts/valley_pages.gd")
var board = preload("res://scripts/storybook_farm.gd").new()
var pages = Pages.new()
const PostalPage = preload("res://scripts/post_page.gd")
const Bells = preload("res://scripts/post_bells.gd")
var post_page
var bells
var post_button: Button
var nav_buttons: Array[Button] = []
var compact_button: Button
var music: FarmMusic
var music_status: Label
var music_slider: HSlider
var root: Control
var state: ValleyState
var body_font: Font
var icon_sheet: Texture2D
var paper_mode: bool = false
var coin_label: Label
var quest_title: Label
var quest_detail: Label
var quest_button: Button
var welcome_keys: Array[Button] = []
var seed_buttons: Array[Button] = []
var plant_all_button: Button
var harvest_button: Button
var inventory_button: Button
var time_button: Button
var key_button: Button
var heat_button: Button
var tool_caption: Label
var typing_label: Label
var typing_bar: ProgressBar
var toast_label: Label
var toast_panel: PanelContainer
var toast_time: float = 0.0
var tooltip: PanelContainer
var tooltip_label: Label
var tooltip_bar: ProgressBar
var hover_tip: PanelContainer
var hover_text: Label
var hovered_control: Control
var hover_time: float = 0.0
var modal: Control
var modal_kind: String = ""
var order_buttons: Array[Button] = []
var delivery_button: Button
var requirement_label: Label
var page_updates: Array[Callable] = []
var offer_labels: Array[Label] = []
var mill_stock: Label
var mill_progress: ProgressBar
var mill_status: Label
var mill_buttons: Array[Button] = []
var settings_status: Label
var previous_coins: int = -1
var previous_order: int = -1
var compact_mode: bool = false
var demo_mode: bool = false
var input_status: String = "游戏内打字即可生长"
var dark: Color = Color("35291e")
var cream: Color = Color("fff1cf")
var muted: Color = Color("c7c4a3")
var gold: Color = Color("e9bb69")

func heading(text_: String, points := 34, ink := UI.INK) -> Label:
	var item := label(text_,points,ink)
	item.add_theme_font_override("font",UI.BRUSH)
	return item

func label(text_: String, size_: int = 18, color: Color = cream) -> Label:
	var l = Label.new()
	l.text = text_
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_font_override("font", medium_font if size_ >= 20 else body_font)
	if paper_mode:
		if color == muted: color = UI.NOTE
		elif color == gold: color = Color("95501e")
		elif color == cream: color = UI.INK
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func button(text_: String, callable_: Callable, accent: bool = false) -> Button:
	var b = Button.new()
	b.text = text_
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skin(b, accent)
	b.add_theme_font_override("font",medium_font)
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(callable_)
	return b

func skin(b: Button, accent: bool) -> void:
	paint.face(b, UI.GREEN if accent else UI.PAPER)

func signboard(b: Button, width: float, height := 65, active := false) -> void:
	b.custom_minimum_size = Vector2(width,height)
	b.add_theme_font_override("font",UI.BRUSH)
	b.add_theme_font_size_override("font_size",25)
	paint.face(b,UI.GREEN if active else UI.HONEY,20,9)

func page_tab(b: Button, active: bool) -> void:
	# 未选中的页签只显示墨字。选中时盖上绿色签条。
	paint.face(b, UI.GREEN if active else UI.PAPER,13,10)
	if not active:
		var ink := StyleBoxEmpty.new()
		ink.set_content_margin_all(10)
		b.add_theme_stylebox_override("normal",ink)
	b.custom_minimum_size.y = 47

func note(parent: Control, text_: String) -> void:
	# 留住图标的完整操作说明，指向时显示。
	parent.set_meta("hint",text_)
	parent.mouse_entered.connect(func(): hovered_control = parent; hover_time = 0)
	parent.mouse_exited.connect(func():
		if hovered_control == parent: hovered_control = null)

func illustrated(parent: Node, index: int, width: int) -> TextureRect:
	var picture = Art.picture(Art.texture(index), width, width)
	parent.add_child(picture)
	return picture

func paper(parent: Node, selected := false, padding := 16) -> PanelContainer:
	var p := PanelContainer.new()
	# 只在选择、完成等有含义的地方着色，让插图直接落在书页上。
	var box := StyleBoxFlat.new()
	box.bg_color = Color("bfd9aa",.40) if selected else Color.TRANSPARENT
	box.set_corner_radius_all(13)
	box.set_content_margin_all(padding)
	p.add_theme_stylebox_override("panel",box)
	parent.add_child(p)
	return p

func sheet(parent: Control, width: int, title: String, art: int, back: Callable, dismiss_text := "关闭", symbol: Texture2D = null) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color("15291f",.51)
	parent.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			back.call())
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	var box := paint.surface(UI.JOURNAL,29,22)
	panel.add_theme_stylebox_override("panel",box)
	center.add_child(panel)
	# 刚翻开的书页有一段短促的落定动作。同页刷新时保持原位。
	if parent == modal and modal.modulate.a < 1.0:
		center.position.y += 17
		center.create_tween().tween_property(center,"position:y",0.0,.23).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	var v := stack(panel,12)
	if title.is_empty(): return v
	var header := row(v, 10)
	header.add_child(Art.picture(symbol if symbol else Art.texture(art),66,66))
	header.add_child(heading(title,39))
	var filler := Control.new()
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(filler)
	var back_button := button(dismiss_text,back)
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_button.custom_minimum_size.x = 98
	header.add_child(back_button)
	paint.rule(v)
	return v

func panel_at(parent: Control, rect: Rect2, kind := UI.PAPER) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel",paint.surface(kind,17,12))
	parent.add_child(p)
	return p

func stack(parent: Node, spacing: int = 8) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", spacing)
	parent.add_child(v)
	return v

func row(parent: Node, spacing: int = 10) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", spacing)
	parent.add_child(h)
	return h

func icon_texture(index: int) -> AtlasTexture:
	var texture = AtlasTexture.new()
	texture.atlas = icon_sheet
	# 原图每列 256 像素。各行的留白不同，取出居中的方形图标。
	var top: int = [63,383,711][index/4]
	texture.region = Rect2((index%4)*256, top, 256,256)

	texture.filter_clip = true
	return texture

func icon(parent: Control, index: int, rect: Rect2) -> TextureRect:
	var picture = TextureRect.new()
	picture.texture = icon_texture(index)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.position = rect.position
	picture.size = rect.size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture

func slot(index: int, text_: String, callable_: Callable, size_: int = 64) -> Button:
	var b = Button.new()
	b.custom_minimum_size = Vector2(size_, size_)
	b.size = b.custom_minimum_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	note(b,text_)
	paint.face(b,UI.PAPER,0,0)
	var art = icon(b,index,Rect2(2,1,size_-4,size_-4))
	b.set_meta("art", art)
	var badge := label("",15,UI.INK)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.position = Vector2(0, size_ - 23)
	badge.size = Vector2(size_, 20)
	b.add_child(badge)
	b.set_meta("badge",badge)
	b.pressed.connect(callable_)
	return b

func mark_tool(b: Button, active: bool) -> void:
	if b.get_meta("selected",false) == active: return
	b.set_meta("selected",active)
	paint.face(b,UI.GREEN if active else UI.PAPER,0,0)

func button_icon(b: Button, image: Texture2D, width := 32) -> void:
	b.icon = image
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.add_theme_constant_override("icon_max_width", width)
	b.add_theme_constant_override("h_separation", 8)

func setup(model: ValleyState) -> void:
	state = model
	pages.hud = self
	icon_sheet = load("res://assets/storybook/ui-icons.png")

	if DisplayServer.get_name() == "headless":
		# 无窗口的 macOS 构建机可能读不到系统字体，布局测试用仓库内的中文字形。
		var bundled: FontFile = preload("res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
		for font: FontFile in [bundled, UI.BRUSH]:
			font.allow_system_fallback = false
		body_font = bundled
		medium_font = bundled
	else:
		var regular := SystemFont.new()
		regular.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "sans-serif"])
		var medium := SystemFont.new()
		medium.font_names = regular.font_names
		medium.font_weight = 600
		body_font = regular
		medium_font = medium
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme_ = Theme.new()
	theme_.default_font = body_font
	theme_.default_font_size = 18
	root.theme = theme_
	add_child(root)

	board.state = state
	board.font = body_font
	root.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 翻开手账时把农场控制条收起来，田地仍一直留在背景里。
	dashboard = Control.new()
	dashboard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dashboard)
	dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nav_specs := [
		["磨坊", "mill", Art.texture(Art.MILL),150],
		["溪边钓鱼", "pond", Art.texture(Art.ROD),251],
		["按键热力图", "statistics",paint.ornaments[UI.KEY],204]]
	var x := 376
	for spec in nav_specs:
		var b := button(spec[0], func(): action.emit(spec[1], 0))
		b.position = Vector2(x, 24)
		signboard(b,spec[3])
		b.add_theme_font_size_override("font_size",23)
		button_icon(b,spec[2],42)
		paint.hang(dashboard,b.position,spec[3])
		dashboard.add_child(b)
		nav_buttons.append(b)
		x += spec[3]+12
	compact_button = button("小窗置顶", func(): action.emit("compact", 0))
	button_icon(compact_button,paint.ornaments[UI.PIN],38)
	compact_button.position = Vector2(1043,28)
	compact_button.custom_minimum_size = Vector2(166,58)
	dashboard.add_child(compact_button)
	nav_buttons.append(compact_button)

	# 两只青鸟和委托内容共用一张可点的信笺。
	quest_button = button("",func(): action.emit("orders",0))
	note(quest_button,"溪谷来信")
	quest_button.position = Vector2(24,15)
	quest_button.size = Vector2(328,86)
	dashboard.add_child(quest_button)
	var delivery := Art.picture(Art.texture(Art.LETTER),84,84)
	delivery.position = Vector2(3,-1)
	quest_button.add_child(delivery)
	quest_title = heading("",27)
	quest_title.position = Vector2(96,10)
	quest_detail = label("",16,UI.NOTE)
	quest_detail.position = Vector2(96,47)
	quest_button.add_child(quest_title)
	quest_button.add_child(quest_detail)
	var purse := panel_at(dashboard,Rect2(1231,28,184,58),UI.WALNUT)
	var money := row(purse,7)
	money.alignment = BoxContainer.ALIGNMENT_CENTER
	money.add_child(Art.picture(icon_texture(1),45,45))
	coin_label = label("",25,UI.WHITE)
	coin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	money.add_child(coin_label)

	# 木制工具盘。把种子和收获工具分成两组。
	var belt := panel_at(dashboard,Rect2(370,776,700,105),UI.WALNUT)
	belt.add_theme_stylebox_override("panel",paint.surface(UI.WALNUT,18,14))
	var tools := row(belt,8)
	tools.alignment = BoxContainer.ALIGNMENT_CENTER

	for i in range(4):
		var b = slot(2, "", func(): action.emit("seed", i),74)
		var crop_icon := AtlasTexture.new()
		crop_icon.atlas = board.CROPS
		crop_icon.region = board.sprite_region(board.crop_id(i, 1.0))
		var crop_art: TextureRect = b.get_meta("art")
		crop_art.texture = crop_icon
		crop_art.size = Vector2(64,54)
		crop_art.position = Vector2(5,0)
		crop_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tools.add_child(b)
		seed_buttons.append(b)

	var pause := Control.new()
	pause.custom_minimum_size.x = 9
	tools.add_child(pause)
	plant_all_button = slot(2, "一键播种 · 为全部空田种上当前作物", func(): action.emit("plant_all", 0),74)
	var sprout_icon := AtlasTexture.new()
	sprout_icon.atlas = board.CROPS
	sprout_icon.region = board.sprite_region(0)
	var pa_art: TextureRect = plant_all_button.get_meta("art")
	pa_art.texture = sprout_icon
	pa_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	(plant_all_button.get_meta("badge") as Label).text = "全种"
	tools.add_child(plant_all_button)

	harvest_button = slot(2, "收获全部成熟作物（也可直接敲对应键或划过收割）", func(): action.emit("harvest_all", 0),74)
	tools.add_child(harvest_button)
	inventory_button = slot(3, "仓库 · 查看与出售多余收成", func(): action.emit("inventory", 0),74)
	tools.add_child(inventory_button)
	for item in [plant_all_button,harvest_button,inventory_button]:
		var pic: TextureRect = item.get_meta("art")
		pic.position = Vector2(7,1)
		pic.size = Vector2(60,52)
	tools.add_child(slot(4, "建设 · 修复水车、扩建数字键与阿麦小包", func(): action.emit("build", 0),74))

	tool_caption = label("",18,UI.INK)
	tool_caption.position = Vector2(346,738)
	tool_caption.size = Vector2(748,32)
	tool_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tool_caption.add_theme_constant_override("outline_size",5)
	dashboard.add_child(tool_caption)

	var extras := panel_at(dashboard,Rect2(1120,805,294,76),UI.WALNUT)
	extras.add_theme_stylebox_override("panel",paint.surface(UI.WALNUT,13,11))
	var utility := row(extras,8)
	utility.alignment = BoxContainer.ALIGNMENT_CENTER
	heat_button = slot(6, "农田热力叠加 · 在键帽上显示常用键频率", func(): action.emit("heatmap_overlay", 0),56)
	utility.add_child(heat_button)
	time_button = slot(7,"时光 · 切换昼夜", func(): action.emit("time",0),56)
	utility.add_child(time_button)
	key_button = slot(8,"显示 / 隐藏农田键位",func(): action.emit("keys",0),56)
	utility.add_child(key_button)
	utility.add_child(slot(9,"设置与权限",func(): action.emit("settings",0),56))

	post_button = button("", func(): action.emit("post",0))
	post_button.position = Vector2(26,730)
	post_button.custom_minimum_size = Vector2(278,62)
	button_icon(post_button,paint.ornaments[UI.SEAL],46)
	dashboard.add_child(post_button)
	var sprout := slot(5,"照料作物 · 每 120 次打字积攒 1 次，上限 5 次",func(): action.emit("care",0),64)
	sprout.position = Vector2(27,811)
	dashboard.add_child(sprout)
	var flow_card := panel_at(dashboard,Rect2(96,811,231,64))
	flow_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flow_stack = stack(flow_card, 4)
	flow_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	typing_label = label("", 16, UI.INK)
	flow_stack.add_child(typing_label)
	typing_bar = ProgressBar.new()
	typing_bar.custom_minimum_size = Vector2(184, 10)
	typing_bar.show_percentage = false
	var track = StyleBoxFlat.new()
	track.bg_color = Color("e5d5b0")
	track.set_corner_radius_all(4)
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color("6db86a")
	fill.set_corner_radius_all(4)
	typing_bar.add_theme_stylebox_override("background", track)
	typing_bar.add_theme_stylebox_override("fill", fill)
	typing_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow_stack.add_child(typing_bar)

	toast_panel = panel_at(dashboard,Rect2(411,107,618,56))
	toast_label = label("",18,UI.INK)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_panel.add_child(toast_label)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false

	tooltip = panel_at(dashboard, Rect2(0,0,248,59))
	var tip_style := paint.surface(UI.PAPER,15,10)
	tooltip.add_theme_stylebox_override("panel",tip_style)

	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = stack(tooltip, 4)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_label = label("",17,UI.INK)
	# 纸签按内容重算大小，允许换行会让最小宽度缩到只剩进度条的宽度。
	tooltip_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.add_child(tooltip_label)
	tooltip_bar = ProgressBar.new()
	tooltip_bar.show_percentage = false
	tooltip_bar.custom_minimum_size.y = 5
	tooltip_bar.add_theme_stylebox_override("background", bar_style(Color("ddcaa1")))
	tooltip_bar.add_theme_stylebox_override("fill", bar_style(Color("549067")))
	tooltip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(tooltip_bar)
	tooltip.visible = false

	hover_tip = panel_at(dashboard,Rect2(0,0,220,46))
	hover_tip.add_theme_stylebox_override("panel", tip_style)
	hover_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_text = label("",17,UI.INK)
	hover_tip.add_child(hover_text)
	hover_tip.visible = false
	refresh()

func refresh() -> void:
	pages.refresh()
	if is_instance_valid(post_page): post_page.refresh()
	var unread := state.post.unread >= 0
	var mail := state.post
	# 主画面只提醒最接近完成的目标，不用反复打开邮局查数量。
	var prompt := "今日任务"
	if unread: prompt = "拆信"
	elif mail.delivered_today(): prompt = "%d / 3" % mail.done_count()
	elif mail.keys + mail.harvests > 0:
		if mail.keys*mail.harvest_target() > mail.harvests*mail.key_target():
			prompt = "再敲 %d 次" % (mail.key_target()-mail.keys)
		else:
			prompt = "再收 %d 块" % (mail.harvest_target()-mail.harvests)
	post_button.text = "四季邮局  ·  " + prompt
	if post_button.get_meta("unread",false) != unread:
		post_button.set_meta("unread",unread)
		skin(post_button,unread)
		pulse(post_button)
	if is_instance_valid(music_status) and music != null:
		music_status.text = "正在播放：" + music.title if state.music_enabled else "背景音乐已关闭"
	var found: int = 12 - state.fishing.collection.count(0)
	nav_buttons[1].text = "溪边钓鱼  %d/12" % found if found > 0 else "溪边钓鱼"
	coin_label.text = str(state.coins)
	if previous_coins >= 0 and previous_coins != state.coins:
		pulse(coin_label)
	previous_coins = state.coins
	compact_button.text = "退出小窗" if compact_mode else "小窗置顶"
	if compact_button.get_meta("compact", false) != compact_mode:
		compact_button.set_meta("compact", compact_mode)
		skin(compact_button, compact_mode)

	var order = state.active_order()
	quest_title.text = order.name
	var lines: PackedStringArray = []
	for i in range(3):
		if order.need[i] > 0:
			lines.append("%s %d/%d" % [ValleyState.CROPS[i].name, mini(state.inventory[i], order.need[i]), order.need[i]])
	if order.flour > 0:
		lines.append("面粉 %d/%d" % [mini(state.flour, int(order.flour)), order.flour])
	if order.quality > 0:
		lines.append("优质麦 %d/%d" % [mini(int(state.quality[0]), int(order.quality)), order.quality])
	quest_detail.text = "  ·  ".join(lines)
	quest_detail.add_theme_color_override("font_color", Color("955221") if state.order_ready() else Color("73542d"))
	if state.order_choice < 0:
		quest_detail.text = "集市金币 / 面包房建设"
		if state.order_index == 0:
			quest_detail.text = "6 份新麦已齐 · 打开来信" if state.inventory[0] >= 6 else "收集小麦 %d/6  ·  敲成熟的键" % state.inventory[0]
	elif order.quality > 0:
		quest_detail.text = "优质麦 %d/%d · 面粉 %d/%d" % [mini(int(state.quality[0]), int(order.quality)), order.quality, mini(state.flour, int(order.flour)), order.flour]
	if state.order_ready():
		quest_detail.text = "收成齐了 · 点信件交付"
	quest_button.set_meta("hint", "订单已备齐 · 点开信件交付" if state.order_ready() else "溪谷来信 · 查看需求与奖励")
	if quest_button.get_meta("ready",false) != state.order_ready():
		quest_button.set_meta("ready",state.order_ready())
		quest_button.add_theme_stylebox_override("normal",paint.surface(UI.PAPER,16,11,Color("ffedb4") if state.order_ready() else Color.WHITE))
	previous_order = state.order_index

	var ripe: int = 0
	var empty_count: int = 0
	for i in range(state.plot_count()):
		if state.plots[i].crop == -1: empty_count += 1
		elif state.plots[i].crop >= 0 and state.plots[i].crop < 3 and state.plots[i].growth >= 1: ripe += 1
	(harvest_button.get_meta("badge") as Label).text = str(ripe) if ripe > 0 else ""
	harvest_button.disabled = ripe == 0
	(harvest_button.get_meta("art") as TextureRect).modulate.a = 1.0 if ripe > 0 else 0.4
	harvest_button.set_meta("hint", "收获 %d 块成熟农田" % ripe if ripe > 0 else "还没有成熟作物 · 打字或浇水加速生长")

	plant_all_button.disabled = empty_count == 0 or state.selected == 3
	(plant_all_button.get_meta("art") as TextureRect).modulate.a = 1.0 if not plant_all_button.disabled else 0.4
	plant_all_button.set_meta("hint", "一键种满 %d 块空田（%s）" % [empty_count, ValleyState.CROPS[mini(2, state.selected)].name] if empty_count > 0 else "农田已种满")

	for i in range(4):
		var unlocked: bool = state.flowers_unlocked if i == 3 else i < state.unlocked_crops()
		var b = seed_buttons[i]
		b.disabled = not unlocked
		var active := state.selected == i and not state.care_mode
		if b.get_meta("seed_active",false) != active:
			b.set_meta("seed_active",active)
			paint.face(b,UI.GREEN if active else UI.PAPER,0,0)
			(b.get_meta("badge") as Label).add_theme_color_override("font_color",UI.WHITE if active else UI.INK)
		(b.get_meta("art") as TextureRect).modulate = Color.WHITE if unlocked else Color(0.5, 0.5, 0.5, 0.5)
		(b.get_meta("badge") as Label).text = ("免费" if i == 0 else "%d金" % ValleyState.CROPS[i].cost) if unlocked else "锁定"
		b.set_meta("hint", ValleyState.CROPS[i].name + (" · 点击选择，点空田或按住划过播种" if unlocked else " · 完成前面的订单解锁"))

	tool_caption.text = ValleyState.CROPS[state.selected].name + "种子   ·   划过空田播种，敲键收获续种"
	if not state.auto_replant: tool_caption.text = tool_caption.text.trim_suffix("续种")
	if state.selected == 3:
		tool_caption.text = "花圃   ·   种在空田照料邻田，点花圃退回 12 金币"
	if state.care_mode:
		tool_caption.text = "照料 %d / 5 · 点击嫩苗消耗 1 次 · 选择种子退出照料" % state.care_charges
	seed_buttons[3].set_meta("hint", "花圃 · 邻田半程生长受益，收获含 1 份优质作物" if state.flowers_unlocked else "花圃 · 完成诺拉的第一份委托解锁")

	var total: int = int(state.inventory[0] + state.inventory[1] + state.inventory[2]) + state.flour
	(inventory_button.get_meta("badge") as Label).text = str(total) if total > 0 else ""
	mark_tool(key_button,state.show_keys)
	mark_tool(heat_button,board.heatmap_overlay)
	(time_button.get_meta("art") as TextureRect).texture = icon_texture(11 if board.night else 7)
	tool_caption.visible = not compact_mode
	tool_caption.add_theme_color_override("font_color", cream if board.night else dark)
	tool_caption.add_theme_color_override("font_outline_color", Color("133f3c") if board.night else Color("fff8e5"))

	refresh_orders()
	refresh_mill()
	for update_page in page_updates: update_page.call()

func pulse(control: Control) -> void:
	if control.has_meta("pulse"):
		var old = control.get_meta("pulse")
		if old is Tween and old.is_valid(): old.kill()
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * 1.16
	var tween = create_tween()
	tween.tween_property(control, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD)
	control.set_meta("pulse", tween)

func show_toast(text_: String, duration: float = 3.2) -> void:
	toast_label.text = text_
	toast_panel.visible = true
	toast_time = duration

func update(delta: float, hovered: int) -> void:
	toast_time -= delta
	toast_panel.visible = toast_time > 0 and modal_kind == ""
	typing_bar.value = state.flow_meter * 100.0
	var fill_box: StyleBoxFlat = typing_bar.get_theme_stylebox("fill")
	if fill_box != null:
		fill_box.bg_color = Color("e8a838") if state.flow_active else Color("6db86a")
	if state.flow_active:
		typing_label.text = "丰收心流 · 生长 +50%% · 照料 %d/5" % state.care_charges
	else:
		typing_label.text = "心流 %d%% · 照料 %d/5" % [int(state.flow_meter * 100), state.care_charges]

	hover_time += delta
	hover_tip.visible = is_instance_valid(hovered_control) and modal_kind == "" and hover_time > 0.18
	if hover_tip.visible:
		hover_text.text = str(hovered_control.get_meta("hint", ""))
		hover_tip.reset_size()
		var rect = hovered_control.get_global_rect()
		hover_tip.position = Vector2(clampf(rect.get_center().x - hover_tip.size.x / 2, 12, 1428 - hover_tip.size.x), rect.position.y - hover_tip.size.y - 10)
		if hover_tip.position.y < 12: hover_tip.position.y = rect.end.y + 10

	tooltip.visible = hovered >= 0 and modal_kind == "" and not hover_tip.visible
	if tooltip.visible:
		var p: Dictionary = state.plots[hovered]
		var tile_rect: Rect2 = board.field(hovered)
		var hint: String
		if hovered >= state.plot_count():
			hint = "待开垦 · 建设中解锁"
		elif p.crop < 0:
			hint = "花圃 · 绿框内邻田受益" if state.selected == 3 else "点此播种 · " + ValleyState.CROPS[state.selected].name
		elif p.crop == 3:
			hint = "花圃 · 点击收起退回 12 金"
		elif p.growth >= 1:
			hint = "%s 成熟！点击或敲 %s 键收割" % [ValleyState.CROPS[p.crop].name, KeyboardFarm.LABELS[hovered]]
		else:
			hint = "%s %d%% · 敲 %s 键加速" % [ValleyState.CROPS[p.crop].name, int(p.growth * 100), KeyboardFarm.LABELS[hovered]]
		tooltip_bar.value = p.growth * 100
		tooltip_bar.visible = p.crop >= 0 and p.crop < 3
		if tooltip_bar.visible:
			if float(p.get("flower_care", 0)) >= 0.49999:
				hint += " · ★优质"
			elif state.flower_supported(hovered):
				hint += " · 花照料 %d%%" % mini(50, int(float(p.get("flower_care", 0)) * 100))
		tooltip_label.text = hint
		tooltip.reset_size()
		tooltip.position = Vector2(
			clampf(tile_rect.get_center().x - tooltip.size.x * 0.5, 14, 1426 - tooltip.size.x),
			clampf(tile_rect.position.y - tooltip.size.y - 10, 86, 700)
		)

func dismiss() -> void:
	if modal_kind == "bells":
		bells.leave()
	elif modal_kind == "pond" and pages.pond.journal.visible:
		pages.pond.close_book()
	else:
		close_modal()

func close_modal() -> void:
	# 用 Esc 或点页外跳过也算读过，以免收完后再提示收第一批小麦。
	if modal_kind == "help": state.help_seen = true
	if is_instance_valid(pages.pond) and pages.pond.haul > 0:
		board.creek_breeze()
		show_toast("带回 %d 条溪鱼  ·  +%d 金币  ·  溪风已滋润农田" % [pages.pond.haul, pages.pond.earnings], 3.8)
	if modal_kind == "pond":
		state.fishing.clear_result()
		# 返回时让水面短暂留在背景上方，原操作层立即失效。
		var scene := TextureRect.new()
		scene.texture = pages.pond.water.scenery()
		scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(scene)
		scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var exit := scene.create_tween()
		exit.tween_property(scene, "modulate:a", 0.0, .24)
		exit.tween_callback(scene.queue_free)
	board.visible = true
	dashboard.show()
	fishing_input_reset.emit()
	state.fishing.holding = false
	music_status = null
	music_slider = null
	pages.clear()
	post_page = null
	bells = null
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
	modal_kind = ""
	hovered_control = null
	order_buttons.clear()
	welcome_keys.clear()
	delivery_button = null
	requirement_label = null
	page_updates.clear()
	offer_labels.clear()
	mill_status = null
	mill_progress = null
	mill_stock = null
	mill_buttons.clear()
	settings_status = null

func show_modal(kind: String, page := 0) -> void:
	var animate := modal_kind != kind
	close_modal()
	modal_kind = kind
	dashboard.hide()
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(modal)
	paper_mode = true
	# 仅在跨场景时淡入。切换选项时保持原位，避免反复闪屏。
	if animate:
		modal.modulate.a = 0
		var entrance := modal.create_tween()
		entrance.tween_property(modal, "modulate:a", 1.0, .29 if kind == "pond" else .14).set_trans(Tween.TRANS_SINE)
		if kind == "pond": entrance.tween_callback(board.hide)
	if kind == "post":
		post_page = PostalPage.new()
		modal.add_child(post_page)
		post_page.setup(self,page)
		paper_mode = false
		return
	if kind == "bells":
		bells = Bells.new()
		modal.add_child(bells)
		bells.setup(self)
		paper_mode = false
		return
	if kind == "pond":
		pages.pond_panel(modal)
		paper_mode = false
		return
	var specs: Dictionary = {
		"statistics": [1220, "按键热力图", Art.FIELD],
		"orders": [980, "溪谷来信", Art.LETTER],
		"mill": [750, "水车磨坊", Art.MILL],
		"build": [790, "农场建设", Art.HOME],
		"inventory": [830, "收成仓库", Art.CRATE],
		"settings": [730, "农场设置", Art.HOME],
		"help": [1040, "", Art.AMAI]
	}
	var spec: Array = specs[kind]
	var v := sheet(modal, spec[0], spec[1], spec[2], close_modal)
	match kind:
		"statistics": pages.statistics_panel(v)
		"orders": order_panel(v)
		"mill": mill_panel(v)
		"build": build_panel(v)
		"inventory": inventory_panel(v)
		"settings": settings_panel(v)
		"help": help_panel(v)
	paper_mode = false

func paragraph(v: Node, text_: String, size: int = 16) -> void:
	var l = label(text_, size, muted)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)

func crop_picture(parent: Node, crop: int, size_: int = 40) -> TextureRect:
	var picture = TextureRect.new()
	var texture = AtlasTexture.new()
	texture.atlas = board.CROPS
	texture.region = board.sprite_region(board.crop_id(crop, 1.0))
	texture.filter_clip = true
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(size_, size_)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture

func order_requirements(order: Dictionary) -> String:
	var parts: PackedStringArray = []
	for c in range(3):
		if order.need[c] > 0:
			parts.append("%s %d/%d" % [ValleyState.CROPS[c].name, mini(state.inventory[c], order.need[c]), order.need[c]])
	if order.flour > 0: parts.append("面粉 %d/%d" % [mini(state.flour, order.flour), order.flour])
	var text_ := "  ·  ".join(parts)
	if order.quality > 0:
		text_ += "\n其中优质麦 %d/%d" % [mini(state.quality[0], order.quality), order.quality]
	return text_

func centered_label(parent: Control, text_: String, size_: int = 18, ink := Color("55391e")) -> Label:
	var item := label(text_, size_, ink)
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(item)
	return item

func line_item(parent: Node, art: int, title: String, detail: String, height := 84) -> HBoxContainer:
	var h := row(paper(parent, false, 4),14)
	illustrated(h, art, height)
	var copy := stack(h, 5)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_child(heading(title,28))
	paragraph(copy, detail, 17)
	return h

func order_panel(v: VBoxContainer) -> void:
	var summary := row(v)
	var route := label("挑一份委托，交付前可以改选。", 18, muted)
	route.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_child(route)
	summary.add_child(label("面包房建设   %d / 3" % state.bakery_stage, 18, Color("337354")))
	var cards := row(v, 16)
	var offers := state.order_offers()
	for i in 2:
		if i > 0: paint.rule(cards,true)
		var chosen := state.order_choice == i
		var card := paper(cards, chosen, 18)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var content := stack(card, 11)
		var order: Dictionary = offers[i]
		var sender := row(content, 12)
		illustrated(sender, Art.MARKET if i == 0 else Art.NORA, 121)
		var intro := stack(sender, 5)
		intro.alignment = BoxContainer.ALIGNMENT_CENTER
		intro.add_child(label("溪谷集市" if i == 0 else "面包师诺拉", 17, muted))
		intro.add_child(heading(order.name,30))
		var price := row(intro, 4)
		price.add_child(Art.picture(icon_texture(1), 29, 29))
		price.add_child(label("%d 金币" % order.reward, 21, gold))
		var description := label(order.description, 17, muted)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size.y = 60
		content.add_child(description)
		var need := label(order_requirements(order), 18)
		need.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		need.custom_minimum_size.y = 56
		content.add_child(need)
		offer_labels.append(need)
		var outcome := label(order.unlock, 17, Color("366f50"))
		outcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		outcome.custom_minimum_size.y = 54
		content.add_child(outcome)
		var choose := button("正在准备" if chosen else ("改选这份" if state.order_choice >= 0 else "接下委托"), func(): action.emit("choose_order", i), state.order_choice < 0)
		choose.disabled = chosen
		content.add_child(choose)
		order_buttons.append(choose)
	if state.order_choice < 0:
		centered_label(v, "两种委托都能解锁后续作物。接单后，仓库会替你留好材料。", 17, muted)
		return
	var footer := row(v, 12)
	requirement_label = label("", 18)
	requirement_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	requirement_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(requirement_label)
	if state.active_order().flour > 0:
		footer.add_child(button("去磨坊", func(): action.emit("mill", 0)))
	delivery_button = button("交付「%s」" % state.active_order().name, func(): action.emit("deliver", 0), true)
	footer.add_child(delivery_button)
	refresh_orders()

func refresh_orders() -> void:
	if offer_labels.is_empty(): return
	var offers := state.order_offers()
	for i in 2: offer_labels[i].text = order_requirements(offers[i])
	if not is_instance_valid(delivery_button): return
	var ready := state.order_ready()
	delivery_button.disabled = not ready
	var order := state.active_order()
	requirement_label.text = "材料齐了，随时可以交付。" if ready else "到农场收获材料，数字会在这里更新。"
	if order.quality > state.quality[0]:
		requirement_label.text = "让花圃陪伴小麦生长至少一半，收获优质麦。"
	if order.flour > state.flour:
		requirement_label.text = "还缺 %d 袋面粉，去磨坊看看。" % (order.flour - state.flour)
	if state.mill_batch > 0 and order.flour > state.flour:
		requirement_label.text = "正在磨粉，还要 %d 秒。" % ceili(state.mill_remaining)

func mill_panel(v: VBoxContainer) -> void:
	var chain := row(paper(v), 13)
	chain.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		if i > 0: chain.add_child(label("→", 36, gold))
		var step := stack(chain, 3)
		step.custom_minimum_size.x = 166
		if i == 0: crop_picture(step, 0, 136)
		elif i == 1: illustrated(step, Art.MILL, 136)
		else: step.add_child(Art.picture(icon_texture(10), 136, 136))
		centered_label(step, ["3 份小麦", "研磨 15 秒", "1 袋面粉"][i], 20)
	if not state.watermill:
		centered_label(v, "修好水车，就能磨面粉。全田生长速度也会提高 45%。", 18)
		var repair := button("修复水车  ·  60 金币" if state.order_index >= 1 else "完成第一份委托后解锁", func(): action.emit("watermill", 0), true)
		repair.disabled = state.order_index < 1 or state.coins < 60
		v.add_child(repair)
	else:
		mill_status = centered_label(v, "", 23, Color("306d50"))
		mill_progress = ProgressBar.new()
		mill_progress.show_percentage = false
		mill_progress.custom_minimum_size.y = 18
		mill_progress.step = .1
		mill_progress.add_theme_stylebox_override("background", bar_style(Color("ddcaa1")))
		mill_progress.add_theme_stylebox_override("fill", bar_style(Color("549067")))
		v.add_child(mill_progress)
		mill_stock = centered_label(v, "", 18, muted)
		var controls := row(v)
		for amount in [1, 3]:
			var b := button("磨 %d 袋  ·  %d 份小麦" % [amount, amount * 3], func(): action.emit("mill_start", amount), true)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			controls.add_child(b)
			mill_buttons.append(b)
		centered_label(v, "先用普通麦，保留委托所需的小麦。离开游戏也会继续研磨。", 16, muted)
		refresh_mill()
	v.add_child(button("查看委托", func(): action.emit("orders", 0)))

func bar_style(bg: Color) -> StyleBoxFlat:
	var bar := StyleBoxFlat.new()
	bar.bg_color = bg
	bar.set_corner_radius_all(10)
	return bar

func refresh_mill() -> void:
	if not is_instance_valid(mill_status): return
	var working := state.mill_batch > 0
	mill_status.text = "正在磨 %d 袋面粉  ·  还要 %d 秒" % [state.mill_batch, ceili(state.mill_remaining)] if working else "水车空闲  ·  可以放入小麦"
	mill_progress.visible = working
	if working: mill_progress.value = 100.0 * (1.0 - state.mill_remaining / (state.mill_batch * 15))
	mill_stock.text = "库存小麦 %d 份     可加工 %d 份     面粉 %d 袋" % [state.inventory[0], state.mill_available_wheat(), state.flour]
	for i in mill_buttons.size():
		mill_buttons[i].disabled = working or state.mill_available_wheat() < [3, 9][i]

func build_panel(v: VBoxContainer) -> void:
	var specs = [
		["watermill", "修复水车", "把小麦磨成面粉，全田生长加快 45%。", 60, 1, Art.MILL],
		["expanded", "开垦数字键区", "多出 10 块农田，敲数字键也能照料作物。", 110, 3, Art.FIELD],
		["helper", "阿麦的收获小包", "每 16 秒帮你收一块成熟田，按续种设置补种。", 95, 3, Art.AMAI]
	]
	var balance := centered_label(v, "", 19, Color("805021"))
	var update_balance := func(): balance.text = "已交付 %d 份委托    ·    现有 %d 金币" % [state.order_index, state.coins]
	update_balance.call()
	page_updates.append(update_balance)
	for spec in specs:
		if spec != specs.front(): paint.rule(v)
		var h := line_item(v, spec[5], spec[1], spec[2], 112)
		var owned: bool = state.get(spec[0])
		var remaining: int = spec[4] - state.order_index
		var b := button("", func(): action.emit(spec[0], 0), not owned and remaining <= 0)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size.x = 148
		var update_button := func():
			b.text = "已建成" if owned else ("再交 %d 单" % remaining if remaining > 0 else "%d 金币" % spec[3])
			b.disabled = owned or remaining > 0 or state.coins < spec[3]
		update_button.call()
		page_updates.append(update_button)
		h.add_child(b)
	v.add_child(button("去看委托", func(): action.emit("orders", 0)))

func inventory_panel(v: VBoxContainer) -> void:
	var slots := row(v, 12)
	for c in 4:
		if c > 0: paint.rule(slots,true)
		var card := paper(slots, false, 12)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var content := stack(card, 5)
		if c == 3:
			content.add_child(Art.picture(icon_texture(10), 131, 131))
		else: crop_picture(content, c, 131)
		var quantity := centered_label(content, "", 22)
		var premium := centered_label(content, "", 16, gold)
		centered_label(content, "面包房专用" if c == 3 else "%d 金币 / 份" % ValleyState.CROPS[c].price, 16, muted)
		var update_item := func():
			quantity.text = "面粉 × %d" % state.flour if c == 3 else "%s × %d" % [ValleyState.CROPS[c].name, state.inventory[c]]
			premium.text = "磨坊加工" if c == 3 else "其中优质 %d" % state.quality[c]
		page_updates.append(update_item)
	var caption := centered_label(v, "", 17, muted)
	var buttons := row(v, 12)
	buttons.add_child(button("查看委托", func(): action.emit("orders", 0)))
	buttons.add_child(button("去磨坊", func(): action.emit("mill", 0)))
	var sell := button("", func(): action.emit("sell", 0), true)
	sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(sell)
	page_updates.append(func():
		var quote := state.surplus_quote()
		caption.text = "优质作物售价翻倍。已预留委托和磨粉所需的小麦及其他材料。" if state.order_choice >= 0 else "还没有接单，出售将卖掉全部作物。面粉会留在仓库。"
		sell.disabled = quote.count == 0
		sell.text = "卖出 %d 份余粮  ·  +%d 金币" % [quote.count, quote.coins] if quote.count else "没有可卖的余粮")
	for update_page in page_updates: update_page.call()

func setting_switch(parent: Control, text_: String, enabled: bool, event: String) -> void:
	var h := row(parent)
	var title := label(text_, 19)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(title)
	var toggle := button("已开启" if enabled else "已关闭", func(): action.emit(event, 0), enabled)
	toggle.custom_minimum_size.x = 116
	h.add_child(toggle)

func settings_panel(v: VBoxContainer) -> void:
	var desktop := stack(paper(v), 9)
	var status := row(desktop)
	settings_status = label(input_status, 18, Color("306d50"))
	settings_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_child(settings_status)
	if demo_mode:
		paragraph(desktop, "在这个窗口内敲键就能种田，试玩时不会读取其他应用的按键。", 16)
	else:
		status.add_child(button("键盘权限", func(): action.emit("permission", 0)))
		paragraph(desktop, "开启后，在其他应用打字也能照料农田。只累计物理键位，不保存输入文字。", 16)
	setting_switch(desktop, "本次自动续种", state.auto_replant, "auto_replant")
	setting_switch(desktop, "小窗置顶", compact_mode, "compact")
	paint.rule(v)
	var sound := stack(paper(v), 10)
	setting_switch(sound, "背景音乐", state.music_enabled, "music_toggle")
	var music_row := row(sound, 14)
	music_status = label("正在播放 " + music.title if state.music_enabled and music != null else "背景音乐已关闭", 16, muted)
	music_row.add_child(music_status)
	music_slider = HSlider.new()
	music_slider.min_value = 0
	music_slider.max_value = 100
	music_slider.step = 1
	music_slider.value = state.music_volume * 100
	music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	music_slider.custom_minimum_size = Vector2(162, 30)
	var track := bar_style(Color("ddc28b"))
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	music_slider.add_theme_stylebox_override("slider", track)
	music_slider.add_theme_stylebox_override("grabber_area", bar_style(Color("4b916d")))
	music_slider.add_theme_stylebox_override("grabber_area_highlight", bar_style(Color("71a765")))
	var volume := label("%d%%" % music_slider.value, 17)
	volume.custom_minimum_size.x = 51
	music_slider.value_changed.connect(func(value):
		state.music_volume = value / 100.0
		volume.text = "%d%%" % value)
	music_row.add_child(music_slider)
	music_row.add_child(volume)
	setting_switch(sound, "游戏音效", state.sound, "sound")
	var actions := row(v)
	var help := button("玩法说明", func(): show_modal("help"))
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(help)
	actions.add_child(button("退出试玩" if demo_mode else "保存并退出", func(): action.emit("quit", 0)))
	centered_label(v, "退出后清空试玩进度。你的农场保持原样。" if demo_mode else "进度自动保存在这台 Mac 上，并保留一份有效备份。", 15, muted)

func help_panel(v: VBoxContainer) -> void:
	var spread := row(v,33)
	var picture := Art.picture(UI.COVER,428,535)
	spread.add_child(picture)
	paint.ornament(picture,UI.TAPE,Rect2(157,-56,116,116),5)
	var page := stack(spread,17)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	var top := row(page)
	var title := heading("欢迎来到溪谷",48)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Art.picture(paint.ornaments[UI.BUNDLE],78,77))
	paint.rule(page)
	if not state.help_seen:
		# 第一页上的麦田就可以收。点键帽和在农场上点同一块田走同一个入口。
		paragraph(page,"我是阿麦，给你捎来了一片麦田。\n你打字时，田里的作物就会跟着长大。",21)
		page.add_child(heading("第一批小麦熟啦！",32,UI.PINE))
		var demo := row(page,14)
		for i in 2:
			var key := button("",func(): action.emit("first_harvest",i))
			key.custom_minimum_size = Vector2(98,88)
			for part in ["normal","hover","pressed"]:
				var soil := StyleBoxTexture.new()
				soil.texture = board.SOIL
				soil.modulate_color = Color.WHITE if part == "normal" else Color(1.1,1.12,1)
				key.add_theme_stylebox_override(part,soil)
			var wheat := crop_picture(key,0,78)
			wheat.position = Vector2(10,-2)
			var letter := label(KeyboardFarm.LETTERS[i],21,UI.INK)
			letter.position = Vector2(10,51)
			key.add_child(letter)
			welcome_keys.append(key)
			demo.add_child(key)
		paragraph(page,"敲 Q 或 W 收麦，也可以点上面的麦子。\n回到农田，按空格就能给整片田浇水。",20)
	else:
		for hint in [
			["敲键照料农田","按空格浇水，敲成熟的键收获并续种。连续打字进入丰收心流，生长加快 50%。"],
			["给村里送货","打开左上角的来信，给集市供货或帮诺拉开面包房。修好水车还能磨面粉。"],
			["去溪边歇一会儿","空格抛竿，浮漂下沉后按住收线。张力变红就松手。每条鱼都让全田生长 15%。"]]:
			var section := stack(page,4)
			section.add_child(heading(hint[0],27,UI.PINE))
			paragraph(section,hint[1],18)
		paragraph(page,"四季邮局每天有新曲子和来信。点左下角的信箱找阿麦。",16)
	var enter := button("回农田" if state.help_seen else "去农场看看",close_modal,true)
	enter.custom_minimum_size.y = 60
	enter.add_theme_font_size_override("font_size",22)
	page.add_child(enter)
