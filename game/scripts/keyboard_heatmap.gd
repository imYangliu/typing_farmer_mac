class_name KeyboardHeatmap
extends Control
var counts: Dictionary = {}
var font: Font
var cells: Array = []

func _ready() -> void:
	custom_minimum_size.y = 294
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)
	mouse_exited.connect(func(): tooltip_text = "")

func _draw() -> void:
	if font == null: return
	cells.clear()
	var peak: int = 1
	for count in counts.values(): peak = maxi(peak,int(count))
	var unit: float = (size.x-8)/15.0
	for row in range(KeyboardFarm.STAT_ROWS.size()):
		var x: float = 4.0
		var y: float = 2.0 if row == 0 else 42.0+(row-1)*49.0
		var height: float = 31.0 if row == 0 else 43.0
		for key in KeyboardFarm.STAT_ROWS[row]:
			var rect = Rect2(x,y,float(key[2])*unit-5,height)
			draw_key(str(key[0]),int(key[1]),rect,peak,row == 0)
			x += float(key[2])*unit
	# The arrow cluster aligns with the bottom edge, with ↑ above ↓ and gaps above ←/→.
	for key in KeyboardFarm.STAT_ARROWS:
		var rect = Rect2(4+float(key[2])*unit,238+int(key[3])*23,unit-5,20)
		draw_key(str(key[0]),int(key[1]),rect,peak,true)

func draw_key(label_: String, code: int, rect: Rect2, peak: int, compact: bool) -> void:
	if code < 0:
		draw_style_box(key_style(Color("c4bea9")),rect)
		draw_string(font,rect.position+Vector2(0,20),label_,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,12,Color("77745f"))
		cells.append({"rect":rect,"code":code,"count":0})
		return
	var count: int = int(counts.get(str(code),0))
	# Square root keeps less-used keys distinguishable without inventing a ranking.
	var strength: float = sqrt(float(count)/peak)
	var color: Color = Color("fff9e7") if count == 0 else Color("c7e3a3").lerp(Color("23674d"),strength)
	draw_style_box(key_style(color),rect)
	var ink = Color("fff4cf") if strength > 0.55 else Color("394c37")
	var text_size: int = 11 if label_.length() > 5 else 14
	var baseline: float = rect.size.y*0.5+4 if compact else 17.0
	draw_string(font,rect.position+Vector2(6,baseline),label_,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-12,text_size,ink)
	var number_: String = str(count) if count < 100000 else "%.1fk" % (count/1000.0)
	draw_string(font,rect.position+Vector2(6,baseline if compact else 35.0),number_,HORIZONTAL_ALIGNMENT_RIGHT,rect.size.x-12,11 if compact else 12,ink)
	cells.append({"rect":rect,"code":code,"count":count})

func key_style(color: Color) -> StyleBoxFlat:
	var style_ = StyleBoxFlat.new()
	style_.bg_color = color
	style_.border_color = color.darkened(.26)
	style_.set_border_width_all(1)
	style_.border_width_bottom = 3
	style_.set_corner_radius_all(8)
	return style_

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		tooltip_text = ""
		for cell in cells:
			if cell.rect.has_point(event.position):
				if cell.code < 0:
					tooltip_text = "Touch ID / 电源 · 仅示意位置，不采集指纹或按键次数"
					break
				tooltip_text = "%s · %d 次 · 占当前统计 %.1f%%" % [KeyboardFarm.key_name(cell.code),cell.count,100.0*cell.count/maxi(1,KeyStatistics.total(counts))]
				break
