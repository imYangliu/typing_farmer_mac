class_name FishingView
extends Control
signal pressed_water(point: Vector2)
signal reel_released
const BACKGROUND = preload("res://assets/pixel/creek-retreat.png")
var model: FishingState
var font: Font
var textures: Array[Texture2D] = []
var time: float = 0.0
var hover = Vector2(-1,-1)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = FishArt.material()
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	custom_minimum_size = Vector2(640,388)
	for i in range(12): textures.append(FishArt.texture(i))
	mouse_exited.connect(func(): hover = Vector2(-1,-1); queue_redraw())

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func water_rect() -> Rect2:
	return Rect2(size*Vector2(0.40,0.18),size*Vector2(0.55,0.66))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion: hover = event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and (water_rect().has_point(event.position) or model.phase in ["bite","reeling"]): pressed_water.emit(event.position/size)
		elif not event.pressed: reel_released.emit()
		accept_event()

func _draw() -> void:
	if model == null or font == null: return
	var factor: float = maxf(size.x/BACKGROUND.get_width(),size.y/BACKGROUND.get_height())
	var extent = BACKGROUND.get_size()*factor
	var backdrop = Rect2((size-extent)/2,extent)
	draw_texture_rect(BACKGROUND,backdrop,false,Color("8b9ebe") if model.night else Color.WHITE)
	# Fish shadows, ripples and the line are live elements over the illustrated creek.
	for i in range(5):
		var point = Vector2(size.x*(0.49+0.075*i)+sin(time*0.5+i*2)*18,size.y*(0.30+0.1*(i%3)))
		draw_set_transform(point,sin(time*0.45+i)*0.2)
		draw_texture_rect(textures[[0,1,7,8,9][i]],Rect2(-24,-16,48,32),false,Color(0.1,0.25,0.28,0.40))
		draw_set_transform(Vector2.ZERO)
	if model.phase in ["idle","result"] and water_rect().has_point(hover):
		draw_arc(hover,17+sin(time*4)*2,0,TAU,32,Color(1,0.94,0.64,0.8),2)
		draw_line(hover-Vector2(24,0),hover+Vector2(24,0),Color(1,0.94,0.64,0.5),1)
		draw_line(hover-Vector2(0,24),hover+Vector2(0,24),Color(1,0.94,0.64,0.5),1)
	if model.phase in ["waiting","bite","reeling"]:
		var bobber: Vector2 = model.aim*size
		var origin: Vector2 = backdrop.position+backdrop.size*Vector2(0.33,0.51)
		if model.phase == "reeling":
			bobber = bobber.lerp(origin+Vector2(25,40),model.progress*0.6)
			bobber += Vector2(sin(model.clock*4)*12,cos(model.clock*6)*4)
			var fish_pos = bobber+Vector2(34,22)
			draw_set_transform(fish_pos,sin(model.clock*4)*0.12)
			draw_texture_rect(textures[model.hooked],Rect2(-48,-32,96,64),false,Color(0.75,0.89,0.93,0.82))
			draw_set_transform(Vector2.ZERO)
		draw_line(origin,bobber,Color("f0e4be") if model.tension < 0.8 else Color("ed8062"),1.5)
		for i in range(3):
			var wave: float = fmod(time*0.8+i*0.33,1.0)
			draw_set_transform(bobber,0,Vector2(1,0.38))
			draw_arc(Vector2.ZERO,8+wave*35,0,TAU,36,Color(0.82,0.95,0.88,(1-wave)*0.6),2)
			draw_set_transform(Vector2.ZERO)
		bobber.y += sin(time*(12 if model.phase == "bite" else 4))*3
		draw_rect(Rect2(bobber-Vector2(4,6),Vector2(8,13)),Color("fff0c9"))
		draw_rect(Rect2(bobber-Vector2(4,6),Vector2(8,6)),Color("c86747"))
		if model.phase == "bite":
			draw_circle(bobber+Vector2(0,-40),19,Color("e9b85d"))
			draw_string(font,bobber+Vector2(-5,-31),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,28,Color("513823"))
		if model.phase == "reeling":
			meter(Rect2(20,size.y-65,size.x-40,12),model.progress,Color("b9d788"))
			meter(Rect2(20,size.y-38,size.x-40,12),model.tension,Color("ee8b68") if model.tension > 0.78 else Color("80bac1"))
			draw_string(font,Vector2(22,size.y-76),"收获进度",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("fff1cf"))
			draw_string(font,Vector2(size.x-172,size.y-76),"松手缓压！" if model.tension > 0.78 else "鱼线张力",HORIZONTAL_ALIGNMENT_RIGHT,150,14,Color("fff1cf"))
	elif model.phase == "result" and not model.last_catch.is_empty():
		var p = Vector2(size.x*0.67,size.y*0.50+sin(time*2)*5)
		draw_circle(p,89,Color(0.12,0.25,0.24,0.8))
		for i in range(8):
			var angle: float = time*0.25+i*TAU/8
			var dot = p+Vector2(cos(angle),sin(angle))*101
			draw_rect(Rect2(dot-Vector2(2,2),Vector2(4,4)),Color("f8dda0"))
		draw_texture_rect(textures[model.last_catch.fish],Rect2(p-Vector2(110,82),Vector2(220,164)),false)
		draw_string(font,p+Vector2(-100,122),model.result,HORIZONTAL_ALIGNMENT_CENTER,200,23,Color("ffe2a0"))
	var caption: String = FishingState.SPOTS[model.spot]+(" · 夜" if model.night else " · 昼")
	draw_rect(Rect2(12,12,180,32),Color(0.12,0.21,0.18,0.85))
	draw_string(font,Vector2(23,34),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("fff1cf"))
	if model.phase == "idle":
		draw_rect(Rect2(size.x*0.48,size.y*0.48,260,42),Color(0.12,0.21,0.18,0.8))
		draw_string(font,Vector2(size.x*0.48+15,size.y*0.48+28),"点击水面，抛出第一竿",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("fff1cf"))

func meter(rect: Rect2, amount: float, color: Color) -> void:
	draw_rect(rect.grow(3),Color("243f3c"))
	draw_rect(rect,Color("476464"))
	draw_rect(Rect2(rect.position,Vector2(rect.size.x*amount,rect.size.y)),color)
