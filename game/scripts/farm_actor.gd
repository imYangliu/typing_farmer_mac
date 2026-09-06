class_name FarmActor
extends CharacterBody3D
const SHEET = preload("res://assets/pixel/walkers.png")
const SHADER = preload("res://shaders/walker.gdshader")
var appearance: MeshInstance3D
var paint: ShaderMaterial
var caption: Label3D
var facing: int = 0
var phase: float = 0.0
var worker: bool = false
var moved: bool = false

func setup(is_worker: bool, title: String) -> void:
	worker = is_worker
	collision_layer = 0
	collision_mask = 2
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var capsule = CollisionShape3D.new()
	var shape_ = CapsuleShape3D.new()
	shape_.radius = 0.22
	shape_.height = 0.7
	capsule.shape = shape_
	capsule.position.y = 0.38
	add_child(capsule)
	appearance = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = Vector2(0.95,1.42)
	appearance.mesh = quad
	appearance.position.y = 0.71
	appearance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("atlas",SHEET)
	appearance.material_override = paint
	add_child(appearance)
	caption = Label3D.new()
	caption.text = title
	caption.font_size = 24
	caption.pixel_size = 0.008
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caption.modulate = Color("f5e6b8") if not worker else Color("d4e4b4")
	caption.outline_size = 6
	caption.position.y = 1.48
	add_child(caption)
	animate_sprite(0,Vector2.ZERO,false)

func animate_sprite(delta: float, screen_direction: Vector2, night: bool) -> void:
	moved = velocity.length() > 0.05
	if screen_direction.length() > 0.05:
		if absf(screen_direction.x) > absf(screen_direction.y): facing = 2 if screen_direction.x < 0 else 3
		else: facing = 1 if screen_direction.y < 0 else 0
	if moved: phase += delta*7.5
	var index: int = (8 if worker else 0)+facing*2+(int(phase)%2 if moved else 0)
	# Unequal visual rows: keep hats and boots inside each atlas frame.
	var ys = [0,384,744,1134,1536]
	var row_: int = index/4
	paint.set_shader_parameter("frame",Vector4(float(index%4)/4.0,float(ys[row_])/1536.0,0.25,float(ys[row_+1]-ys[row_])/1536.0))
	paint.set_shader_parameter("tint",Color("9badca") if night else Color.WHITE)
