class_name ValleyHUD
extends CanvasLayer

signal fishing_input_reset
signal action(name_: String, value: int)
const Art = preload("res://scripts/pixel_art.gd")
const Pages = preload("res://scripts/valley_pages.gd")
var pages = Pages.new()
var nav_buttons: Array[Button] = []
var music: FarmMusic
var music_status: Label
var music_slider: HSlider
var people: FarmPeople
var walk_label: Label
var hire_buttons: Array[Button] = []
var staff_labels: Array[Label] = []
var root: Control
var state: ValleyState
var pixel_font: Font
var body_font: Font
var icon_sheet: Texture2D
var paper_mode: bool = false
var coin_label: Label
var quest_title: Label
var quest_detail: Label
var quest_button: Button
var seed_buttons: Array[Button] = []
var harvest_button: Button
var inventory_button: Button
var focus_button: Button
var key_button: Button
var tool_caption: Label
var typing_label: Label
var typing_bar: ProgressBar
var space_label: Label
var world_buttons: Array[Button] = []
var key_labels: Array[Label] = []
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
var mill_status: Label
var mill_buttons: Array[Button] = []
var settings_status: Label
var focus_label: Label
var previous_coins: int = -1
var previous_order: int = -1
var prop_hint: String = ""
var prop_anchor: Vector3
var input_status: String = "游戏内打字即可生长"
var dark: Color = Color("35291e")
var cream: Color = Color("fff1cf")
var muted: Color = Color("c7c4a3")
var gold: Color = Color("e9bb69")

func style(bg: Color, _radius: int = 0, border: Color = Color("99744b")) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(3)
	s.corner_detail = 1
	s.border_color = border
	s.set_border_width_all(2)
	s.shadow_color = Color(0.10,0.07,0.04,0.55)
	s.shadow_size = 2
	s.shadow_offset = Vector2(0,3)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

func label(text_: String, size_: int = 18, color: Color = cream) -> Label:
	var l = Label.new()
	l.text = text_
	l.add_theme_font_size_override("font_size",size_)
	l.add_theme_font_override("font",pixel_font if size_ >= 24 else body_font)
	if paper_mode:
		color = Color("82714f") if color == muted else (Color("8a501d") if color == gold else Color("493620"))
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func button(text_: String, callable_: Callable, accent: bool = false) -> Button:
	var b = Button.new()
	b.text = text_
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",style(Color("b96e3b") if accent else Color("dfc99d"),0,Color("785537")))
	b.add_theme_stylebox_override("hover",style(Color("ce8c4e") if accent else Color("f2dfb1"),0,Color("9e683a")))
	b.add_theme_stylebox_override("pressed",style(Color("8b4f2f") if accent else Color("c4a879"),0,Color("614831")))
	b.add_theme_stylebox_override("disabled",style(Color("c4b999"),0,Color("a3977a")))
	b.add_theme_color_override("font_color",cream if accent else dark)
	b.add_theme_color_override("font_hover_color",cream if accent else dark)
	b.add_theme_color_override("font_pressed_color",cream if accent else dark)
	b.add_theme_color_override("font_disabled_color",Color("7e7966"))
	b.add_theme_font_size_override("font_size",17)
	b.pressed.connect(callable_)
	return b

func panel_at(parent: Control, rect: Rect2, background: Color = Color("302b23")) -> PanelContainer:
	var p = PanelContainer.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel",style(background,0,Color("8f7047")))
	parent.add_child(p)
	return p

func stack(parent: Node, spacing: int = 8) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation",spacing)
	parent.add_child(v)
	return v

func row(parent: Node, spacing: int = 10) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation",spacing)
	parent.add_child(h)
	return h

func icon_texture(index: int) -> AtlasTexture:
	var texture = AtlasTexture.new()
	texture.atlas = icon_sheet
	# Inspect the generated atlas gutters rather than clipping to an assumed grid.
	var ys = [0,340,642,926,1254]
	var xs = [0,314,627,940,1254]
	var r: int = index/4
	texture.region = Rect2(xs[index%4],ys[r],xs[index%4+1]-xs[index%4],ys[r+1]-ys[r])
	texture.filter_clip = true
	return texture

func icon(parent: Control, index: int, rect: Rect2) -> TextureRect:
	var picture = TextureRect.new()
	picture.texture = icon_texture(index)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.position = rect.position
	picture.size = rect.size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture

func slot(index: int, text_: String, callable_: Callable, size_: int = 64) -> Button:
	var b = Button.new()
	b.custom_minimum_size = Vector2(size_,size_)
	b.size = b.custom_minimum_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_meta("hint",text_)
	b.set_meta("slot",true)
	b.add_theme_stylebox_override("normal",slot_style(false))
	b.add_theme_stylebox_override("hover",style(Color("685037"),0,Color("e6bd7c")))
	b.add_theme_stylebox_override("pressed",style(Color("8c683c"),0,Color("ffe0a0")))
	b.add_theme_stylebox_override("disabled",style(Color("37362d"),0,Color("635c46")))
	var art = icon(b,index,Rect2(3,1,size_-6,size_-6))
	b.set_meta("art",art)
	var badge = label("",12)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.position = Vector2(2,size_-20)
	badge.size = Vector2(size_-7,17)
	badge.add_theme_color_override("font_shadow_color",Color("261c16"))
	badge.add_theme_constant_override("shadow_offset_y",1)
	b.add_child(badge)
	b.set_meta("badge",badge)
	b.mouse_entered.connect(func(): hovered_control = b; hover_time = 0)
	b.mouse_exited.connect(func():
		if hovered_control == b: hovered_control = null)
	b.pressed.connect(callable_)
	return b

func slot_style(selected: bool) -> StyleBoxFlat:
	var s = style(Color("705535") if selected else Color("443829"),0,Color("f3ca7f") if selected else Color("95744b"))
	s.set_border_width_all(3 if selected else 2)
	return s

func setup(model: ValleyState) -> void:
	state = model
	pages.hud = self
	icon_sheet = load("res://assets/pixel/hud-icons.png")
	pixel_font = load("res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
	body_font = SystemFont.new()
	body_font.font_names = PackedStringArray(["PingFang SC","sans-serif"])
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme_ = Theme.new()
	theme_.default_font = body_font
	theme_.default_font_size = 18
	root.theme = theme_
	add_child(root)
	var navigation = HBoxContainer.new()
	navigation.position = Vector2(500,25)
	navigation.add_theme_constant_override("separation",8)
	root.add_child(navigation)
	for i in range(4):
		var b = button(["键盘农田","溪谷地图","按键热力图","回去工作"][i],func(): action.emit(["farm_view","atlas","statistics","idle"][i],0),i == 0)
		navigation.add_child(b)
		nav_buttons.append(b)
	# Only the current objective stays on screen; details live inside the letter.
	quest_button = slot(4,"溪谷来信 · 查看订单",func(): action.emit("orders",0),54)
	quest_button.position = Vector2(28,25)
	root.add_child(quest_button)
	var quest = panel_at(root,Rect2(90,25,232,54))
	quest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var qs = style(Color(0.15,0.16,0.12,0.90),0,Color("76694b"))
	qs.content_margin_top = 6
	qs.content_margin_bottom = 6
	quest.add_theme_stylebox_override("panel",qs)
	var q = stack(quest,1)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_title = label("",16)
	quest_detail = label("",13,muted)
	q.add_child(quest_title)
	q.add_child(quest_detail)
	var purse = panel_at(root,Rect2(1240,25,172,54))
	var money = row(purse,3)
	var coin = TextureRect.new()
	coin.texture = icon_texture(8)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size = Vector2(28,28)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	money.add_child(coin)
	coin_label = label("",24,gold)
	money.add_child(coin_label)
	var belt = panel_at(root,Rect2(414,785,612,90),Color("37291f"))
	var tools = row(belt,8)
	for i in range(4):
		var b = slot(i if i < 3 else 14,"",func(): action.emit("seed",i))
		if i == 3:
			(b.get_meta("art") as TextureRect).texture = flora_texture(7)
		tools.add_child(b)
		seed_buttons.append(b)
	harvest_button = slot(3,"收获全部成熟作物",func(): action.emit("harvest_all",0))
	tools.add_child(harvest_button)
	inventory_button = slot(5,"背包 · 查看与出售收成",func(): action.emit("inventory",0))
	tools.add_child(inventory_button)
	tools.add_child(slot(6,"建设 · 修复水车与扩建农场",func(): action.emit("build",0)))
	focus_button = slot(7,"专注 · 开始一段安静的时间",func(): action.emit("focus",0))
	tools.add_child(focus_button)
	tool_caption = label("",14,cream)
	tool_caption.position = Vector2(414,750)
	tool_caption.size = Vector2(612,30)
	tool_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tool_caption.add_theme_color_override("font_shadow_color",Color("253421"))
	tool_caption.add_theme_constant_override("shadow_offset_y",2)
	root.add_child(tool_caption)
	var utility = HBoxContainer.new()
	utility.position = Vector2(1256,829)
	utility.add_theme_constant_override("separation",8)
	root.add_child(utility)
	utility.add_child(slot(9,"时光 · 切换昼夜",func(): action.emit("time",0),44))
	key_button = slot(11,"显示 / 隐藏农田键位",func(): action.emit("keys",0),44)
	utility.add_child(key_button)
	utility.add_child(slot(10,"设置与操作说明",func(): action.emit("settings",0),44))
	var sprout = slot(13,"照料作物 · 每 120 次打字积攒 1 次，上限 5 次",func(): action.emit("care",0),40)
	sprout.position = Vector2(28,829)
	root.add_child(sprout)
	typing_label = label("",14)
	typing_label.position = Vector2(78,829)
	root.add_child(typing_label)
	typing_bar = ProgressBar.new()
	typing_bar.position = Vector2(78,854)
	typing_bar.size = Vector2(148,5)
	typing_bar.show_percentage = false
	var track = StyleBoxFlat.new()
	track.bg_color = Color("344b3e")
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color("b4d088")
	typing_bar.add_theme_stylebox_override("background",track)
	typing_bar.add_theme_stylebox_override("fill",fill)
	typing_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(typing_bar)
	typing_bar.size.y = 5
	toast_panel = panel_at(root,Rect2(465,98,510,48),Color("384333"))
	toast_label = label("",16)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_panel.add_child(toast_label)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false
	for i in range(3):
		var names = ["诺拉 · 选择委托与建设面包房","磨坊 · 小麦加工成面粉","阿麦 · 摸摸它"]
		var b = slot([4,6,12][i],names[i],func(): action.emit(["orders","mill","pet"][i],0),36)
		root.add_child(b)
		world_buttons.append(b)
	for i in range(KeyboardFarm.TOTAL_COUNT):
		var l = label(ValleyState.KEYS[i],13,Color("ebe0b5"))
		l.add_theme_color_override("font_shadow_color",Color("453b27"))
		l.add_theme_constant_override("shadow_offset_y",2)
		root.add_child(l)
		key_labels.append(l)
	space_label = label("SPACE",12,Color("d4e3c3"))
	root.add_child(space_label)
	tooltip = panel_at(root,Rect2(0,0,280,65))
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = stack(tooltip,5)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_label = label("",15)
	tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(tooltip_label)
	tooltip_bar = ProgressBar.new()
	tooltip_bar.show_percentage = false
	tooltip_bar.custom_minimum_size.y = 5
	tooltip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(tooltip_bar)
	tooltip.visible = false
	hover_tip = panel_at(root,Rect2(0,0,240,44))
	hover_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_text = label("",15)
	hover_tip.add_child(hover_text)
	hover_tip.visible = false
	walk_label = label("↑ ↓ ← → 行走 · Enter 交互",15)
	walk_label.position = Vector2(450,711)
	walk_label.size = Vector2(540,30)
	walk_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	walk_label.add_theme_color_override("font_shadow_color",Color("253421"))
	walk_label.add_theme_constant_override("shadow_offset_y",2)
	root.add_child(walk_label)
	refresh()

func refresh() -> void:
	pages.refresh()
	if is_instance_valid(music_status) and music != null: music_status.text = "正在播放："+music.title if state.music_enabled else "背景音乐已关闭"
	coin_label.text = str(state.coins)
	if previous_coins >= 0 and previous_coins != state.coins: pulse(coin_label)
	previous_coins = state.coins
	var order = state.active_order()
	quest_title.text = order.name
	var lines: PackedStringArray = []
	for i in range(3):
		if order.need[i] > 0: lines.append("%s %d/%d" % [ValleyState.CROPS[i].name,mini(state.inventory[i],order.need[i]),order.need[i]])
	quest_detail.text = "  ·  ".join(lines)
	quest_detail.add_theme_color_override("font_color",gold if state.order_ready() else muted)
	if order.flour > 0: lines.append("面粉 %d/%d" % [mini(state.flour,int(order.flour)),order.flour])
	if order.quality > 0: lines.append("优质麦 %d/%d" % [mini(int(state.quality[0]),int(order.quality)),order.quality])
	quest_detail.text = "  ·  ".join(lines)
	if state.order_choice < 0: quest_detail.text = "集市金币 / 面包房建设"
	elif order.quality > 0: quest_detail.text = "优质麦 %d/%d · 面粉 %d/%d · 更多见来信" % [mini(int(state.quality[0]),int(order.quality)),order.quality,mini(state.flour,int(order.flour)),order.flour]
	if state.order_ready(): quest_detail.text = "收成齐了 · 点信件交付"
	quest_button.set_meta("hint","订单已备齐 · 点开信件交付" if state.order_ready() else "溪谷来信 · 查看需求与奖励")
	quest_button.add_theme_stylebox_override("normal",slot_style(state.order_ready()))
	previous_order = state.order_index
	var ripe: int = 0
	for i in range(state.plot_count()):
		if state.plots[i].crop >= 0 and state.plots[i].crop < 3 and state.plots[i].growth >= 1: ripe += 1
	(harvest_button.get_meta("badge") as Label).text = str(ripe) if ripe > 0 else ""
	harvest_button.disabled = ripe == 0
	(harvest_button.get_meta("art") as TextureRect).modulate.a = 1.0 if ripe > 0 else 0.4
	harvest_button.set_meta("hint","收获 %d 块成熟农田" % ripe if ripe > 0 else "还没有成熟作物 · 可以给嫩苗浇水")
	for i in range(4):
		var unlocked: bool = state.flowers_unlocked if i == 3 else i < state.unlocked_crops()
		var b = seed_buttons[i]
		b.disabled = not unlocked
		b.add_theme_stylebox_override("normal",slot_style(state.selected == i and not state.care_mode))
		(b.get_meta("art") as TextureRect).modulate = Color.WHITE if unlocked else Color(0.5,0.5,0.5,0.5)
		(b.get_meta("badge") as Label).text = ("免费" if i == 0 else "%d金" % ValleyState.CROPS[i].cost) if unlocked else "锁定"
		b.set_meta("hint",ValleyState.CROPS[i].name + (" · 点击选择，再点空田播种" if unlocked else " · 完成前面的订单解锁"))
	tool_caption.text = ValleyState.CROPS[state.selected].name + "种子  ·  点击空田播种"
	if state.selected == 3: tool_caption.text = "花圃 · 12 金币 · 预览邻田范围；点击已有花圃收起并退款"
	if state.care_mode: tool_caption.text = "照料 %d / 5 · 点击嫩苗，消耗 1 次 · 选择种子退出照料" % state.care_charges
	seed_buttons[3].set_meta("hint","花圃 · 邻田半程生长受益，收获含 1 份优质作物" if state.flowers_unlocked else "花圃 · 完成诺拉的第一份委托解锁")
	var total: int = int(state.inventory[0]+state.inventory[1]+state.inventory[2])+state.flour
	(inventory_button.get_meta("badge") as Label).text = str(total) if total > 0 else ""
	key_button.add_theme_stylebox_override("normal",slot_style(state.show_keys))
	world_buttons[1].set_meta("hint","磨坊加工中 · %d 秒" % ceili(state.mill_remaining) if state.mill_batch > 0 else ("磨坊 · 3 份小麦磨成 1 袋面粉" if state.watermill else "旧磨坊 · 60 金币修复"))
	if is_instance_valid(delivery_button): delivery_button.disabled = not state.order_ready()
	if is_instance_valid(requirement_label): requirement_label.text = order_requirements(state.active_order(),true)
	if is_instance_valid(mill_status):
		mill_status.text = "正在磨粉 · %d 秒后得到 %d 袋" % [ceili(state.mill_remaining),state.mill_batch] if state.mill_batch > 0 else "磨坊空闲 · 仓库已有 %d 袋面粉" % state.flour
		for i in range(mill_buttons.size()):
			mill_buttons[i].disabled = state.mill_batch > 0 or state.mill_available_wheat() < [3,9][i]
	for i in range(hire_buttons.size()):
		hire_buttons[i].disabled = state.workers[i].hired or state.coins < ValleyState.WORKERS[i].cost
	for i in range(staff_labels.size()):
		staff_labels[i].text = "%s · 已收获 %d 块田" % [people.jobs[i].status if people != null else "待命",state.workers[i].harvests]
	if is_instance_valid(focus_label):
		focus_label.text = "%02d : %02d" % [int(state.focus_remaining)/60,int(state.focus_remaining)%60]

func pulse(control: Control) -> void:
	# Replace the old tween so burst harvests cannot stack scale animations forever.
	if control.has_meta("pulse"):
		var old = control.get_meta("pulse")
		if old is Tween and old.is_valid(): old.kill()
	control.pivot_offset = control.size*0.5
	control.scale = Vector2.ONE*1.14
	var tween = create_tween()
	tween.tween_property(control,"scale",Vector2.ONE,0.25).set_trans(Tween.TRANS_QUAD)
	control.set_meta("pulse",tween)

func harvest_feedback(screen: Vector2, crop: int) -> void:
	var flying = TextureRect.new()
	var texture = AtlasTexture.new()
	texture.atlas = Art.FLORA
	texture.region = Art.region(7 if crop == 3 else 6+crop*4)
	texture.filter_clip = true
	flying.texture = texture
	flying.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flying.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flying.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flying.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flying.size = Vector2(38,38)
	flying.position = screen-flying.size/2
	root.add_child(flying)
	var target = inventory_button.get_global_rect().get_center()-Vector2(19,19)
	var tween = create_tween()
	tween.tween_property(flying,"position",flying.position-Vector2(0,35),0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(flying,"position",target,0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func(): flying.queue_free(); pulse(inventory_button))

func show_toast(text_: String, duration: float = 3.4) -> void:
	toast_label.text = text_
	toast_panel.visible = true
	toast_time = duration

func update(delta: float, camera: Camera3D, world: ValleyWorld, hovered: int) -> void:
	pages.animate()
	toast_time -= delta
	walk_label.visible = modal_kind == ""
	if people != null:
		walk_label.text = "Enter · " + str(people.nearby.get("label","")) if not people.nearby.is_empty() else "↑ ↓ ← → 行走 · 靠近后 Enter 交互"
	toast_panel.visible = toast_time > 0 and modal_kind == ""
	typing_bar.value = state.typing_charge*100
	typing_label.text = "照料 %d/5 · %s" % [state.care_charges,"已储满" if state.care_charges == 5 else "%d/120 次打字" % state.care_keys]
	(focus_button.get_meta("badge") as Label).text = "%02d:%02d" % [int(state.focus_remaining)/60,int(state.focus_remaining)%60] if state.focus_remaining > 0 else ""
	var positions = [Vector3(-4.0,1.8,-2.8),Vector3(7.2,1.4,-3),world.dog.position+Vector3(0,1.0,0)]
	var pointer: Vector2 = root.get_local_mouse_position()
	for i in range(3):
		var p: Vector2 = camera.unproject_position(positions[i])
		world_buttons[i].position = p-Vector2(18,36)
		world_buttons[i].visible = modal_kind == ""
		world_buttons[i].modulate.a = 1.0 if pointer.distance_to(p)<120 or (i==0 and state.order_ready()) else 0.60
	for i in range(KeyboardFarm.TOTAL_COUNT):
		key_labels[i].visible = state.show_keys and modal_kind == "" and i < state.plot_count()
		key_labels[i].position = camera.unproject_position(world.plot_position(i)+Vector3(-0.24,0.2,0.51))-Vector2(5,0)
	space_label.position = camera.unproject_position(Vector3(-0.8,0.24,4.25))-Vector2(18,0)
	space_label.visible = state.show_keys and modal_kind == ""
	hover_time += delta
	hover_tip.visible = is_instance_valid(hovered_control) and modal_kind == "" and hover_time > 0.18
	if hover_tip.visible:
		hover_text.text = str(hovered_control.get_meta("hint",""))
		hover_tip.reset_size()
		var rect = hovered_control.get_global_rect()
		hover_tip.position = Vector2(clampf(rect.get_center().x-hover_tip.size.x/2,12,1428-hover_tip.size.x),rect.position.y-hover_tip.size.y-12)
		if hover_tip.position.y < 12: hover_tip.position.y = rect.end.y+12
	tooltip.visible = (hovered >= 0 or not prop_hint.is_empty()) and modal_kind == "" and not hover_tip.visible
	if tooltip.visible and not prop_hint.is_empty():
		tooltip_label.text = prop_hint
		tooltip_bar.visible = false
		var screen: Vector2 = camera.unproject_position(prop_anchor)
		tooltip.position = Vector2(clampf(screen.x-110,10,1200),clampf(screen.y-70,110,680))
	elif tooltip.visible:
		var p: Dictionary = state.plots[hovered]
		var screen: Vector2 = camera.unproject_position(world.plot_position(hovered)+Vector3(0,1.5,0))
		tooltip.position = Vector2(clampf(screen.x-100,10,1210),clampf(screen.y-70,110,680))
		if hovered >= state.plot_count(): tooltip_label.text = "待开垦 · 建设中解锁"
		elif p.crop < 0: tooltip_label.text = "花圃 · 绿框内邻田受益" if state.selected == 3 else "点击播种 · " + ValleyState.CROPS[state.selected].name
		elif p.crop == 3: tooltip_label.text = "花圃 · 点击收起，退回 12 金币"
		elif p.growth >= 1: tooltip_label.text = "成熟了！点击收获 " + ValleyState.CROPS[p.crop].name
		else: tooltip_label.text = "%s %d%% · 照料剩余 %d 次" % [ValleyState.CROPS[p.crop].name,int(p.growth*100),state.care_charges]
		tooltip_bar.value = p.growth*100
		tooltip_bar.visible = p.crop >= 0 and p.crop < 3
		if p.crop >= 0 and p.crop < 3:
			if float(p.get("flower_care",0)) >= 0.49999: tooltip_label.text += "\n花田优质 · 收获含 1 份优质作物"
			elif state.flower_supported(hovered): tooltip_label.text += "\n花圃照料 %d/50%% 生长期" % mini(50,int(float(p.get("flower_care",0))*100))

func close_modal() -> void:
	fishing_input_reset.emit()
	state.fishing.holding = false
	music_status = null
	music_slider = null
	pages.clear()
	if is_instance_valid(modal):
		modal.queue_free()
	modal_kind = ""
	hovered_control = null
	hire_buttons.clear()
	staff_labels.clear()
	order_buttons.clear()
	delivery_button = null
	requirement_label = null
	mill_status = null
	mill_buttons.clear()
	settings_status = null
	focus_label = null

func show_modal(kind: String) -> void:
	close_modal()
	modal_kind = kind
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(modal)
	var shade = ColorRect.new()
	shade.color = Color(0.035,0.09,0.065,0.66)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed: close_modal())
	paper_mode = true
	var bounds = {"orders":Rect2(310,120,820,650),"statistics":Rect2(110,70,1220,760),"atlas":Rect2(210,110,1020,680),"pond":Rect2(40,30,1360,840),"settings":Rect2(410,50,620,800)}
	var panel = panel_at(modal,bounds.get(kind,Rect2(420,120,600,650)),Color("eddfb8"))
	var v = stack(panel,10 if kind == "statistics" else 12 if kind in ["atlas","pond","settings"] else 18)
	var header = row(v)
	var titles: Dictionary = {"statistics":"每一次敲击，都留下了一片绿", "atlas":"溪谷 · 旅行地图", "pond":"溪边小憩 · 鱼类图鉴","orders":"今天，想为溪谷做点什么？", "mill":"水车磨坊", "staff":"农场职工", "build":"让溪谷慢慢长大", "inventory":"收成仓库", "focus":"和农场一起专注", "settings":"农场设置", "help":"欢迎来到溪谷"}
	var heading = label(titles[kind],29)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	header.add_child(button("关闭",close_modal))
	match kind:
		"statistics": pages.statistics_panel(v)
		"atlas": pages.atlas_panel(v)
		"pond": pages.pond_panel(v)
		"orders": order_panel(v)
		"mill": mill_panel(v)
		"staff": staff_panel(v)
		"build": build_panel(v)
		"inventory": inventory_panel(v)
		"focus": focus_panel(v)
		"settings": settings_panel(v)
		"help": help_panel(v)
	paper_mode = false

func paragraph(v: Node, text_: String, size: int = 17) -> void:
	var l = label(text_,size,muted)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)

func crop_picture(parent: Node, crop: int, size_: int = 40) -> TextureRect:
	var picture = TextureRect.new()
	var texture = AtlasTexture.new()
	texture.atlas = Art.FLORA
	texture.region = Art.region(7 if crop == 3 else 6+crop*4)
	texture.filter_clip = true
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(size_,size_)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture

func flora_texture(index: int) -> AtlasTexture:
	var texture = AtlasTexture.new()
	texture.atlas = Art.FLORA
	texture.region = Art.region(index)
	texture.filter_clip = true
	return texture

func bakery_picture(parent: Node, index: int, size_: int = 72) -> TextureRect:
	var picture = TextureRect.new()
	picture.texture = Art.bakery_texture(index)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(size_,size_)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture

func order_requirements(order: Dictionary, counts: bool = false) -> String:
	var parts: PackedStringArray = []
	for c in range(3):
		if order.need[c] > 0:
			parts.append("%s %s" % [ValleyState.CROPS[c].name,"%d/%d" % [mini(int(state.inventory[c]),int(order.need[c])),order.need[c]] if counts else "%d" % order.need[c]])
	if order.flour > 0: parts.append("面粉 " + ("%d/%d" % [mini(state.flour,int(order.flour)),order.flour] if counts else str(order.flour)))
	if order.quality > 0: parts.append("其中优质麦 " + ("%d/%d" % [mini(int(state.quality[0]),int(order.quality)),order.quality] if counts else str(order.quality)))
	return "  ·  ".join(parts)

func order_panel(v: VBoxContainer) -> void:
	paragraph(v,"每次选择一份。交付前可改选，收成不会丢失；两条路线都能解锁后续作物。",16)
	var cards = row(v,16)
	var offers = state.order_offers()
	for i in range(2):
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",style(Color("f1dfb6") if state.order_choice == i else Color("dfcfa7"),0,Color("ab7039") if state.order_choice == i else Color("bba578")))
		cards.add_child(card)
		var content = stack(card,10)
		var order: Dictionary = offers[i]
		content.add_child(label(order.from,15,gold))
		content.add_child(label(order.name,23))
		paragraph(content,order.description,16)
		paragraph(content,"需要："+order_requirements(order),16)
		content.add_child(label("%d 金币" % order.reward,25,gold))
		paragraph(content,order.unlock,16)
		var choose = button("正在准备" if state.order_choice == i else "选择这份委托",func(): action.emit("choose_order",i),state.order_choice != i)
		choose.disabled = state.order_choice == i
		content.add_child(choose)
		order_buttons.append(choose)
	if state.order_choice >= 0:
		requirement_label = label(order_requirements(state.active_order(),true),17)
		requirement_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(requirement_label)
		delivery_button = button("交付「%s」" % state.active_order().name,func(): action.emit("deliver",0),true)
		delivery_button.disabled = not state.order_ready()
		v.add_child(delivery_button)
		if state.active_order().flour > 0:
			v.add_child(button("去磨坊准备面粉",func(): action.emit("mill",0)))
	else: paragraph(v,"先看看酬谢，再决定这批收成用在哪里。",16)

func mill_panel(v: VBoxContainer) -> void:
	var chain = row(v,14)
	crop_picture(chain,0,94)
	chain.add_child(label("→",28))
	bakery_picture(chain,0,94)
	chain.add_child(label("→",28))
	bakery_picture(chain,1,94)
	paragraph(v,"3 份小麦 → 1 袋面粉 → 面包房委托\n每袋加工 15 秒；离开游戏后，已投入的小麦也会继续磨好。",18)
	if not state.watermill:
		paragraph(v,"修复水车即可开始加工，同时保留全田生长加快 45% 的效果。")
		var repair = button("修复水车 · 60 金币" if state.order_index >= 1 else "完成任一委托后可修复",func(): action.emit("watermill",0),true)
		repair.disabled = state.order_index < 1 or state.coins < 60
		v.add_child(repair)
	else:
		mill_status = label("",23,gold)
		v.add_child(mill_status)
		paragraph(v,"库存小麦 %d 份；其中 %d 份可加工。优先使用普通麦，保留当前委托用麦。" % [state.inventory[0],state.mill_available_wheat()],16)
		var controls = row(v)
		for amount in [1,3]:
			var b = button("磨 %d 袋 · %d 小麦" % [amount,amount*3],func(): action.emit("mill_start",amount),true)
			controls.add_child(b)
			mill_buttons.append(b)
	v.add_child(button("查看委托",func(): action.emit("orders",0)))
	refresh()

func build_panel(v: VBoxContainer) -> void:
	v.add_child(button("雇佣职工 · 自动收获与补种",func(): action.emit("staff",0),true))
	var specs = [["watermill","修复水车", "小麦加工为面粉 · 全田生长加快 45%",60,1],["expanded","开垦数字键区","增加 10 块数字键农田，自由安排种植",110,3],["helper","阿麦的收获小包","每 16 秒收获一块成熟田地，并补种",95,3]]
	for spec in specs:
		var p = PanelContainer.new()
		p.add_theme_stylebox_override("panel",style(Color("e1d0a5"),0,Color("c0a478")))
		v.add_child(p)
		var content = stack(p,6)
		var h = row(content)
		var title = label(spec[1],21)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(title)
		var owned: bool = state.get(spec[0])
		var locked: bool = state.order_index < spec[4]
		var b = button("已建成" if owned else ("订单 %d 后解锁" % spec[4] if locked else "%d 金币" % spec[3]),func(): action.emit(spec[0],0),not owned and not locked)
		b.disabled = owned or locked
		h.add_child(b)
		content.add_child(label(spec[2],15,muted))
	paragraph(v,"每一项建设，都让这片田地有一点新的变化。",15)

func inventory_panel(v: VBoxContainer) -> void:
	paragraph(v,"普通收成按原价出售；优质收成售价翻倍。")
	var slots = row(v,12)
	for c in range(3):
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",style(Color("dfcc9e"),0,Color("b69b6d")))
		slots.add_child(card)
		var content = stack(card,8)
		crop_picture(content,c,84)
		var title = label(ValleyState.CROPS[c].name,18)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(title)
		var quantity = label("× %d" % state.inventory[c],24,gold)
		quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(quantity)
		var price = label("%d 金币 / 份" % ValleyState.CROPS[c].price,13,muted)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(price)
		content.add_child(label("其中优质 %d" % state.quality[c],14,gold))
	var flour_row = row(v)
	bakery_picture(flour_row,0,48)
	flour_row.add_child(label("面粉 × %d · 留给面包房委托" % state.flour,20))
	v.add_child(button("出售多余收成",func(): action.emit("sell",0),true))
	paragraph(v,"自动保留当前委托收成，以及缺少面粉所需的小麦。",15)
	paragraph(v,"收获 %d 块田地   ·   交付 %d 份订单
完成 %d 次专注" % [state.total_harvests,state.order_index,state.focus_sessions],16)

func focus_panel(v: VBoxContainer) -> void:
	paragraph(v,"留一点时间给眼前的事，农场会陪着你慢慢生长。")
	focus_label = label("25 : 00" if state.focus_remaining <= 0 else "%02d : %02d" % [int(state.focus_remaining)/60,int(state.focus_remaining)%60],64,gold)
	focus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(focus_label)
	v.add_child(button("暂停专注" if state.focus_running else ("继续专注" if state.focus_remaining > 0 else "开始 25 分钟"),func(): action.emit("focus_toggle",0),true))
	v.add_child(button("结束本次专注",func(): action.emit("focus_stop",0)))
	paragraph(v,"完成后获得 25 金币。可以随时暂停或结束，不会损失已有收成。",16)

func settings_panel(v: VBoxContainer) -> void:
	settings_status = label(input_status,18,gold)
	v.add_child(settings_status)
	paragraph(v,"开启桌面陪伴后，在其他应用打字也能帮助农田生长。只累计次数与物理键位，不读取或保存文字。",16)
	v.add_child(button("开启 / 检查键盘权限",func(): action.emit("permission",0),true))
	v.add_child(button("BGM：" + ("开启" if state.music_enabled else "关闭"),func(): action.emit("music_toggle",0)))
	music_status = label("正在播放："+music.title if state.music_enabled and music != null else "背景音乐已关闭",15)
	v.add_child(music_status)
	var music_row = row(v)
	music_row.add_child(label("音乐音量",16))
	music_slider = HSlider.new()
	music_slider.min_value = 0
	music_slider.max_value = 100
	music_slider.step = 1
	music_slider.value = state.music_volume*100
	music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_slider.value_changed.connect(func(value): state.music_volume = value/100.0)
	music_row.add_child(music_slider)
	v.add_child(button("音效：" + ("开启" if state.sound else "关闭"),func(): action.emit("sound",0)))
	v.add_child(button("窗口置顶",func(): action.emit("ontop",0)))
	v.add_child(button("操作说明",func(): show_modal("help")))
	v.add_child(button("保存并退出",func(): action.emit("quit",0)))
	paragraph(v,"溪谷农场 · 4.7\n进度自动保存在本机；旧版农场存档保留。",13)

func help_panel(v: VBoxContainer) -> void:
	v.add_child(label("先收下第一份麦香吧。",25,gold))
	paragraph(v,"① 收获两块金色麦田，获得 6 份小麦。\n\n② 点左上来信：赚集市金币，或帮助诺拉解锁花圃。\n\n③ 把花圃放在新苗旁，陪伴半程生长可收获优质作物；点已有花圃可退款重摆。\n\n④ 修磨坊、磨面粉，交付后看面包店开炉迎客。",18)
	paragraph(v,"打字帮助生长，每 120 次还积攒 1 次照料。点击水井或左下水壶，选择嫩苗使用。",16)
	paragraph(v,"方向键行走 · Enter 就近交互 · 招募牌雇佣职工\n滚轮缩放 · 右键拖动 · Esc 关闭弹窗\n离开也会慢慢生长，作物不会枯萎。",15)
	v.add_child(button("去收获第一份麦香",func():
		state.help_seen = true
		close_modal(),true))

func staff_panel(v: VBoxContainer) -> void:
	paragraph(v,"一次雇佣，长期帮忙，不持续扣工资。职工走到成熟田地收获，花圃会保留。",17)
	for i in range(2):
		var card = PanelContainer.new()
		card.add_theme_stylebox_override("panel",style(Color("dfcfa7"),0,Color("bba578")))
		v.add_child(card)
		var content = stack(card,10)
		var title = row(content)
		var name_ = label(ValleyState.WORKERS[i].name,25)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.add_child(name_)
		var hire = button("已雇佣" if state.workers[i].hired else "雇佣 · %d 金币" % ValleyState.WORKERS[i].cost,func(): action.emit("hire",i),true)
		title.add_child(hire)
		hire_buttons.append(hire)
		var status = label("",16)
		content.add_child(status)
		staff_labels.append(status)
		if state.workers[i].hired:
			var controls = row(content)
			controls.add_child(button("暂停工作" if state.workers[i].active else "开始工作",func(): action.emit("worker_active",i)))
			controls.add_child(button("补种：开启" if state.workers[i].replant else "补种：关闭",func(): action.emit("worker_replant",i)))
	paragraph(v,"默认只收获。开启补种后，会按种子原价补种同一种作物；钱不够时保留空田，不扣成负数。",16)
	paragraph(v,"离线只继续作物生长与已投入的磨粉，职工在游戏运行时工作。",15)
	refresh()
