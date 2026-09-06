class_name ValleyPages
extends RefCounted
const Heatmap = preload("res://scripts/keyboard_heatmap.gd")
const CREEK = preload("res://assets/pixel/creek-retreat.png")
var hud
var period: int = 0
var heatmap: KeyboardHeatmap
var stats_summary: Label
var stats_detail: Label
var source_label: Label
var bars: Array[ProgressBar] = []
var bar_labels: Array[Label] = []
const PondView = preload("res://scripts/fishing_view.gd")
var fish_view: FishingView
var fish_status: Label
var fish_button: Button
var fish_cards: Array[Button] = []
var fish_pictures: Array[TextureRect] = []
var fish_names: Array[Label] = []
var fish_counts: Array[Label] = []
var spot_buttons: Array[Button] = []
var detail_image: TextureRect
var detail_title: Label
var detail_description: Label
var collection_label: Label
var day_button: Button
var selected_fish: int = 0
var observed_catches: int = -1
var period_buttons: Array[Button] = []
var travel_buttons: Array[Button] = []

func clear() -> void:
	heatmap = null
	stats_summary = null
	stats_detail = null
	source_label = null
	bars.clear()
	bar_labels.clear()
	fish_view = null
	fish_status = null
	fish_button = null
	fish_cards.clear()
	fish_pictures.clear()
	fish_names.clear()
	fish_counts.clear()
	spot_buttons.clear()
	detail_image = null
	detail_title = null
	detail_description = null
	collection_label = null
	day_button = null
	period_buttons.clear()
	travel_buttons.clear()

func statistics_panel(v: VBoxContainer) -> void:
	var r = hud.row(v,12)
	for i in range(3):
		var b = hud.button(["今天","近七天","累计"][i],func():
			period = i
			hud.show_modal("statistics"),period == i)
		r.add_child(b)
		period_buttons.append(b)
	var legend = hud.label("浅色：少  →  深绿：多  ·  悬停查看次数与占比",15)
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(legend)
	stats_summary = hud.label("",27)
	v.add_child(stats_summary)
	heatmap = Heatmap.new()
	heatmap.font = hud.body_font
	v.add_child(heatmap)
	stats_detail = hud.label("",16)
	v.add_child(stats_detail)
	var chart = hud.row(v,14)
	for i in range(7):
		var col = hud.stack(chart,4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var number_ = hud.label("",13)
		col.add_child(number_)
		bar_labels.append(number_)
		var bar = ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(100,14)
		var fill = StyleBoxFlat.new()
		fill.bg_color = Color("588d6b")
		bar.add_theme_stylebox_override("fill",fill)
		var back = StyleBoxFlat.new()
		back.bg_color = Color("d2c49e")
		bar.add_theme_stylebox_override("background",back)
		col.add_child(bar)
		bars.append(bar)
	source_label = hud.label("",14)
	v.add_child(source_label)
	hud.paragraph(v,"只存本机按键累计与每日汇总，不保存文字或输入顺序。旧版只有总次数，按键分布从新版开始积累。游戏行走、快捷键与钓鱼操作不计入；这里不推测打字准确率。",14)
	refresh()

func atlas_panel(v: VBoxContainer) -> void:
	hud.paragraph(v,"溪水从山林流过磨坊，麦香沿着小路飘进村子。你的每一次敲击，都在让这座小小溪谷长大。",19)
	var cards = hud.row(v,16)
	for i in range(3):
		var card = PanelContainer.new()
		card.custom_minimum_size.x = 292
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",hud.style(Color("ddcda5"),0,Color("b8a17b")))
		cards.add_child(card)
		var content = hud.stack(card,14)
		if i == 0: hud.crop_picture(content,0,156)
		elif i == 1: hud.bakery_picture(content,1,156)
		else:
			var picture = TextureRect.new()
			picture.texture = CREEK
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			picture.custom_minimum_size.y = 156
			content.add_child(picture)
		content.add_child(hud.label(["01  键盘农田","02  麦香小院","03  溪边小憩"][i],25))
		hud.paragraph(content,["你的日常起点。键盘滋养作物，职工照料收成，花圃陪伴嫩苗。","诺拉的面包房。选一份委托，送来麦子与面粉，看小院开炉迎客。","工作间隙去甩一竿。收集十二种溪鱼，把遇见的新朋友记进图鉴。"][i],17)
		var b = hud.button(["回到农田","去面包房","去钓鱼"][i],func(): hud.action.emit("travel",i),true)
		content.add_child(b)
		travel_buttons.append(b)
	hud.paragraph(v,"你外出时，农田照常生长，职工继续收获。随时返回，没有体力消耗，也不需要赶路倒计时。",17)
	var footer = hud.row(v)
	footer.add_child(hud.button("看看我的键盘热力图",func(): hud.action.emit("statistics",0)))
	footer.add_child(hud.button("回到溪谷全景",func(): hud.action.emit("overview",0)))

func pond_panel(v: VBoxContainer) -> void:
	var fish: FishingState = hud.state.fishing
	var locations = hud.row(v,10)
	for i in range(3):
		var b = hud.button(FishingState.SPOTS[i],func(): hud.action.emit("fish_spot",i),fish.spot == i)
		locations.add_child(b)
		spot_buttons.append(b)
	day_button = hud.button("",func(): hud.action.emit("time",0))
	locations.add_child(day_button)
	collection_label = hud.label("",19)
	collection_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collection_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	locations.add_child(collection_label)
	var stage = hud.row(v,16)
	fish_view = PondView.new()
	fish_view.model = fish
	fish_view.font = hud.body_font
	fish_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fish_view.pressed_water.connect(func(point):
		if fish.phase in ["idle","result"]: fish.aim = point.clamp(Vector2(0.4,0.18),Vector2(0.95,0.84))
		hud.action.emit("fish_down",0))
	fish_view.reel_released.connect(func(): hud.action.emit("fish_up",0))
	stage.add_child(fish_view)
	var panel = PanelContainer.new()
	panel.custom_minimum_size.x = 282
	panel.add_theme_stylebox_override("panel",hud.style(Color("d7c79e"),0,Color("a08b62")))
	stage.add_child(panel)
	var detail = hud.stack(panel,6)
	detail_image = FishArt.picture(selected_fish,136)
	detail.add_child(detail_image)
	detail_title = hud.label("",27)
	detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(detail_title)
	detail_description = hud.label("",15)
	detail_description.custom_minimum_size = Vector2(240,70)
	detail_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(detail_description)
	fish_status = hud.label("",15)
	fish_status.custom_minimum_size.y = 42
	fish_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(fish_status)
	fish_button = hud.button("",func(): pass,true)
	fish_button.button_down.connect(func(): hud.action.emit("fish_down",0))
	fish_button.button_up.connect(func(): hud.action.emit("fish_up",0))
	detail.add_child(fish_button)
	var caption = hud.row(v)
	caption.add_child(hud.label("溪鱼图鉴  ·  点击查看",20))
	var hint = hud.label("按住空格 / 鼠标收线，松开缓压 · 红色张力过满会挣脱",15)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caption.add_child(hint)
	var grid = GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	v.add_child(grid)
	for i in range(FishingState.FISH.size()):
		var card = Button.new()
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size = Vector2(208,83)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.pressed.connect(func(): selected_fish = i; refresh())
		grid.add_child(card)
		fish_cards.append(card)
		var picture = FishArt.picture(i,0)
		picture.position = Vector2(2,4)
		picture.size = Vector2(98,73)
		card.add_child(picture)
		fish_pictures.append(picture)
		var title = hud.label("",15)
		title.position = Vector2(101,16)
		card.add_child(title)
		fish_names.append(title)
		var count = hud.label("",13)
		count.position = Vector2(101,45)
		card.add_child(count)
		fish_counts.append(count)
	hud.paragraph(v,"钓鱼免费，收获自动入册；切换页面或应用会暂停这一竿，农场照常运转。",14)
	refresh()

func refresh() -> void:
	if is_instance_valid(heatmap):
		var stats: KeyStatistics = hud.state.statistics
		var values = stats.counts(period)
		heatmap.counts = values
		heatmap.queue_redraw()
		var keys = values.keys()
		keys.sort_custom(func(a,b): return int(values[a]) > int(values[b]) if int(values[a]) != int(values[b]) else int(a) < int(b))
		var top = "—" if keys.is_empty() else KeyboardFarm.key_name(int(keys[0]))
		stats_summary.text = "%s  %d 次敲击    ·    %d 个按键    ·    最常用 %s" % [["今天","近七天","累计"][period],KeyStatistics.total(values),keys.size(),top]
		var ranking: PackedStringArray = []
		for key in keys.slice(0,5): ranking.append("%s %d" % [KeyboardFarm.key_name(int(key)),int(values[key])])
		stats_detail.text = "常用键  " + "   ·   ".join(ranking) if not ranking.is_empty() else "还没有这一时段的记录。开始打字，第一片绿色就会出现。"
		var peak: int = 1
		var totals: Array[int] = []
		for i in range(7):
			var date = KeyStatistics.date_before(KeyStatistics.today(),6-i)
			var count = KeyStatistics.total(stats.days.get(date,{}))
			totals.append(count)
			peak = maxi(peak,count)
			bar_labels[i].text = ("今天" if i == 6 else date.substr(5)) + " · %d" % count
		for i in range(7): bars[i].value = 100.0*totals[i]/peak
		source_label.text = hud.input_status + ("  ·  按键分布始于 " + stats.started if not stats.started.is_empty() else "  ·  等待首次记录")
	if is_instance_valid(fish_status): refresh_fishing()

func refresh_fishing() -> void:
	var fish: FishingState = hud.state.fishing
	var count: int = fish.collection.reduce(func(a,b): return a+b,0)
	if observed_catches != count and not fish.last_catch.is_empty(): selected_fish = fish.last_catch.fish
	observed_catches = count
	var discovered: int = 0
	for i in range(12):
		var known: bool = fish.collection[i] > 0
		if known: discovered += 1
		fish_cards[i].add_theme_stylebox_override("normal",hud.style(Color("c7d39f") if i == selected_fish else Color("dfd0ab"),0,Color("728b59") if i == selected_fish else Color("b39d73")))
		fish_cards[i].add_theme_stylebox_override("hover",hud.style(Color("ebdfbf"),0,Color("8b956b")))
		fish_pictures[i].modulate = Color.WHITE if known else Color(0.18,0.24,0.22,0.7)
		fish_names[i].text = FishingState.FISH[i] if known else "???"
		fish_counts[i].text = ("×%d · " % fish.collection[i] if known else "未发现 · ") + FishingState.RARITIES[FishingState.SPECIES[i].rarity]
		fish_cards[i].tooltip_text = FishingState.SPECIES[i].hint
	collection_label.text = "发现 %d / 12 种  ·  收获 %d 条" % [discovered,count]
	var known: bool = fish.collection[selected_fish] > 0
	detail_image.texture = FishArt.texture(selected_fish)
	detail_image.modulate = Color.WHITE if known else Color(0.18,0.24,0.22,0.75)
	detail_title.text = FishingState.FISH[selected_fish] if known else "未知溪鱼"
	detail_description.text = FishingState.RARITIES[FishingState.SPECIES[selected_fish].rarity]+" · "+FishingState.SPECIES[selected_fish].hint
	if fish.records[selected_fish] > 0: detail_description.text += "\n最大记录 %.1f cm" % fish.records[selected_fish]
	if not fish.last_catch.is_empty() and selected_fish == fish.last_catch.fish: detail_description.text += "\n本次 %.1f cm · %s" % [fish.last_catch.length,fish.result]
	fish_status.text = "松手缓压！鱼线快绷断了" if fish.phase == "reeling" and fish.tension > 0.78 else fish.result
	fish_button.text = {"idle":"抛竿 · 免费","waiting":"等候咬钩…","bite":"按住！提竿收线","reeling":"松手缓压" if fish.holding else "按住收线","result":"再抛一竿"}.get(fish.phase,"抛竿")
	fish_button.disabled = fish.phase == "waiting"
	for i in range(3):
		spot_buttons[i].disabled = fish.phase in ["waiting","bite","reeling"]
		spot_buttons[i].text = ("● " if fish.spot == i else "") + FishingState.SPOTS[i]
	day_button.text = "夜晚 · 切换白天" if fish.night else "白天 · 切换夜晚"
	day_button.disabled = fish.phase in ["waiting","bite","reeling"]

func animate() -> void:
	if is_instance_valid(fish_view): fish_view.queue_redraw()
