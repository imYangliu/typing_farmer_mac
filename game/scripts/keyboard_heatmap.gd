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
	var unit: float = (size.x-12)/14.7
	for row in range(KeyboardFarm.STAT_ROWS.size()):
		var x: float = 4.0
		for key in KeyboardFarm.STAT_ROWS[row]:
			var rect = Rect2(x,row*49+2,float(key[2])*unit-5,43)
			var count: int = int(counts.get(str(key[1]),0))
			# Square root keeps less-used keys distinguishable without inventing a ranking.
			var strength: float = sqrt(float(count)/peak)
			var color: Color = Color("ddd2b3") if count == 0 else Color("bfd79c").lerp(Color("33735b"),strength)
			draw_style_box(key_style(color),rect)
			var ink = Color("fff4cf") if strength > 0.55 else Color("394c37")
			draw_string(font,rect.position+Vector2(8,17),str(key[0]),HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-12,14,ink)
			var number_: String = str(count) if count < 100000 else "%.1fk" % (count/1000.0)
			draw_string(font,rect.position+Vector2(8,35),number_,HORIZONTAL_ALIGNMENT_RIGHT,rect.size.x-16,12,ink)
			cells.append({"rect":rect,"code":int(key[1]),"count":count})
			x += float(key[2])*unit

func key_style(color: Color) -> StyleBoxFlat:
	var style_ = StyleBoxFlat.new()
	style_.bg_color = color
	style_.border_color = Color("9b916f")
	style_.set_border_width_all(1)
	style_.border_width_bottom = 3
	style_.set_corner_radius_all(3)
	return style_

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		tooltip_text = ""
		for cell in cells:
			if cell.rect.has_point(event.position):
				tooltip_text = "%s · %d 次 · 占当前统计 %.1f%%" % [KeyboardFarm.key_name(cell.code),cell.count,100.0*cell.count/maxi(1,KeyStatistics.total(counts))]
				break
