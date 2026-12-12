extends SceneTree
## 只在录片时运行。用真实场景演奏一段农场日常，摄影机和片名不进入游戏。
const UI = preload("res://scripts/storybook_ui.gd")
const Card = preload("res://scripts/post_art.gd")
const Motion = preload("res://scripts/storybook_motion.gd")
const CREAM = Color("fff4d5")
const PINE = Color("174737")
const INK = Color("422f20")
const MID = Vector2(720, 450)
const FPS = 60
const SHOTS = [12, 95, 266, 510, 548, 556, 565, 575, 585, 641, 779, 875, 1199, 1247, 1335, 1416, 1444, 1450, 1510, 1574, 1595, 1680, 1745, 1791, 1801, 1824, 1841, 1980]
var game
var hud: ValleyHUD
var art: Control
var fish: FishingState
var holding := false
var frame := -1
var raw := 0.0
var t := 0.0
var out := ""
var caption_gradient: GradientTexture2D
var stamps: Array[Texture2D] = []
var phase := "idle"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--demo" not in args or "--showcase" not in args:
		push_error("The trailer requires --demo --showcase")
		quit(1)
		return
	for arg in args:
		if arg.begins_with("--proof="): out = arg.trim_prefix("--proof=")
	call_deferred("start")

func start() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	hud = game.hud
	var state: ValleyState = game.state
	state.helper = false
	state.music_enabled = false
	state.sound = true
	state.expanded = false
	state.show_keys = true
	state.auto_replant = true
	state.selected = 0
	fish = state.fishing
	fish.rng.seed = 4
	for i in state.plot_count():
		var p: Dictionary = state.plots[i]
		p.crop = [0,1,2,0,2,3,1,0,1,2,3,0,0,1,2,0,1,2,0,2,1,0,3,0,1,2][i]
		p.growth = .64 if i in [1,7,10,19,23] else 1.0
	state.plots[12].growth = .96
	hud.refresh()
	hud.dashboard.hide()
	hud.toast_time = 0
	var titles := CanvasLayer.new()
	titles.layer = 8
	root.add_child(titles)
	art = Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	titles.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.draw.connect(titles_draw)
	caption_gradient = GradientTexture2D.new()
	caption_gradient.gradient = Gradient.new()
	caption_gradient.gradient.colors = PackedColorArray([Color("16251800"),Color("132518ea")])
	caption_gradient.fill_to = Vector2.DOWN
	for id in [5, 11, 17, 23]: stamps.append(Card.postcard(id))

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event,true)

func tap(code: int) -> void:
	key(code,true)
	key(code,false)

func direct() -> void:
	match frame:
		17, 45: tap(KEY_D)
		71: tap(KEY_F)
		98: tap(KEY_G)
		125: tap(KEY_H)
		152: tap(KEY_J)
		179: tap(KEY_K)
		234, 283: tap(KEY_SPACE)
		337: game.on_action("harvest_all",0)
		399: game.on_action("plant_all",0)
		464: game.pet()
		566:
			game.on_action("time",0)
			fish.select_spot(2)
			game.on_action("pond",0)
			hud.pages.pond.chrome.hide()
		626: tap(KEY_SPACE)
		848: hud.pages.pond.chrome.show()
		1170:
			for item in hud.pages.pond.chrome.get_children():
				item.visible = item == hud.pages.pond.catch_panel and fish.phase == "result"
		1434:
			hud.close_modal()
			game.on_action("post",0)
		1590: hud.hide()

	if fish.phase != phase:
		phase = fish.phase
		print("FRAME ",frame,"  ",phase,"  ",fish.last_catch)
	if phase == "bite" and fish.time_left < 3.36:
		holding = true
		key(KEY_SPACE,true)
	elif phase == "reeling":
		if holding and fish.tension >= .77:
			holding = false
			key(KEY_SPACE,false)
		elif not holding and fish.tension <= .36:
			holding = true
			key(KEY_SPACE,true)
	elif phase == "result" and holding:
		holding = false
		key(KEY_SPACE,false)

func camera(x: float, y: float, zoom: float) -> void:
	var center := Vector2(x,y)
	var margin := Vector2(720,405)/zoom
	center = center.clamp(margin, MID*2.0-margin)
	hud.transform = Transform2D(0,Vector2.ONE*zoom,0,MID-center*zoom)

func shot() -> void:
	if t < 3.7:
		var pull := smoothstep(2.74,3.70,t)
		camera(lerpf(449+144*t,720,pull),lerpf(351,421,pull),lerpf(2.45-.063*t,1.06,pull))
	elif t < 7.38:
		camera(720,421,1.06 + .043*smoothstep(3.7,7.38,t))
	elif t < 9.43:
		camera(1200+12*(t-7.38),205,3.0+.17*smoothstep(7.38,9.43,t))
	elif t < 11.87:
		camera(720,460,1+.085*smoothstep(9.43,11.87,t))
	elif t < 14.13:
		camera(940-105*smoothstep(13.41,14.12,t),535,2.17+.14*smoothstep(11.87,13.76,t))
	elif raw < 19.5:
		camera(720,488,1.04)
	elif t < 19.9:
		var finish := smoothstep(17.35,18.87,t)
		var closeup := 1.-smoothstep(16.36,17.96,t)
		camera(697+76*finish-82*closeup,481-60*finish+72*closeup,1.26+.098*finish+.48*closeup)
	else:
		var close := smoothstep(20.38,22.26,t)
		camera(720-260*close,435+47*close,1.0+.57*close)

func _process(_delta: float) -> bool:
	if game == null: return false
	frame += 1
	raw = frame / float(FPS)
	# 剪掉收线中部四秒，原始帧仍按正式规则运行。剪辑点与渲染脚本保持一致。
	t = raw if frame < 1170 else raw - 4.0
	direct()
	shot()
	art.queue_redraw()
	if out != "" and frame in SHOTS: proof(frame)
	if frame == 2039:
		var post: ValleyPost = game.state.post
		if fish.collection[11] != 1 or post.collected() != 6:
			push_error("The expected catch or sixth letter did not arrive")
		print("TRAILER: ",frame+1," frames, catch=",fish.collection[11],", letters=",post.collected())
	return frame >= 2040

func proof(index: int) -> void:
	await RenderingServer.frame_post_draw
	var capture := root.get_texture().get_image()
	capture.save_jpg(out.path_join("shot-%04d.jpg" % index),.94)

func lettering(words: String, at: Vector2, points: int, ink: Color, alpha := 1., border := 0, brush := true) -> void:
	var face := UI.BRUSH if brush else hud.medium_font as Font
	var length := face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	var start := at - Vector2(length/2,0)
	if border:
		art.draw_string_outline(face,start,words,HORIZONTAL_ALIGNMENT_LEFT,-1,points,border,Color("2d210e",alpha*.76))
	art.draw_string(face,start,words,HORIZONTAL_ALIGNMENT_LEFT,-1,points,Color(ink,alpha))

func badge(id: int, pos: Vector2, extent: float, radians := 0., alpha := 1.) -> void:
	art.draw_set_transform(pos,radians)
	art.draw_texture_rect(hud.paint.ornaments[id],Rect2(Vector2.ONE*(-extent*.5),Vector2.ONE*extent),false,Color(Color.WHITE,alpha))
	art.draw_set_transform(Vector2.ZERO)

func reveal(x: float) -> float:
	return smoothstep(0,.32,x)

func shade(start: float, end: float) -> float:
	return reveal(t-start)*reveal(end-t)

func stationery() -> void:
	art.draw_texture_rect_region(UI.BOOK, Rect2(0,0,1440,900), Rect2(130,127,950,575))

func chapters() -> void:
	stationery()
	var a := t-22.43
	var leave := 1.-smoothstep(25.76,26.12,t)
	var rise := reveal(a)*leave
	lettering("阿麦把四季寄给你",Vector2(720,210+20*(1-rise)),76,PINE,rise)
	for side in [-1,1]:
		Motion.spark(art,Vector2(720+side*332,180),14*rise,Color("da953f"),a*.44)
		Motion.spark(art,Vector2(720+side*360,159),6*rise,Color("da953f"),-a*.3)
	for i in 4:
		var u := a-.17-i*.45
		if u < 0: continue
		var r := clampf(u/.58,0,1)
		var drift := pow(1-r,3)
		var turn: float = [-.118,.063,-.061,.107][i]
		var x := 720+(i-1.5)*302+100*drift
		var y := 438-784*smoothstep(25.54+i*.07,25.91+i*.07,t)+76*(i%2)+606*drift+3.7*sin(u*2.52)-13*sin(r*PI)
		art.draw_set_transform(Vector2(x,y),turn+drift*.51+.18*exp(-7*u)*sin(16*u))
		for k in range(5,0,-1):
			art.draw_rect(Rect2(-168-k, -135-k+8,336+2*k,270+2*k),Color("7f3a120b"))
		art.draw_rect(Rect2(-168,-135,336,270),Color("fffcf4"))
		art.draw_texture_rect(stamps[i],Rect2(-158,-125,316,209),false)
		lettering(ValleyPost.ROUTES[i],Vector2(0,122),30,INK)
		art.draw_texture_rect(hud.paint.ornaments[UI.SPRING+i],Rect2(87,76,66,66),false)
		art.draw_texture_rect(hud.paint.ornaments[UI.TAPE],Rect2(-46,-181,92,92),false)
		art.draw_set_transform(Vector2.ZERO)
	lettering("四条邮路    ·    二十四封来信",Vector2(720,768),30,Color("815a31"),reveal(a-1.88)*leave,0,false)

func signature() -> void:
	stationery()
	var age := t-26.12
	var show := smoothstep(0,.53,age)
	var y := 465 + 26*(1-show)
	var card_x := 361-734*(1-show)
	art.draw_set_transform(Vector2(card_x,y),-.08-.06*(1-show))
	for k in 9:
		art.draw_rect(Rect2(-265-k,-315-k,542+2*k,672+2*k),Color("62391309"))
	art.draw_rect(Rect2(-270,-335,540,670),Color("fffdf6"))
	art.draw_texture_rect(UI.COVER,Rect2(-258,-322,516,645),false)
	art.draw_set_transform(Vector2.ZERO)
	badge(UI.TAPE,Vector2(card_x-23,y-330),159,.18)
	badge(UI.DAISIES,Vector2(card_x-265,743),212,-.33)
	var x := 1017.
	var z := reveal(age-.33)
	badge(UI.BUNDLE,Vector2(x,223),118,.04,show)
	for j in 4:
		var fade := reveal(age-.06-j*.081)
		var at := Vector2(x+(j-1.5)*149,456+28*(1-fade))
		lettering("溪谷农场"[j],at+Vector2(0,6),151,Color("d9b978"),fade)
		lettering("溪谷农场"[j],at,151,PINE,fade)
	var tail := reveal(age-.57)
	lettering("在 Mac 上，种一座键盘农场",Vector2(x,558+12*(1-z)),37,INK,z,0,false)
	for side in [-1,1]:
		var at := Vector2(x+side*65,675)
		art.draw_dashed_line(at,at+Vector2(side*142*tail,0),Color("ad773c",.74*tail),2.,6.)
		Motion.spark(art,Vector2(x+side*227,675),9*tail,Color("dc953a"),age*.52)
	var pop := maxf(0.,age-.58)
	var stamp := tail*(1.+.23*exp(-5*pop)*sin(16*pop))
	badge(UI.SEAL,Vector2(x,675),112*stamp,-.17,tail)
	lettering("macOS 14+",Vector2(x,788),23,Color("875634"),reveal(age-.92),0,false)

func wipe(cut: float, duration: float) -> void:
	# 金边圆形转场把农田和水面接在一起。封口时切换场景。
	var d := t-cut
	if absf(d) >= duration: return
	var radius := 935.*smoothstep(.09,1.,absf(d/duration))
	if radius < 2:
		art.draw_rect(Rect2(0,0,1440,900),CREAM)
	else:
		# 四段分开填色，避免闭合圆环的首尾重合导致三角剖分失败。
		for q in 4:
			var edge := PackedVector2Array()
			for j in 33:
				edge.append(MID + Vector2.from_angle((32*q+j)*TAU/128.)*radius)
			for j in range(32,-1,-1):
				edge.append(MID + Vector2.from_angle((32*q+j)*TAU/128.)*986.)
			art.draw_colored_polygon(edge,CREAM)
		art.draw_arc(MID,radius,0,TAU,128,Color("d49541"),7,true)
	var a := 1.-smoothstep(0,170,radius)
	if a > .01: badge(UI.SEAL,MID,172,-.08,a)

func titles_draw() -> void:
	if t < 3.25:
		var a := shade(-.11,3.19)
		art.draw_texture_rect(caption_gradient,Rect2(0,533,1440,370),false,Color(Color.WHITE,a))
		lettering("你的键盘，长麦子了",Vector2(720,761+22*(1-a)),72,CREAM,a,5)
	elif t < 7.38:
		var a := shade(3.35,7.23)
		var at := Vector2(720,165+17*(1.-a))
		lettering("按下空格，浇遍整片田",at,56,PINE,a)
		for side in [-1,1]:
			Motion.spark(art,at+Vector2(side*327,-22),13*a,Color("fff7d5"),t)
	elif t < 9.43:
		var a := shade(7.4,9.36)
		lettering("走，阿麦！",Vector2(345,376),74,PINE,a)
		lettering("去钓鱼",Vector2(335,493),96,PINE,shade(7.77,9.43))
	elif t >= 22.43 and t < 26.12: chapters()
	elif t >= 26.12: signature()
	wipe(566./60.,.51)
	wipe(19.9,.40)
	if t >= 22.08 and t < 22.43:
		var pos := 1460*(1.-smoothstep(22.08,22.43,t))
		art.draw_texture_rect_region(UI.BOOK, Rect2(pos,0,1440,900), Rect2(130,127,950,575))
		art.draw_rect(Rect2(pos-8,0,8,900),Color("845f3744"))
