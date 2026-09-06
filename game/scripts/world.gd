class_name ValleyWorld
extends Node3D
## One 3D world owns depth, shadows and animation; UI only projects world anchors.

const Architecture = preload("res://scripts/architecture.gd")
const Landscape = preload("res://scripts/landscape.gd")
var landscape: Node3D
const Art = preload("res://scripts/pixel_art.gd")
const Layout = preload("res://scripts/keyboard_farm.gd")
var pixel_sprites: Array[Sprite3D] = []
var dog_facing: int = 4
var dog_stride: float = 0.0
var dog_sprite: Sprite3D
var baker: Sprite3D
var space_water: MeshInstance3D
var plot_nodes: Array[Node3D] = []
var crop_nodes: Array[Node3D] = []
var rims: Array[Node3D] = []
var flower_rims: Array[Node3D] = []
var quality_marks: Array[Label3D] = []
var soils: Array[MeshInstance3D] = []
var crop_stages: Array = []
var dog: Node3D
var wheel: Node3D
var wheel_speed: float = 0.0
var mill_drops: Array[MeshInstance3D] = []
var mill_water: Node3D
var warm_lights: Array[OmniLight3D] = []
var lanterns: Array[MeshInstance3D] = []
var flowers: Array[Node3D] = []
var water_material: ShaderMaterial
var time: float = 0.0
var dog_target: Vector3 = Vector3(1, 0, 6)
var rng = RandomNumberGenerator.new()
var materials: Dictionary = {}
var scene_cache: Dictionary = {}
var asset_materials: Dictionary = {}
var foliage: Array[Node3D] = []
var night: bool = false
var sun: DirectionalLight3D
var environment: WorldEnvironment
var helper_active: bool = false

func material(color: Color, roughness: float = 0.9) -> Material:
	var key: String = color.to_html() + str(roughness)
	if materials.has(key):
		return materials[key]
	var tiles = {"92b778":0,"7d9959":0,"71684d":7,"d1c4a0":2,"80583d":1,"65744c":8,"edddaf":5,"d2c0a0":5,"ac5b43":4,"647b77":12,"887d66":3,"715239":6,"775641":6,"8b6845":11,"9a826e":13,"b7a07a":15}
	if tiles.has(color.to_html(false)):
		var textured = Art.surface(tiles[color.to_html(false)], 0.5 if color.to_html(false) in ["92b778","7d9959"] else 0.65)
		if color.to_html(false) == "d1c4a0": textured.set_shader_parameter("tint",Color("b5b99c"))
		if color.to_html(false) in ["ac5b43","647b77"]: textured.set_shader_parameter("tint",Color("c5c7ba"))
		materials[key] = textured
		return textured
	var m = StandardMaterial3D.new()
	m.albedo_color = color.srgb_to_linear()
	m.roughness = roughness
	materials[key] = m
	return m

func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh = BoxMesh.new()
	mesh.size = size
	return shape(parent, mesh, pos, color)

func shape(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color)
	node.position = pos
	parent.add_child(node)
	return node

func ball(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh = SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 5
	mesh.radius = 0.5
	mesh.height = 1.0
	var node = shape(parent, mesh, pos, color)
	node.scale = size
	return node

func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, sides: int = 12, top: float = -1) -> MeshInstance3D:
	var mesh = CylinderMesh.new()
	mesh.top_radius = radius if top < 0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return shape(parent, mesh, pos, color)

func model(name_: String, parent: Node3D, pos: Vector3, scale_: float = 1.0, rotation_: float = 0.0) -> Node3D:
	var sprites = {"tree_oak":0,"tree_oak_dark":1,"tree_pineRoundA":2,"grass":4,"flower_yellowA":7,"flower_redA":7,"plant_bush":11,"plant_bushSmall":11}
	if sprites.has(name_):
		var holder = Node3D.new()
		parent.add_child(holder)
		holder.position = pos
		var width: float = scale_ * (1.65 if name_.begins_with("tree") else 0.65)
		pixel_sprite(holder,sprites[name_],Vector3.ZERO,width)
		return holder
	var path: String = "res://assets/models/" + name_ + ".glb"
	if not scene_cache.has(name_):
		scene_cache[name_] = load(path)
	var packed = scene_cache[name_]
	if not packed is PackedScene:
		return Node3D.new()
	var node: Node3D = packed.instantiate()
	prepare_materials(node, name_)
	parent.add_child(node)
	node.position = pos
	node.scale = Vector3.ONE * scale_
	node.rotation.y = rotation_
	return node

func build() -> void:
	rng.seed = 8472
	lighting()
	landscape = Landscape.new()
	add_child(landscape)
	landscape.setup(self)
	paths()
	house(Vector3(-5.8, 0, -4.8), false)
	house(Vector3(7.6, 0, -4.6), true)
	make_wheel()
	landscape.decorate()
	for i in range(Layout.TOTAL_COUNT):
		make_plot(i)
	make_dog()
	baker = pixel_sprite(self,8,Vector3(-3.9,0.05,-2.9),1.35,true)
	pixel_sprite(self,14,Vector3(-7.1,0.06,3.9),1.5,true)
	make_space_canal()
	model("sign", self, Vector3(-3.0, 0.02, -2.7), 1.8, 0.6)
	for x in [-8.3, -4.9, 3.8, 7.0]:
		lamp(Vector3(x, 0, 6.2))

func pixel_sprite(parent: Node3D, index: int, pos: Vector3, width: float, character: bool = false) -> Sprite3D:
	var sprite = Art.sprite(parent,index,pos,width,character)
	sprite.modulate = Color("9badca") if night else Color.WHITE
	pixel_sprites.append(sprite)
	return sprite

func lighting() -> void:
	environment = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("87b1b5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c2d6e0")
	env.ambient_light_energy = 0.8
	env.ambient_light_sky_contribution = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.environment = env
	add_child(environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -28, 0)
	sun.light_color = Color("fff0d7")
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.65
	sun.directional_shadow_max_distance = 65
	sun.shadow_blur = 2.5
	add_child(sun)

func set_evening(enabled: bool) -> void:
	night = enabled
	for sprite in pixel_sprites:
		if is_instance_valid(sprite): sprite.modulate = Color("9badca") if night else Color.WHITE
	sun.light_color = Color("b2c7f0") if night else Color("ffe5b1")
	sun.light_energy = 0.38 if night else 0.85
	environment.environment.ambient_light_color = Color("809ec3") if night else Color("c2d6e0")
	environment.environment.ambient_light_energy = 0.50 if night else 0.65
	for light in warm_lights: light.visible = night
	for l in lanterns:
		l.material_override = material(Color("ffd785") if night else Color("f8cf75"))
		emissive(l)

func path_line(a: Vector3, b: Vector3, width: float) -> void:
	var len_: float = a.distance_to(b)
	var piece = box(self, (a+b)/2 + Vector3(0,0.015,0), Vector3(width,0.025,len_), Color("d1c4a0"))
	piece.rotation.y = atan2(b.x-a.x,b.z-a.z)
	cylinder(self,a+Vector3(0,0.022,0),width*0.5,0.03,Color("d1c4a0"))
	cylinder(self,b+Vector3(0,0.022,0),width*0.5,0.03,Color("d1c4a0"))

func paths() -> void:
	path_line(Vector3(-7,0,6),Vector3(7.0,0,6),1.0)
	path_line(Vector3(-7.65,0,6),Vector3(-7.65,0,-3.2),0.95)
	path_line(Vector3(-7,0,-2.2),Vector3(7.8,0,-2.2),0.85)
	path_line(Vector3(6.8,0,6),Vector3(6.8,0,-4.6),0.85)
	for i in range(13):
		model("stone_smallA", self, Vector3(-6.95+rng.randf_range(-0.3,0.3),0.03,-2+i*0.62),0.45,rng.randf()*TAU)

func roof(parent: Node3D, width: float, depth: float, y: float, color: Color) -> void:
	Architecture.roof(self,parent,width,depth,y,color)

func house(pos: Vector3, mill: bool) -> void:
	var h = Node3D.new()
	add_child(h)
	h.position = pos
	h.rotation.y = -0.12 if not mill else 0.0
	box(h, Vector3(0,0.16,0),Vector3(3.5,0.32,3.2),Color("887d66"))
	box(h,Vector3(0,1.3,0),Vector3(3.05,2.35,2.7),Color("edddaf") if not mill else Color("d2c0a0"))
	roof(h,3.65,3.3,2.4,Color("ac5b43") if not mill else Color("647b77"))
	for x in [-1.48,1.48]:
		box(h,Vector3(x,1.4,1.37),Vector3(0.16,2.2,0.12),Color("715239"))
	box(h,Vector3(0,2.1,1.37),Vector3(3.05,0.16,0.15),Color("715239"))
	box(h,Vector3(-0.5,0.9,1.39),Vector3(0.78,1.65,0.12),Color("775641"))
	ball(h,Vector3(-0.26,0.9,1.48),Vector3(0.08,0.08,0.08),Color("e8bd67"))
	box(h,Vector3(0.82,1.28,1.39),Vector3(0.91,0.94,0.12),Color("6c503d"))
	var window = box(h,Vector3(0.82,1.28,1.47),Vector3(0.70,0.72,0.08),Color("f7cb79"))
	emissive(window)
	warm_light(h,Vector3(0.82,1.5,2.0),4.5)
	box(h,Vector3(0.82,1.28,1.53),Vector3(0.08,0.75,0.06),Color("826644"))
	box(h,Vector3(0.82,1.28,1.53),Vector3(0.7,0.08,0.06),Color("826644"))
	box(h,Vector3(0.82,0.75,1.65),Vector3(1.12,0.25,0.44),Color("8b6845"))
	for i in range(4):
		model("flower_redA",h,Vector3(0.48+i*0.2,0.88,1.63),0.45)
	box(h,Vector3(-0.8,3.0,-0.3),Vector3(0.48,2.0,0.55),Color("9a826e"))
	box(h,Vector3(-0.8,4.0,-0.3),Vector3(0.65,0.15,0.7),Color("796957"))
	if not mill:
		Architecture.awning(self,h)
		for i in range(3):
			box(h,Vector3(-0.5,0.07+i*0.055,1.6+i*0.26),Vector3(1.3,0.14,0.7),Color("b7a07a"))
		model("log",h,Vector3(-2,0,0),1.1)

	Architecture.house(self,h,mill)

func make_wheel() -> void:
	wheel = Node3D.new()
	add_child(wheel)
	wheel.position = Vector3(9.2,1.08,-4.5)
	for x in [-0.37,0.37]:
		for radius in [1.16,0.37]:
			var torus = TorusMesh.new()
			torus.inner_radius = radius-0.055
			torus.outer_radius = radius+0.055
			torus.rings = 32
			torus.ring_segments = 6
			var rim = shape(wheel,torus,Vector3(x,0,0),Color("76583c"))
			rim.rotation.z = PI/2
		for i in range(8):
			var angle: float = i*TAU/8
			Architecture.beam(self,wheel,Vector3(x,0,0),Vector3(x,sin(angle)*1.14,cos(angle)*1.14),0.10,Color("8e6b44"))
			var bolt = cylinder(wheel,Vector3(x+signf(x)*0.045,sin(angle)*1.04,cos(angle)*1.04),0.045,0.04,Color("4b5045"),8)
			bolt.rotation.z = PI/2
	for i in range(16):
		var angle: float = i*TAU/16
		var paddle = box(wheel,Vector3(0,sin(angle)*1.16,cos(angle)*1.16),Vector3(0.89,0.085,0.30),Color("aa8051") if i%2 == 0 else Color("957147"))
		paddle.rotation.x = -angle
	var axle = cylinder(wheel,Vector3.ZERO,0.17,1.68,Color("4f544b"),16)
	axle.rotation.z = PI/2
	for x in [9.73]:
		box(self,Vector3(x,0.49,-4.5),Vector3(0.20,0.98,0.25),Color("67523c"))
		Architecture.beam(self,self,Vector3(x,0.1,-5.1),Vector3(x,0.94,-4.5),0.13,Color("67523c"))
		Architecture.beam(self,self,Vector3(x,0.1,-3.9),Vector3(x,0.94,-4.5),0.13,Color("67523c"))
		box(self,Vector3(x,0.09,-4.5),Vector3(0.6,0.18,1.5),Color("9c947b"))
	for i in range(10):
		var drop = ball(self,Vector3(9.2,0.2,-4.0),Vector3(0.035,0.10,0.035),Color("a8c9ba"))
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mill_drops.append(drop)
	mill_water = Node3D.new()
	add_child(mill_water)
	for i in range(8):
		box(mill_water,Vector3(6.2,0.13,-1.6+i*0.83),Vector3(0.20,0.12,0.7),Color("76988a"))
	mill_water.visible = false

func lamp(pos: Vector3) -> void:
	cylinder(self,pos+Vector3(0,0.95,0),0.055,1.9,Color("73614c"),6)
	var lit = box(self,pos+Vector3(0,1.87,0),Vector3(0.3,0.38,0.3),Color("f8cf75"))
	lanterns.append(lit)
	emissive(lit)
	warm_light(self,pos+Vector3(0,1.7,0),3.8)
	cylinder(self,pos+Vector3(0,2.14,0),0.25,0.2,Color("5d6455"),4,0.0)

func warm_light(parent: Node3D, pos: Vector3, radius: float) -> void:
	var light = OmniLight3D.new()
	light.position = pos
	light.light_color = Color("ffd190")
	light.light_energy = 1.25
	light.omni_range = radius
	light.omni_attenuation = 1.5
	light.visible = night
	parent.add_child(light)
	warm_lights.append(light)

func emissive(mesh: MeshInstance3D) -> void:
	var m: StandardMaterial3D = mesh.material_override.duplicate()
	m.emission_enabled = true
	m.emission = Color("e9a751").srgb_to_linear()
	m.emission_energy_multiplier = 0.8
	mesh.material_override = m

func plot_position(i: int) -> Vector3:
	return Layout.position(i)

func make_plot(i: int) -> void:
	var p = Node3D.new()
	add_child(p)
	p.position = plot_position(i)
	plot_nodes.append(p)
	soils.append(box(p,Vector3(0,0.015,0),Vector3(Layout.KEY_SIZE,0.10,Layout.KEY_SIZE),Color("80583d")))
	for row in range(4):
		var furrow = box(p,Vector3(-0.4+row*0.27,0.095,0),Vector3(0.05,0.02,0.96),Color("966b47"))
		furrow.rotation.z = 0.1
	var area = StaticBody3D.new()
	area.set_meta("plot",i)
	var shape_ = CollisionShape3D.new()
	var bounds = BoxShape3D.new()
	bounds.size = Vector3(1.20,0.30,1.20)
	shape_.shape = bounds
	shape_.position.y = 0.1
	area.add_child(shape_)
	p.add_child(area)
	var crops = Node3D.new()
	p.add_child(crops)
	crop_nodes.append(crops)
	crop_stages.append(-10)
	var outline = Node3D.new()
	p.add_child(outline)
	for a in [-1,1]:
		box(outline,Vector3(a*0.58,0.10,0),Vector3(0.045,0.035,1.20),Color("ffe3a0"))
		box(outline,Vector3(0,0.10,a*0.58),Vector3(1.20,0.035,0.045),Color("ffe3a0"))
	outline.visible = false
	rims.append(outline)
	var flower_outline: Node3D = outline.duplicate()
	p.add_child(flower_outline)
	for edge in flower_outline.get_children(): edge.material_override = material(Color("a7d9a0"))
	flower_rims.append(flower_outline)
	var mark = Label3D.new()
	mark.text = "✦"
	mark.font_size = 28
	mark.pixel_size = 0.009
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.modulate = Color("ffe6a0")
	mark.position = Vector3(0.38,0.8,0.1)
	mark.visible = false
	p.add_child(mark)
	quality_marks.append(mark)

func refresh_plot(i: int, data: Dictionary, locked: bool) -> void:
	var stage: int = -2 if locked else (-1 if data.crop < 0 else int(data.crop)*10 + mini(3,int(data.growth*4)))
	if crop_stages[i] == stage:
		return
	crop_stages[i] = stage
	for child in crop_nodes[i].get_children():
		child.queue_free()
	soils[i].material_override = material(Color("65744c") if locked else Color("80583d"))
	if locked:
		model("plant_bushSmall",crop_nodes[i],Vector3(0,0.11,0),1.5)
		model("stone_smallA",crop_nodes[i],Vector3(0.45,0.10,0.3),0.6)
		return
	if data.crop < 0:
		return
	if int(data.crop) == 3:
		pixel_sprite(crop_nodes[i],7,Vector3(0,0.15,0),1.06)
		return
	var growth_stage: int = mini(2,int(data.growth*3))
	var crop: int = int(data.crop)
	pixel_sprite(crop_nodes[i],4+crop*4+growth_stage,Vector3(0,0.15,0),1.08)

func make_space_canal() -> void:
	var base = Vector3(-0.8,0.08,4.25)
	box(self,base,Vector3(6.4,0.18,0.85),Color("887d66"))
	space_water = box(self,base+Vector3(0,0.11,0),Vector3(6.05,0.025,0.56),Color("73b6ba"))
	space_water.material_override = water_material
	for x in [-3.95,2.35]:
		box(self,Vector3(x,0.23,4.25),Vector3(0.12,0.15,0.85),Color("715239"))

func make_dog() -> void:
	dog = Node3D.new()
	add_child(dog)
	dog.position = Vector3(-4,0.05,5.8)
	dog_sprite = pixel_sprite(dog,0,Vector3.ZERO,1.0,true)
	var collider = StaticBody3D.new()
	collider.set_meta("dog",true)
	var cs = CollisionShape3D.new()
	var shape_ = BoxShape3D.new()
	shape_.size = Vector3(0.9,1.2,1.6)
	cs.shape = shape_
	cs.position.y = 0.6
	collider.add_child(cs)
	dog.add_child(collider)

func animate(delta: float, state: ValleyState, hovered: int) -> void:
	time += delta
	landscape.animate(time,state)
	if pixel_sprites.size() > 160:
		pixel_sprites = pixel_sprites.filter(func(sprite): return is_instance_valid(sprite))
	wheel_speed = move_toward(wheel_speed, (0.9 if state.mill_batch > 0 else 0.15) if state.watermill else 0.0,delta*0.45)
	wheel.rotation.x -= delta*wheel_speed
	for i in range(mill_drops.size()):
		var t: float = fmod(time*1.15+i*0.1,1.0)
		mill_drops[i].visible = wheel_speed > 0.1
		mill_drops[i].position = Vector3(8.9+(i%4)*0.18,0.72-t*t*0.65,-3.62+t*0.16)
		mill_drops[i].scale.y = 0.6+t
	mill_water.visible = state.watermill
	var preview: Array[int] = []
	if hovered >= 0 and hovered < state.plot_count() and (state.plots[hovered].crop == 3 or (state.selected == 3 and not state.care_mode and state.plots[hovered].crop < 0)):
		preview = state.flower_neighbors(hovered)
	for i in range(Layout.TOTAL_COUNT):
		flower_rims[i].visible = i in preview
		quality_marks[i].visible = float(state.plots[i].get("flower_care",0)) >= 0.49999 and state.plots[i].crop < 3
		refresh_plot(i,state.plots[i],i>=state.plot_count())
		var ripe: bool = state.plots[i].crop >= 0 and state.plots[i].crop < 3 and state.plots[i].growth >= 1.0
		var pressed: bool = i == state.last_key_index and state.elapsed-state.last_key_at < 0.24
		rims[i].visible = hovered == i or pressed
		# A harvest glint marks ripe crops without outlining the whole keyboard.
		if ripe and int(time*1.4+i)%11 == 0: rims[i].visible = true
		plot_nodes[i].position.y = Layout.position(i).y - (0.035 if pressed else 0.0)
		crop_nodes[i].rotation.z = sin(time*1.8+i)*0.025
	var direction = dog_target-dog.position
	direction.y = 0
	var moving: bool = direction.length()>0.15
	if moving:
		var step: float = minf(delta*1.5,direction.length())
		dog.position += direction.normalized()*step
		dog_stride += step*6

		dog.position.y = 0.04+absf(sin(time*9))*0.04
	else:
		dog.position.y = 0.04
	if moving:
		dog_facing = 6 if direction.x > 0 else 4
		if absf(direction.z) > absf(direction.x)*1.4: dog_facing = 0 if direction.z > 0 else 2
	dog_sprite.region_rect = Art.region(dog_facing+(int(dog_stride)%2 if moving else 0),true)
	baker.region_rect = Art.region(8+int(time*.8)%2,true)
	if state.space_pulse > 0:
		space_water.position.y = 0.2 + sin(time*25)*0.035
	else:
		space_water.position.y = 0.19
	if not moving and int(time*10)%40 == 0:
		dog_target = Vector3(rng.randf_range(-6.0,5.5),0.04,5.9+rng.randf_range(-0.4,0.5))

func burst(pos: Vector3, color: Color, amount: int = 8) -> void:
	for i in range(amount):
		var particle = ball(self,pos,Vector3.ONE*rng.randf_range(0.06,0.13),color)
		var endpoint = pos+Vector3(rng.randf_range(-0.85,0.85),rng.randf_range(0.5,1.5),rng.randf_range(-0.6,0.6))
		var tween = create_tween().set_parallel(true)
		tween.tween_property(particle,"position",endpoint,0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(particle,"scale",Vector3.ZERO,0.65).set_delay(0.2)
		tween.chain().tween_callback(particle.queue_free)

func floating_text(pos: Vector3, text_: String, color: Color = Color("ffe6a7")) -> void:
	var label = Label3D.new()
	label.text = text_
	label.font_size = 64
	label.pixel_size = 0.008
	# Keep reward text readable when inspecting characters at close camera zoom.
	var camera: Camera3D = get_viewport().get_camera_3d()
	var feedback_scale: float = clampf(camera.size/14.2,.25,1.0) if camera else 1.0
	label.pixel_size *= feedback_scale
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 9
	label.outline_modulate = Color("544d37")
	label.modulate = color
	label.position = pos+Vector3(0,1.2,0)
	add_child(label)
	var tween = create_tween().set_parallel(true)
	tween.tween_property(label,"position:y",label.position.y+1.3*feedback_scale,1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label,"modulate:a",0.0,0.5).set_delay(0.8)
	tween.chain().tween_callback(label.queue_free)

func prepare_materials(node: Node, asset: String) -> void:
	# The 2020 nature kit marks organic surfaces metallic=1. Treat them as matte
	# wood/leaves and apply one shared palette so crops remain legible in shade.
	if node is MeshInstance3D:
		for surface in range(node.mesh.get_surface_count()):
			var source = node.get_active_material(surface)
			if not source is StandardMaterial3D: continue
			var key: String = asset + str(source.get_instance_id())
			if not asset_materials.has(key):
				var m: StandardMaterial3D = source.duplicate()
				m.metallic = 0.0
				m.roughness = 0.88
				var palette = {"grass":"80a96a", "leafsGreen":"638e6c", "leafsFall":"eaa04e", "woodBark":"9a7654", "woodInner":"c6a77c", "wood":"af8a5d", "woodDark":"71563e", "woodBarkDark":"785b46", "woodBirch":"d3c5a4", "leafsDark":"537d67", "stone":"969487", "_defaultMat":"c1b397", "colorYellow":"e8be65", "colorRed":"cf7660"}
				if palette.has(source.resource_name):
					m.albedo_color = Color(palette[source.resource_name]).srgb_to_linear()
				if asset == "crops_wheatStageB":
					m.albedo_color = Color("e8c66d" if source.resource_name == "woodInner" else "c4a258").srgb_to_linear()
				asset_materials[key] = m
			node.set_surface_override_material(surface, asset_materials[key])
	for child in node.get_children():
		prepare_materials(child,asset)
