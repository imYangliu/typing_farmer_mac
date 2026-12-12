extends Control
## 溪边只保留当前一竿需要的操作。翻开手册时不接收抛竿输入。
const UI = preload("res://scripts/storybook_ui.gd")
const Art = preload("res://scripts/village_art.gd")
const Water = preload("res://scripts/fishing_view.gd")
const GREEN = Color("25684f")
const INK = Color("53391f")
const SUB = Color("76542f")
const RED = Color("b44420")
var hud
var fish: FishingState
var chrome: Control
var water: FishingView
var spots: Array[Button] = []
var day: Button
var book: Button
var journal: Control
var cards: Array[Button] = []
var detail: TextureRect
var name_label: Label
var note: Label
var destination: Button
var book_title: Label
var selected := 0
var haul := 0
var earnings := 0
var title: Label
var guidance := ""
var tip: Label
var action: Button
var meters: VBoxContainer
var length_bar: ProgressBar
var tension_bar: ProgressBar
var catch_panel: PanelContainer
var catch_pic: TextureRect
var catch_title: Label
var catch_size: Label
var catch_reward: Label
var last_spot := -1
var last_phase := ""
var warning := false
var catch_tween: Tween
var last_night := -1

func setup(owner_hud) -> void:
	hud = owner_hud
	fish = hud.state.fishing
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	water = Water.new()
	water.font = hud.body_font
	water.model = fish
	add_child(water)
	water.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	water.pressed_water.connect(func(point: Vector2):
		if not fish.busy(): fish.aim = point
		hud.action.emit("fish_down", 2))
	chrome = Control.new()
	chrome.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(chrome)
	chrome.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var home: Button = hud.button("回农场", hud.close_modal)
	hud.button_icon(home, Art.texture(Art.HOME), 40)
	home.position = Vector2(28, 24)
	chrome.add_child(home)
	day = hud.button("", func(): hud.action.emit("time", 0))
	day.position = Vector2(193, 24)
	day.custom_minimum_size.y = 62
	chrome.add_child(day)
	var locations := hud.row(chrome,12) as HBoxContainer
	locations.position = Vector2(474,24)
	for i in 3:
		hud.paint.hang(chrome,Vector2(474+i*168,24),156)
	chrome.move_child(locations,-1)
	for i in 3:
		var b: Button = hud.button(FishingState.SPOTS[i], func(): move_to(i))
		b.custom_minimum_size = Vector2(156,64)
		locations.add_child(b)
		spots.append(b)
	book = hud.button("", open_book)
	hud.button_icon(book, Art.texture(Art.BOOK), 40)
	book.position = Vector2(1174, 24)
	book.custom_minimum_size.x = 238
	chrome.add_child(book)
	build_tray()
	build_catch()
	build_book()
	refresh()

func build_tray() -> void:
	var panel: PanelContainer = hud.panel_at(chrome,Rect2(270, 741, 900, 125))
	var line: HBoxContainer = hud.row(panel, 17)
	hud.illustrated(line,Art.ROD,84)
	var message: VBoxContainer = hud.stack(line, 5)
	message.size_flags_horizontal = SIZE_EXPAND_FILL
	message.alignment = BoxContainer.ALIGNMENT_CENTER
	title = hud.heading("",30,INK)
	tip = hud.label("",18,SUB)
	message.add_child(title)
	message.add_child(tip)
	meters = hud.stack(line, 8)
	meters.alignment = BoxContainer.ALIGNMENT_CENTER
	length_bar = meter("收线", Color("42906b"))
	tension_bar = meter("张力", Color("ecac39"))
	action = hud.button("", func(): pass, true)
	action.custom_minimum_size = Vector2(205, 68)
	action.size_flags_vertical = SIZE_SHRINK_CENTER
	action.add_theme_font_size_override("font_size", 21)
	action.button_down.connect(func(): hud.action.emit("fish_down", 0))
	action.button_up.connect(func(): hud.action.emit("fish_up", 0))
	line.add_child(action)

func meter(text_: String, color: Color) -> ProgressBar:
	var line: HBoxContainer = hud.row(meters)
	line.add_child(hud.label(text_, 17, SUB))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(173, 17)
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.max_value = 1.0
	bar.step = .001
	bar.show_percentage = false
	for part in ["fill", "background"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color if part == "fill" else Color("e3d3ad")
		box.set_corner_radius_all(9)
		bar.add_theme_stylebox_override(part, box)
	line.add_child(bar)
	return bar

func build_catch() -> void:
	catch_panel = hud.panel_at(chrome,Rect2(665, 215, 445, 438))
	# 面板会拉伸直接子节点，图钉固定在独立的装饰层里。
	var pin_layer := Control.new()
	pin_layer.mouse_filter = MOUSE_FILTER_IGNORE
	catch_panel.add_child(pin_layer)
	hud.paint.ornament(pin_layer,UI.PIN,Rect2(175,-46,60,60))
	var body: VBoxContainer = hud.stack(catch_panel, 2)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	catch_title = centered(body, "", 31, GREEN)
	catch_title.add_theme_font_override("font",UI.BRUSH)
	catch_pic = FishArt.picture(0, 238)
	body.add_child(catch_pic)
	catch_size = centered(body, "", 24, INK)
	catch_reward = centered(body, "", 20, Color("9a521e"))
	catch_panel.hide()

func centered(parent: Node, text_: String, font_size: int, color: Color) -> Label:
	var l: Label = hud.label(text_, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

func show_catch() -> void:
	var data := fish.last_catch
	var id: int = data.fish
	selected = id
	catch_title.text = "%s  ·  %s" % [fish.result, FishingState.RARITIES[FishingState.SPECIES[id].rarity]]
	catch_pic.texture = FishArt.texture(id)
	catch_size.text = "%s    %.1f cm" % [FishingState.FISH[id], data.length]
	catch_reward.text = "+%d 金币    ·    全田生长 +15%%" % data.coins
	catch_panel.show()
	# 只动画渔获，不移动操作按钮。结算在游戏层完成，重开画面不会再次领赏。
	if catch_tween != null: catch_tween.kill()
	catch_panel.modulate.a = 0
	catch_tween = catch_panel.create_tween()
	catch_tween.tween_interval(Water.FLIGHT - .1)
	catch_tween.tween_property(catch_panel, "modulate:a", 1.0, .17)

func refresh() -> void:
	if fish == null: return
	var busy := fish.busy()
	for i in 3:
		var b := spots[i]
		if last_spot != fish.spot: hud.signboard(b,156,64,i == fish.spot)
		b.disabled = busy and i != fish.spot
	last_spot = fish.spot
	day.disabled = busy
	if last_night != int(fish.night):
		last_night = int(fish.night)
		day.text = "切换白天" if fish.night else "切换夜晚"
		hud.button_icon(day, hud.icon_texture(11 if fish.night else 7), 30)
	book.text = "溪鱼手册   %d / 12" % (12 - fish.collection.count(0))
	book.disabled = busy
	# 同帧打开溪边时，等待游戏层结算后再显示卡片。
	if fish.phase == "result" and not fish.last_catch.is_empty() and not fish.last_catch.has("coins"): return
	if last_phase != fish.phase:
		last_phase = fish.phase
		if fish.phase == "result" and not fish.last_catch.is_empty():
			show_catch()
		else: catch_panel.hide()
		meters.visible = fish.phase == "reeling"
		action.disabled = fish.phase == "waiting"
		warning = false
		match fish.phase:
			"idle":
				title.text = "点击水面，抛出第一竿"
				tip.text = "金色波纹里更容易遇到新鱼。空格可自动瞄准。" if fish.collection.has(0) else "12 种溪鱼都已入册，试试刷新长度纪录。"
				action.text = "抛竿  ·  空格"
			"waiting":
				title.text = "鱼群靠近了" if fish.at_school() else "等浮漂下沉"
				tip.text = "看到感叹号，再按住空格或鼠标。"
				action.text = "静候咬钩…"
			"bite":
				title.text = "咬钩了！"
				tip.text = "现在按住空格或鼠标，提竿收线。"
				action.text = "按住提竿"
			"result":
				title.text = "本次收获  %d 条   ·   +%d 金币" % [haul, earnings] if haul > 0 and catch_panel.visible else ("渔获已入册" if catch_panel.visible else "鱼跑了…")
				tip.text = "打开手册，挑一条下次想见的鱼。" if catch_panel.visible else fish.result
				if fish.last_catch.get("post",false): tip.text = "采风完成  ·  金叶 +1  ·  回农场看四季邮局"
				action.text = "再抛一竿  ·  空格"
		guidance = ""
		title.add_theme_color_override("font_color", RED if fish.phase == "bite" else INK)
	update_line()

func _process(_delta: float) -> void:
	if fish != null: update_line()

func update_line() -> void:
	if fish.phase != "reeling": return
	# 刚松手时保留警告，张力降到安全范围才提示再拉，避免提示来回跳。
	warning = fish.tension > (.42 if warning else .72)
	water.warning = warning
	length_bar.value = fish.progress
	tension_bar.value = fish.tension
	var next := "release" if warning else ("pull" if fish.holding else "hold")
	if guidance == next: return
	guidance = next
	var fill := tension_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = Color("db5631") if warning else Color("e6ab38")
	title.text = "松手，鱼线太紧！" if warning else ("稳住，继续收线" if fish.holding else "按住空格收线")
	title.add_theme_color_override("font_color", RED if warning else INK)
	tip.text = "等张力降下来" if warning else "张力变红就松手"
	action.text = "松开缓压" if warning else ("收线中…" if fish.holding else "按住收线")

func build_book() -> void:
	journal = Control.new()
	add_child(journal)
	journal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var body: VBoxContainer = hud.sheet(journal, 1174, "溪鱼手册", Art.BOOK, close_book, "回到溪边")
	book_title = hud.label("", 18, SUB)
	body.add_child(book_title)
	var pages: HBoxContainer = hud.row(body, 18)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	pages.add_child(grid)
	for i in FishingState.FISH.size():
		var b: Button = hud.button("", func(): select_entry(i))
		b.custom_minimum_size = Vector2(166, 153)
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hud.button_icon(b, FishArt.texture(i), 101)
		b.add_theme_font_size_override("font_size", 16)
		grid.add_child(b)
		cards.append(b)
	hud.paint.rule(pages,true)
	var paper: PanelContainer = hud.paper(pages)
	paper.size_flags_horizontal = SIZE_EXPAND_FILL
	var entry: VBoxContainer = hud.stack(paper, 10)
	entry.alignment = BoxContainer.ALIGNMENT_CENTER
	detail = FishArt.picture(0, 223)
	entry.add_child(detail)
	name_label = centered(entry,"",30,GREEN)
	name_label.add_theme_font_override("font",UI.BRUSH)
	note = centered(entry, "", 17, SUB)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.y = 83
	destination = hud.button("", follow_hint, true)
	entry.add_child(destination)
	journal.hide()

func open_book() -> void:
	if fish.busy(): return
	var total: int = fish.collection.reduce(func(a, b): return a+b, 0)
	book_title.text = "已发现 %d / 12 种  ·  累计 %d 条      选中一种鱼，按线索前往钓点。" % [12-fish.collection.count(0), total]
	for i in cards.size():
		var known: bool = fish.collection[i] > 0
		cards[i].text = FishingState.FISH[i] if known else "尚未发现"
		for key in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
			cards[i].add_theme_color_override(key, Color.WHITE if known else Color(.32,.42,.44,.65))
	if not fish.last_catch.is_empty(): selected = fish.last_catch.fish
	select_entry(selected)
	chrome.hide()
	journal.show()
	journal.modulate.a = 0
	journal.create_tween().tween_property(journal, "modulate:a", 1.0, .16)

func select_entry(i: int) -> void:
	selected = i
	for id in cards.size(): hud.paint.sample(cards[id], id == i)
	var known: bool = fish.collection[i] > 0
	var meta: Dictionary = FishingState.SPECIES[i]
	detail.texture = FishArt.texture(i)
	detail.modulate = Color.WHITE if known else Color(.28,.39,.42,.72)
	name_label.text = (FishingState.FISH[i] if known else "神秘溪鱼") + " · " + FishingState.RARITIES[meta.rarity]
	note.text = meta.hint + "\n"
	note.text += "已钓到 %d 条  ·  最长 %.1f cm" % [fish.collection[i], fish.records[i]] if known else "首次钓到额外奖励 15 金币"
	var spot := preferred_spot()
	destination.text = "去%s  ·  %s" % [FishingState.SPOTS[spot], "夜晚" if meta.night else "白天"]

func preferred_spot() -> int:
	var spots_: Array = FishingState.SPECIES[selected].spots
	return fish.spot if fish.spot in spots_ else spots_[0]

func follow_hint() -> void:
	var meta: Dictionary = FishingState.SPECIES[selected]
	move_to(preferred_spot())
	if fish.night != meta.night: hud.action.emit("time", 0)
	close_book()

func move_to(index: int) -> void:
	if fish.busy(): return
	hud.action.emit("fish_spot", index)

func close_book() -> void:
	chrome.show()
	journal.hide()
