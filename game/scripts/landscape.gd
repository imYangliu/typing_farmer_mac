extends Node3D
## Connected valley terrain: the creek is a bounded strip, never a full-screen ocean.
var world
var hens: Array[Sprite3D] = []
var smoke: Array[MeshInstance3D] = []
var oven_glow: MeshInstance3D
var oven_light: OmniLight3D
var prep_table: Node3D
var bread_display: Node3D
var breakfast_garden: Node3D
var customer: Sprite3D
var flour_sacks: Node3D
var oven: Node3D
var bakery_sign: Label3D
var mill_sign: Label3D
var prop_targets: Dictionary = {}
const CREEK_SHADER = preload("res://shaders/creek.gdshader")
const Art = preload("res://scripts/pixel_art.gd")

func setup(owner_world: Node3D) -> void:
	world = owner_world
	terrain()

func creek_center(z: float) -> float:
	return 10.8 + 0.58*sin(z*0.19) + 0.28*sin(z*0.37) + 0.55*sin(maxf(0,z)*0.17)

func creek_width(z: float) -> float:
	return 1.75 + 0.30*sin(z*0.23) + 0.13*sin(z*1.1)

func terrain_patch(points: PackedVector2Array, y: float, surface: Material) -> MeshInstance3D:
	var triangles = Geometry2D.triangulate_polygon(points)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in triangles:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(points[index].x,y,points[index].y))
	var node = MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = surface
	add_child(node)
	return node

func terrain() -> void:
	var west: PackedVector2Array = []
	var east: PackedVector2Array = []
	var bank_w: PackedVector2Array = []
	var bank_e: PackedVector2Array = []
	for i in range(81):
		var z: float = -60.0+i*1.5
		var center: float = creek_center(z)
		var width_: float = creek_width(z)
		west.append(Vector2(center-width_/2,z))
		east.append(Vector2(center+width_/2,z))
		bank_w.append(Vector2(center-width_/2-0.32,z))
		bank_e.append(Vector2(center+width_/2+0.30,z))
	var left_land = PackedVector2Array([Vector2(-80,-60)])
	left_land.append_array(bank_w)
	left_land.append(Vector2(-80,60))
	terrain_patch(left_land,0,world.material(Color("92b778"))).name = "WestMeadow"
	var right_land = PackedVector2Array([Vector2(80,-60),Vector2(80,60)])
	var reverse_e = bank_e.duplicate()
	reverse_e.reverse()
	right_land.append_array(reverse_e)
	terrain_patch(right_land,0,world.material(Color("92b778"))).name = "EastMeadow"
	world.water_material = ShaderMaterial.new()
	world.water_material.shader = CREEK_SHADER
	var water_poly = west.duplicate()
	var reverse_river = east.duplicate()
	reverse_river.reverse()
	water_poly.append_array(reverse_river)
	terrain_patch(water_poly,-0.20,world.water_material).name = "NarrowCreek"
	var left_gravel = bank_w.duplicate()
	var reverse_w = west.duplicate()
	reverse_w.reverse()
	left_gravel.append_array(reverse_w)
	terrain_patch(left_gravel,-0.025,world.material(Color("887d66")))
	var right_gravel = east.duplicate()
	right_gravel.append_array(reverse_e)
	terrain_patch(right_gravel,-0.025,world.material(Color("887d66")))
	# Low retaining edges meet the lower water plane without an island-shaped cliff.
	for side in [-1,1]:
		for i in range(80):
			var a: Vector2 = west[i] if side < 0 else east[i]
			var b: Vector2 = west[i+1] if side < 0 else east[i+1]
			var near_structure: bool = absf(a.y-3.6) < 2.1 or absf(a.y+4.5) < 2.1
			var piece = world.box(self,Vector3((a.x+b.x)/2,-0.14,(a.y+b.y)/2),Vector3(0.24 if near_structure else 0.36,0.26,a.distance_to(b)+0.05),Color("71684d") if near_structure else Color("7d9959"))
			piece.rotation.y = atan2(b.x-a.x,b.y-a.y)

func decorate() -> void:
	groves()
	farm_paths()
	bridge()
	well(Vector3(-0.2,0,-4.9))
	workbench(Vector3(-2.3,0,-5.7))
	coop(Vector3(3.2,0,-5.9))
	produce_crate(Vector3(-8.6,0,1.6))
	entry_gate()
	for i in range(5):
		world.model("log",self,Vector3(-8.2+(i%2)*0.24,0.03+(i/2)*0.16,-5.1),0.7,PI/2)
	# A small kitchen garden sits behind the houses, outside the keyboard plot area.
	for i in range(3):
		world.box(self,Vector3(0.1+i*0.9,0.04,-8),Vector3(0.7,0.08,1.7),Color("80583d"))
		for j in range(3): world.pixel_sprite(self,11,Vector3(0.1+i*0.9,0.15,-8.6+j*0.6),0.52)
	chimney_smoke(Vector3(-6.55,4.06,-5.0))
	bakery_workshop()
	recruit_board()
	fishing_spot()

func farm_paths() -> void:
	world.path_line(Vector3(-7.65,0,6),Vector3(-6.0,0,9.5),1.15)
	world.path_line(Vector3(-6,0,9.5),Vector3(-5,0,14),1.15)
	world.path_line(Vector3(-5,0,14),Vector3(-8,0,23),1.05)
	world.path_line(Vector3(-3.3,0,-2.3),Vector3(-1.5,0,-4.5),0.8)
	world.path_line(Vector3(-1.5,0,-4.5),Vector3(4.7,0,-4.6),0.75)
	world.path_line(Vector3(4.7,0,-4.6),Vector3(6.7,0,-2.2),0.75)
	var center: float = creek_center(3.6)
	world.path_line(Vector3(6.8,0,5.0),Vector3(center-2,0,3.6),1.05)
	world.path_line(Vector3(center+2,0,3.6),Vector3(16,0,1.7),1.05)
	world.path_line(Vector3(16,0,1.7),Vector3(21,0,-4),0.9)

func groves() -> void:
	# Separate tree groups give the eye breaks and preserve the view of farm objects.
	var trees = [Vector3(-11,0,-7),Vector3(-9.7,0,-9),Vector3(-7.3,0,-10.5),Vector3(-4.7,0,-10.5),Vector3(-3.3,0,-12.7),Vector3(0.5,0,-13.5),Vector3(4.0,0,-11.5),Vector3(6.4,0,-10.6),Vector3(8.2,0,-9.3),Vector3(-12.5,0,-3.7),Vector3(-13.7,0,-0.7),Vector3(-14,0,4.5),Vector3(-12.5,0,8.0),Vector3(-10.4,0,11.2)]
	for i in range(trees.size()):
		world.pixel_sprite(self,3 if i in [2,9] else i%3,trees[i],3.0+world.rng.randf()*0.6)
		for j in range(2):
			world.pixel_sprite(self,11,trees[i]+Vector3(0.7+j*0.5,0.02,0.3),0.75)
	for i in range(17):
		var z: float = -18+i*2.2
		world.pixel_sprite(self,2 if i%3 else 1,Vector3(creek_center(z)+4.2+world.rng.randf()*2,0,z),2.5+world.rng.randf()*0.8)
	for i in range(24):
		var x: float = -20+world.rng.randf()*28
		var z: float = -15-world.rng.randf()*14
		world.pixel_sprite(self,i%3,Vector3(x,0,z),3.0+world.rng.randf())
	# Low plants frame paths and banks; no tall decoration intrudes on the 36 plots.
	for i in range(85):
		var x: float = world.rng.randf_range(-17,18)
		var z: float = world.rng.randf_range(-13,18)
		if x > -8.0 and x < 9.2 and z > -8.8 and z < 8: continue
		if absf(x-creek_center(z)) < creek_width(z)/2+0.5: continue
		if z > 8 and absf(x+6) < 1.5: continue
		world.pixel_sprite(self,7 if i%3==0 else 4,Vector3(x,0.02,z),0.35+world.rng.randf()*0.5)
	for i in range(15):
		var z: float = -11+i*1.6
		var x: float = creek_center(z) + creek_width(z)/2+0.35
		world.pixel_sprite(self,15,Vector3(x,0.02,z),0.60)
		if i%3==0: world.model("stone_smallA",self,Vector3(x+0.5,0.02,z+0.35),0.6)
	for i in range(19):
		var z: float = -10+i*1.05
		if absf(z-3.6) < 1.25 or absf(z+4.5) < 1.1: continue
		var x: float = creek_center(z)-creek_width(z)/2
		world.model("stone_smallB",self,Vector3(x-0.08,-0.06,z),0.35+world.rng.randf()*0.45,world.rng.randf()*TAU)
		if i%3==0: world.pixel_sprite(self,15,Vector3(x-0.38,0.02,z),0.54)
	for i in range(8):
		world.pixel_sprite(self,7,Vector3(-5.3+i*1.35,0.03,7.35+sin(i)*0.22),0.55)
	for x in range(7):
		if x != 3: world.model("fence_simple",self,Vector3(-5.4+x*1.9,0,5.3),1.4)

func bridge() -> void:
	var x: float = creek_center(3.6)
	var deck = Node3D.new()
	add_child(deck)
	deck.position = Vector3(x,0.05,3.6)
	for i in range(13):
		world.box(deck,Vector3(-1.95+i*0.325,0.10,0),Vector3(0.31,0.16,1.45),Color("8b6845"))
		for side in [-1,1]: world.cylinder(deck,Vector3(-1.95+i*0.325,0.185,side*0.56),0.026,0.014,Color("5a5341"),8)
	for side in [-1,1]:
		world.box(deck,Vector3(0,0.03,side*0.54),Vector3(4.35,0.18,0.14),Color("715239"))
		world.box(deck,Vector3(0,0.72,side*0.77),Vector3(4.25,0.11,0.10),Color("715239"))
		for px in [-2.05,0,2.05]:
			world.box(deck,Vector3(px,0.42,side*0.77),Vector3(0.12,0.9,0.12),Color("715239"))
			world.box(deck,Vector3(px,0.91,side*0.77),Vector3(0.18,0.08,0.18),Color("aa8960"))
		for section in [-1,1]:
			world.Architecture.beam(world,deck,Vector3(section*0.1,0.27,side*0.77),Vector3(section*1.95,0.70,side*0.77),0.055,Color("806246"))

func interactable(parent: Node3D, action_: String, description: String, size_: Vector3, pos: Vector3) -> void:
	var body = StaticBody3D.new()
	body.set_meta("action",action_)
	body.set_meta("hint",description)
	body.position = pos
	var shape = CollisionShape3D.new()
	var bounds = BoxShape3D.new()
	bounds.size = size_
	shape.shape = bounds
	body.add_child(shape)
	parent.add_child(body)
	prop_targets[action_] = parent.position+pos

func well(pos: Vector3) -> void:
	var node = Node3D.new()
	add_child(node)
	node.position = pos
	world.cylinder(node,Vector3(0,0.13,0),0.88,0.26,Color("887d66"),12)
	for i in range(12):
		var angle: float = i*TAU/12
		var stone = world.box(node,Vector3(sin(angle)*0.64,0.5,cos(angle)*0.64),Vector3(0.34,0.55,0.26),Color("887d66"))
		stone.rotation.y = angle
	var water = world.cylinder(node,Vector3(0,0.35,0),0.51,0.03,Color("73b6ba"),16)
	water.material_override = world.water_material
	for side in [-1,1]: world.box(node,Vector3(side*0.76,1.0,0),Vector3(0.11,1.8,0.13),Color("715239"))
	world.box(node,Vector3(0,1.88,0),Vector3(1.7,0.12,0.14),Color("715239"))
	world.cylinder(node,Vector3(0.25,1.28,0),0.015,1.2,Color("b9a477"),6)
	world.cylinder(node,Vector3(0.25,0.72,0),0.16,0.24,Color("8b6845"),8)
	for i in range(14):
		var angle: float = i*TAU/14
		var coping = world.box(node,Vector3(sin(angle)*0.65,0.81,cos(angle)*0.65),Vector3(0.29,0.11,0.34),Color("ada386") if i%3 else Color("968e75"))
		coping.rotation.y = angle
	var spindle = world.cylinder(node,Vector3(0,1.45,0),0.085,1.65,Color("997647"),12)
	spindle.rotation.z = PI/2
	world.Architecture.beam(world,node,Vector3(0.92,1.45,0),Vector3(0.92,1.45,0.25),0.045,Color("5f604e"))
	world.Architecture.beam(world,node,Vector3(0.92,1.45,0.25),Vector3(0.92,1.23,0.25),0.045,Color("5f604e"))
	for height in [0.64,0.80]:
		var band = TorusMesh.new(); band.inner_radius = 0.145; band.outer_radius = 0.17; band.rings = 12; band.ring_segments = 4
		world.shape(node,band,Vector3(0.25,height,0),Color("525746"))
	interactable(node,"water_all","水井 · 选择一块嫩苗照料",Vector3(1.8,1.6,1.5),Vector3(0,0.8,0))

func workbench(pos: Vector3) -> void:
	var node = Node3D.new()
	add_child(node)
	node.position = pos
	world.box(node,Vector3(0,0.7,0),Vector3(1.6,0.16,0.85),Color("8b6845"))
	for x in [-0.65,0.65]:
		for z in [-0.29,0.29]: world.box(node,Vector3(x,0.33,z),Vector3(0.13,0.65,0.13),Color("715239"))
	world.box(node,Vector3(-0.30,0.84,0),Vector3(0.6,0.12,0.3),Color("b7a07a"))
	var handle = world.box(node,Vector3(0.38,0.83,0),Vector3(0.08,0.08,0.58),Color("775641"))
	handle.rotation.y = -0.35
	world.box(node,Vector3(0.45,0.87,-0.21),Vector3(0.31,0.18,0.17),Color("7e8884"))
	interactable(node,"build","工作台 · 建设农场",Vector3(1.9,1.0,1.1),Vector3(0,0.5,0))

func produce_crate(pos: Vector3) -> void:
	var node = Node3D.new()
	add_child(node)
	node.position = pos
	world.box(node,Vector3(0,0.32,0),Vector3(1.0,0.65,0.82),Color("8b6845"))
	for x in [-0.49,0.49]: world.box(node,Vector3(x,0.37,0),Vector3(0.08,0.78,0.88),Color("715239"))
	world.pixel_sprite(node,15,Vector3(0,0.73,0),0.85,true)
	world.box(node,Vector3(0.85,0.20,0.28),Vector3(0.56,0.4,0.58),Color("8b6845"))
	world.pixel_sprite(node,10,Vector3(0.85,0.43,0.28),0.52)
	interactable(node,"inventory","收成箱 · 整理背包与出售",Vector3(1.8,1.25,1.1),Vector3(0.32,0.63,0))

func coop(pos: Vector3) -> void:
	var house = Node3D.new()
	add_child(house)
	house.position = pos
	house.scale = Vector3.ONE*0.62
	world.box(house,Vector3(0,0.9,0),Vector3(2.4,1.8,2.0),Color("8b6845"))
	world.roof(house,2.8,2.5,1.8,Color("ac5b43"))
	world.box(house,Vector3(0,0.6,1.04),Vector3(0.7,1.1,0.06),Color("403525"))
	var ramp = world.box(house,Vector3(0,0.13,1.55),Vector3(0.8,0.08,1.2),Color("715239"))
	ramp.rotation.x = 0.12
	world.box(self,Vector3(pos.x,0.035,pos.z+1.9),Vector3(2.8,0.055,2.2),Color("d1c4a0"))
	for x in [-1.45,1.45]:
		for j in range(3):
			var fence = world.model("fence_simple",self,pos+Vector3(x,0,0.95+j*0.8),0.58,PI/2)
	for i in range(2):
		var hen = world.pixel_sprite(self,12+i,pos+Vector3(-0.5+i*1.0,0.05,1.8),0.65,true)
		hen.set_meta("origin",hen.position)
		hens.append(hen)

func entry_gate() -> void:
	for side in [-1,1]:
		world.box(self,Vector3(-6+side*0.95,0.52,8.5),Vector3(0.22,1.05,0.22),Color("887d66"))
		for i in range(3):
			world.model("fence_simple",self,Vector3(-6+side*(1.5+i*0.95),0,8.5),0.74)
	world.model("sign",self,Vector3(-4.4,0,9.0),1.3,0.4)
	world.pixel_sprite(self,7,Vector3(-4.4,0.04,9.0),0.65)

func chimney_smoke(pos: Vector3) -> void:
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.68,0.68,0.58,0.12)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(4):
		var puff = world.ball(self,pos,Vector3.ONE*0.28,Color.WHITE)
		puff.material_override = material.duplicate()
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.set_meta("origin",pos)
		smoke.append(puff)

func bakery_workshop() -> void:
	# Each community delivery enables a visible stage; display nodes never grant rewards.
	prep_table = Node3D.new()
	add_child(prep_table)
	prep_table.position = Vector3(-7.65,0,-2.9)
	world.box(prep_table,Vector3(0,0.62,0),Vector3(1.6,0.18,0.82),Color("8b6845"))
	for x in [-0.65,0.65]:
		for z in [-0.28,0.28]: world.box(prep_table,Vector3(x,0.29,z),Vector3(0.12,0.6,0.12),Color("715239"))
	bread_display = Node3D.new()
	prep_table.add_child(bread_display)
	var bread = Art.bakery_sprite(bread_display,1,Vector3(0,0.74,0),1.2)
	world.pixel_sprites.append(bread)
	interactable(self,"orders","诺拉的面包房 · 委托与开店进度",Vector3(2.0,1.6,1.0),Vector3(-5.8,0.8,-2.95))
	interactable(self,"mill","水车磨坊 · 加工面粉",Vector3(2.0,1.6,1.1),Vector3(7.6,0.8,-3.1))
	flour_sacks = Node3D.new()
	add_child(flour_sacks)
	for i in range(2):
		var sack = Art.bakery_sprite(flour_sacks,0,Vector3(8.3+i*0.65,0.05,-2.4),0.8)
		world.pixel_sprites.append(sack)
	customer = Art.bakery_sprite(self,2,Vector3(-7.7,0.04,6.0),1.05)
	world.pixel_sprites.append(customer)
	breakfast_garden = Node3D.new()
	add_child(breakfast_garden)
	breakfast_garden.position = Vector3(-10.0,0,-1.0)
	world.box(breakfast_garden,Vector3(0,0.10,0),Vector3(2.7,0.2,3.0),Color("887d66"))
	world.box(breakfast_garden,Vector3(1.5,0.04,0.5),Vector3(0.5,0.08,1.1),Color("887d66"))
	world.cylinder(breakfast_garden,Vector3(0,0.85,0),0.78,0.13,Color("8b6845"),12)
	world.cylinder(breakfast_garden,Vector3(0,0.50,0),0.16,0.65,Color("715239"),8)
	for z in [-1.0,1.0]:
		world.box(breakfast_garden,Vector3(0,0.45,z),Vector3(1.2,0.16,0.4),Color("8b6845"))
		for x in [-0.4,0.4]: world.box(breakfast_garden,Vector3(x,0.27,z),Vector3(0.13,0.4,0.25),Color("715239"))
	var basket = Art.bakery_sprite(breakfast_garden,1,Vector3(0,0.95,0),0.8)
	world.pixel_sprites.append(basket)
	for z in [-1.25,0,1.25]:
		world.box(breakfast_garden,Vector3(-1.2,0.3,z),Vector3(0.35,0.5,0.55),Color("8b6845"))
		world.pixel_sprite(breakfast_garden,7,Vector3(-1.2,0.57,z),0.6)
	world.path_line(Vector3(-7.65,0,0),Vector3(-9.0,0,-0.5),0.8)
	bakery_sign = status_sign(Vector3(-5.8,2.3,-2.5))
	mill_sign = status_sign(Vector3(7.8,2.8,-2.8))
	oven = Node3D.new()
	add_child(oven)
	oven.position = Vector3(-8.7,0,-4.6)
	world.box(oven,Vector3(0,0.5,0),Vector3(1.25,1.0,1.15),Color("9a826e"))
	world.ball(oven,Vector3(0,1.02,0),Vector3(1.3,0.9,1.2),Color("9a826e"))
	world.box(oven,Vector3(0,0.85,0.59),Vector3(0.76,0.52,0.06),Color("352b23"))
	var embers = world.box(oven,Vector3(0,0.64,0.63),Vector3(0.60,0.10,0.04),Color("f7cb79"))
	world.emissive(embers)
	oven_glow = embers
	oven_light = OmniLight3D.new()
	oven_light.position = Vector3(0,0.8,0.82)
	oven_light.light_color = Color("ffb05c")
	oven_light.omni_range = 2.0
	oven.add_child(oven_light)
	for i in range(9):
		var angle: float = i*PI/8
		var brick = world.box(oven,Vector3(cos(angle)*0.43,0.83+sin(angle)*0.37,0.64),Vector3(0.19,0.14,0.18),Color("b38b63"))
		brick.rotation.z = angle-PI/2
	world.box(oven,Vector3(0,0.55,0.78),Vector3(1.4,0.12,0.5),Color("887d66"))

func status_sign(pos: Vector3) -> Label3D:
	var sign_ = Label3D.new()
	sign_.position = pos
	sign_.font_size = 32
	sign_.pixel_size = 0.008
	sign_.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_.modulate = Color("f3d5a1")
	sign_.outline_size = 6
	sign_.outline_modulate = Color("3d3528")
	add_child(sign_)
	return sign_

func animate(time: float, state: ValleyState) -> void:
	prep_table.visible = state.bakery_stage >= 1
	bread_display.visible = state.bakery_stage >= 2
	breakfast_garden.visible = state.bakery_stage >= 3
	customer.visible = state.bakery_stage >= 2
	oven.visible = state.bakery_stage >= 2
	oven_light.light_energy = 0.65+sin(time*7.3)*0.07+sin(time*11.7)*0.035
	flour_sacks.visible = state.watermill
	bakery_sign.text = ["面包房 · 等待新麦","备料中 · 需要面粉","面包出炉了","花田早餐会"][state.bakery_stage]
	mill_sign.text = "磨粉中 · %d 秒" % ceili(state.mill_remaining) if state.mill_batch > 0 else ""
	if customer.visible:
		var visit: float = fmod(time,32.0)
		# Enter along the side path, stop at the stall, then leave carrying bread.
		var z: float = lerpf(6.0,-1.8,clampf(visit/12.0,0,1)) if visit < 16 else lerpf(-1.8,6.0,clampf((visit-16)/12.0,0,1))
		customer.position = Vector3(-7.7,0.04,z)
		customer.region_rect = Art.bakery_region(2 if visit < 16 else 3)

	for i in range(hens.size()):
		var t: float = fmod(time+i*3.1,10.0)
		var walking: bool = t < 2.0 or (t >= 6.0 and t < 8.0)
		var stride: float = clampf(t/2,0,1) if t < 6 else 1.0-clampf((t-6)/2,0,1)
		var origin: Vector3 = hens[i].get_meta("origin")
		hens[i].position = origin+Vector3(stride*0.35,absf(sin(t*12))*0.016 if walking else 0,0)
		hens[i].flip_h = t >= 6
		hens[i].region_rect = Art.region(12+(int(t*6)%2 if walking else 0),true)
		hens[i].rotation.z = sin(t*13)*0.065 if t > 3 and t < 4.5 else 0
	for i in range(smoke.size()):
		smoke[i].visible = state.bakery_stage >= 2
		var t: float = fmod(time*0.17+i*0.25,1.0)
		smoke[i].position = smoke[i].get_meta("origin")+Vector3(t*0.9,t*1.5,0)
		smoke[i].scale = Vector3.ONE*(0.55+sin(t*PI)*0.8)
		smoke[i].material_override.albedo_color.a = sin(t*PI)*0.10

func recruit_board() -> void:
	var board = Node3D.new()
	add_child(board)
	board.position = Vector3(-3.5,0,7.0)
	for x in [-0.5,0.5]: world.box(board,Vector3(x,0.8,0),Vector3(0.10,1.6,0.12),Color("715239"))
	world.box(board,Vector3(0,1.32,0),Vector3(1.3,0.75,0.12),Color("8b6845"))
	world.box(board,Vector3(0,1.32,0.075),Vector3(0.95,0.51,0.02),Color("edddaf"))
	var label_ = status_sign(Vector3(-3.5,1.35,7.12))
	label_.text = "招募职工"
	label_.font_size = 26
	interactable(board,"staff","招募牌 · 雇佣与管理职工",Vector3(1.5,1.8,0.5),Vector3(0,0.9,0))
	# A footbridge and a gap in the fence make the keyboard field reachable on foot.
	for i in range(5): world.box(self,Vector3(-0.44+i*0.22,0.22,4.25),Vector3(0.21,0.10,1.08),Color("8b6845"))

func fishing_spot() -> void:
	var spot = Node3D.new()
	spot.position = Vector3(8.8,0,5.8)
	add_child(spot)
	world.box(spot,Vector3(0,0.3,0),Vector3(0.75,0.12,0.45),Color("8b6845"))
	for x in [-0.25,0.25]: world.box(spot,Vector3(x,0.15,0),Vector3(0.10,0.3,0.4),Color("715239"))
	var pole = world.box(spot,Vector3(0.45,0.8,-0.2),Vector3(0.035,1.8,0.035),Color("a58850"))
	pole.rotation.z = -0.35
	var sign_ = status_sign(Vector3(8.8,1.4,5.8))
	sign_.text = "溪边钓鱼"
	sign_.font_size = 26
	interactable(spot,"pond","溪边小憩 · 免费钓鱼与鱼类图鉴",Vector3(1.2,1.5,0.9),Vector3(0,0.6,0))
