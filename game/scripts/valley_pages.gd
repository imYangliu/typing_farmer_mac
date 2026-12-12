class_name ValleyPages
extends RefCounted
const Heatmap = preload("res://scripts/keyboard_heatmap.gd")
const Pond = preload("res://scripts/fishing_page.gd")
var hud
var period: int = 0
var heatmap: KeyboardHeatmap
var stats_summary: Label
var stats_detail: Label
var source_label: Label
var bars: Array[ProgressBar] = []
var bar_labels: Array[Label] = []
var pond
var period_buttons: Array[Button] = []

func clear() -> void:
	heatmap = null
	stats_summary = null
	stats_detail = null
	source_label = null
	bars.clear()
	bar_labels.clear()
	pond = null
	period_buttons.clear()

func pond_panel(parent: Control) -> void:
	pond = Pond.new()
	parent.add_child(pond)
	pond.setup(hud)

func statistics_panel(v: VBoxContainer) -> void:
	var r = hud.row(v,12)
	for i in range(3):
		var b = hud.button(["今天","近七天","累计"][i],func():
			period = i
			hud.show_modal("statistics"),period == i)
		hud.page_tab(b,period == i)
		r.add_child(b)
		period_buttons.append(b)
	var legend = hud.label("颜色越深，敲击越多  ·  指向按键查看占比",15)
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
		var fill = hud.bar_style(Color("4a8765"))
		bar.add_theme_stylebox_override("fill",fill)
		var back = hud.bar_style(Color("e6d2a2"))
		bar.add_theme_stylebox_override("background",back)
		col.add_child(bar)
		bars.append(bar)
	source_label = hud.label("",14)
	v.add_child(source_label)
	hud.paragraph(v,"只存本机按键累计与每日汇总，不保存文字或输入顺序。不记录钓鱼操作。",14)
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
	if is_instance_valid(pond): pond.refresh()
