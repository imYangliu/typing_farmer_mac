class_name FarmerSprite
extends Node3D
const PLAYER = preload("res://assets/pixel/player-walk.png")
const WORKER = preload("res://assets/pixel/worker-walk.png")
const SHADER = preload("res://shaders/walker.gdshader")
# Measured PNG bounds; frame windows share a shoe baseline and preserve the source pixels.
const PLAYER_BOUNDS = [[60,56,179,329],[302,57,177,328],[548,58,179,330],[790,58,177,330],[66,443,164,322],[302,442,164,322],[548,444,165,319],[794,443,161,320],[47,814,183,309],[298,814,170,308],[537,814,181,308],[792,815,172,307],[51,1171,169,304],[297,1171,167,304],[544,1171,169,304],[792,1172,169,303]]
const WORKER_BOUNDS = [[69,63,173,315],[318,63,166,315],[556,63,173,315],[804,63,169,315],[42,438,168,305],[288,438,164,305],[532,438,167,305],[776,438,166,304],[57,798,163,293],[300,798,157,297],[545,798,155,294],[789,798,160,297],[61,1156,153,309],[298,1156,151,309],[549,1156,152,309],[795,1156,149,307]]
var appearance: MeshInstance3D
var paint: ShaderMaterial
var phase: float = 0
var facing: int = 0
var frame_index: int = 1
var worker: bool = false
var idle_time: float = 0
var harvest_pose: float = 0

func setup(is_worker: bool) -> void:
	worker = is_worker
	appearance = MeshInstance3D.new()
	var quad = QuadMesh.new(); quad.size = Vector2(.95,1.42)
	appearance.mesh = quad
	# Billboard origin stays at the feet, keeping shoes and ground shadow aligned.
	appearance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint = ShaderMaterial.new(); paint.shader = SHADER
	paint.set_shader_parameter("atlas",WORKER if worker else PLAYER)
	appearance.material_override = paint; add_child(appearance)
	var shadow = MeshInstance3D.new(); var disc = CylinderMesh.new()
	disc.top_radius = .22; disc.bottom_radius = .22; disc.height = .004; disc.radial_segments = 20
	shadow.mesh = disc; shadow.position.y = .005; shadow.scale.z = .6
	var mat = StandardMaterial3D.new(); mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color(.12,.16,.09,.25)
	shadow.material_override = mat; shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	step(0,Vector3.ZERO)

func step(delta: float, traveled: Vector3, work_progress: float = -1, work_direction: Vector3 = Vector3.ZERO) -> void:
	var flat = Vector3(traveled.x,0,traveled.z)
	var speed: float = flat.length()
	var direction: Vector3 = work_direction if work_progress >= 0 else flat
	var camera: Camera3D = get_viewport().get_camera_3d()
	var right: Vector3 = camera.global_basis.x if camera else Vector3.RIGHT
	right.y = 0; right = right.normalized()
	var down = Vector3(-right.z,0,right.x)
	var screen = Vector2(direction.dot(right),direction.dot(down))
	if screen.length() > .05:
		facing = (2 if screen.x < 0 else 3) if absf(screen.x) > absf(screen.y) else (1 if screen.y < 0 else 0)
	if speed > .05: phase = fmod(phase+speed*delta/1.05,1.)
	idle_time += delta
	frame_index = facing*4+(int(phase*4)%4 if speed > .05 else 1)
	var bound: Array = (WORKER_BOUNDS if worker else PLAYER_BOUNDS)[frame_index]
	var rect = Rect2(bound[0]+bound[2]*.5-110,bound[1]+bound[3]+5-350,220,350)
	paint.set_shader_parameter("frame",Vector4(rect.position.x/1024,rect.position.y/1536,rect.size.x/1024,rect.size.y/1536))
	paint.set_shader_parameter("aspect",220.0/350.0/(.95/1.42))
	var bend: float = sin(clampf(work_progress/.65,0,1)*PI) if work_progress >= 0 else 0.
	harvest_pose = move_toward(harvest_pose,bend,delta*7)
	paint.set_shader_parameter("lean",harvest_pose*(-.16 if facing == 2 else .16))
	paint.set_shader_parameter("height_scale",1.-harvest_pose*.15+sin(idle_time*2.5)*.005)

func set_night(night: bool) -> void:
	paint.set_shader_parameter("tint",Color("9badca") if night else Color.WHITE)
