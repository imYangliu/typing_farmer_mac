class_name ValleyArchitecture
extends RefCounted
## Structural detail stays in a few mesh surfaces; roof tiles share one vertex-colored material.

static func beam(world, parent: Node3D, a: Vector3, b: Vector3, width: float, color: Color) -> MeshInstance3D:
	var part = world.box(parent,(a+b)*0.5,Vector3(width,a.distance_to(b),width),color)
	part.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return part

static func quad(st: SurfaceTool, points: Array, color: Color) -> void:
	for i in [0,2,1,0,3,2]:
		st.set_color(color.srgb_to_linear())
		st.add_vertex(points[i])

static func roof(world, parent: Node3D, width: float, depth: float, y: float, color: Color) -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rise: float = width*0.34
	var half: float = width*0.5
	var rows: int = 6
	var columns: int = 10
	# A conditional array literal is untyped in GDScript; assign into the typed palette explicitly.
	var palette: Array = []
	palette.assign([Color("a96040"),Color("b9754c"),Color("c48555"),Color("a45b3d")] if color.r > color.g else [Color("596e66"),Color("657d70"),Color("718a79"),Color("52685f")])
	# Staggered individual tiles have raised lips, unlike the old projected repeating roof image.
	for side in [-1,1]:
		for row in range(rows):
			var u0: float = float(row)/rows
			var u1: float = float(row+1)/rows
			for col in range(columns+1):
				var z0: float = maxf(-depth/2, -depth/2+(col-0.5*(row%2))*depth/columns)
				var z1: float = minf(depth/2, z0+depth/columns-0.018)
				if z0 >= depth/2 or z1 <= z0: continue
				var shade: Color = palette[(col*3+row*7)%palette.size()]
				var a = Vector3(side*half*u0,y+rise*(1-u0)+0.025,z0)
				var b = Vector3(side*half*u1,y+rise*(1-u1)+0.05,z0)
				var c = Vector3(b.x,b.y,z1)
				var d = Vector3(a.x,a.y,z1)
				quad(st,[a,b,c,d],shade)
				quad(st,[b,b-Vector3(0,0.065,0),c-Vector3(0,0.065,0),c],shade.darkened(0.24))
	for side in [-1,1]:
		quad(st,[Vector3(0,y+rise-0.02,-depth/2),Vector3(side*half,y-0.02,-depth/2),Vector3(side*half,y-0.02,depth/2),Vector3(0,y+rise-0.02,depth/2)],palette[0].darkened(0.4))
	for z in [-depth*0.5,depth*0.5]:
		for p in [Vector3(-half,y,z),Vector3(half,y,z),Vector3(0,y+rise,z)]:
			st.set_color(Color("8b714f").srgb_to_linear()); st.add_vertex(p)
		beam(world,parent,Vector3(-half-0.02,y,z),Vector3(0,y+rise+0.05,z),0.12,Color("68503a"))
		beam(world,parent,Vector3(0,y+rise+0.05,z),Vector3(half+0.02,y,z),0.12,Color("68503a"))
		world.box(parent,Vector3(0,y+0.05,z),Vector3(width,0.13,0.13),Color("68503a"))
		beam(world,parent,Vector3(0,y,z),Vector3(0,y+rise,z),0.09,Color("68503a"))
	for x in [-half,half]: world.box(parent,Vector3(x,y-0.025,0),Vector3(0.14,0.18,depth+0.12),Color("604833"))
	for i in range(columns):
		var ridge = world.cylinder(parent,Vector3(0,y+rise+0.04,-depth/2+(i+0.5)*depth/columns),0.11,depth/columns-0.01,palette[1],8)
		ridge.rotation.x = PI/2
	st.generate_normals()
	var mesh = MeshInstance3D.new()
	mesh.name = "LayeredRoofTiles"
	mesh.mesh = st.commit()
	var paint = ShaderMaterial.new()
	paint.shader = preload("res://shaders/roof_detail.gdshader")
	mesh.material_override = paint
	parent.add_child(mesh)

static func window(world, parent: Node3D, pos: Vector3) -> void:
	var trim = Color("71553d")
	world.box(parent,pos+Vector3(0,-0.49,0.07),Vector3(1.18,0.12,0.28),trim)
	world.box(parent,pos+Vector3(0,0.49,0.03),Vector3(1.08,0.12,0.18),trim)
	for side in [-1,1]:
		var shutter = Node3D.new()
		parent.add_child(shutter)
		shutter.position = pos+Vector3(side*0.66,0,0.01)
		shutter.rotation.y = side*0.23
		world.box(shutter,Vector3.ZERO,Vector3(0.30,0.91,0.08),Color("52786a"))
		for i in range(6): world.box(shutter,Vector3(0,-0.35+i*0.14,0.055),Vector3(0.26,0.042,0.055),Color("6c927b"))
		for dy in [-0.29,0.29]: world.box(shutter,Vector3(side*0.12,dy,0.072),Vector3(0.09,0.04,0.035),Color("494a3d"))
	# Small cool reflections break up the otherwise flat yellow panes.
	for side in [-1,1]:
		var glint = world.box(parent,pos+Vector3(side*0.18,0.18,0.10),Vector3(0.045,0.23,0.016),Color("fff0b9"))
		glint.rotation.z = -0.3

static func house(world, parent: Node3D, mill: bool) -> void:
	parent.name = "MillHouse" if mill else "BakeryHouse"
	for side in [-1,1]:
		for row in range(3):
			world.box(parent,Vector3(side*1.51,0.40+row*0.28,1.39),Vector3(0.34 if row%2 == 0 else 0.22,0.21,0.20),Color("a4977b"))
		world.box(parent,Vector3(side*1.54,1.25,0),Vector3(0.10,0.12,2.72),Color("735940"))
		for z in [-1.28,0,1.28]: world.box(parent,Vector3(side*1.54,1.34,z),Vector3(0.12,2.15,0.13),Color("735940"))
	for x in [-0.93,-0.08]: world.box(parent,Vector3(x,1.0,1.49),Vector3(0.11,1.83,0.13),Color("624a36"))
	world.box(parent,Vector3(-0.50,1.93,1.49),Vector3(0.98,0.13,0.15),Color("624a36"))
	for i in range(4): world.box(parent,Vector3(-0.78+i*0.18,0.99,1.46),Vector3(0.025,1.53,0.032),Color("604a35"))
	for y in [0.38,1.45]:
		world.box(parent,Vector3(-0.53,y,1.49),Vector3(0.64,0.06,0.045),Color("494c43"))
		for x in [-0.79,-0.28]: world.ball(parent,Vector3(x,y,1.52),Vector3.ONE*0.045,Color("b7a077"))
	window(world,parent,Vector3(0.82,1.28,1.48))
	# Brick joints and a dark chimney opening make the silhouette read as built masonry.
	for i in range(6):
		world.box(parent,Vector3(-0.80,2.8+i*0.20,0),Vector3(0.50,0.028,0.025),Color("70634f"))
	world.box(parent,Vector3(-0.8,4.09,-0.3),Vector3(0.43,0.04,0.48),Color("393b30"))
	if mill:
		world.box(parent,Vector3(-0.5,0.15,1.72),Vector3(1.2,0.25,0.7),Color("a99a7a"))

static func awning(world, parent: Node3D) -> void:
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for stripe in range(10):
		var x0: float = -1.55+stripe*0.245
		var x1: float = x0+0.241
		var color = Color("779180") if stripe%2 == 0 else Color("e1d2a4")
		for segment in range(4):
			var z0: float = 1.43+segment*0.30
			var z1: float = z0+0.30
			var y0: float = 2.19-0.35*pow(float(segment)/4,1.5)
			var y1: float = 2.19-0.35*pow(float(segment+1)/4,1.5)
			quad(st,[Vector3(x0,y0,z0),Vector3(x0,y1,z1),Vector3(x1,y1,z1),Vector3(x1,y0,z0)],color)
		quad(st,[Vector3(x0,1.84,2.63),Vector3(x0,1.70,2.63),Vector3(x1,1.70,2.63),Vector3(x1,1.84,2.63)],color.darkened(0.12))
	st.generate_normals()
	var mesh = MeshInstance3D.new(); mesh.mesh = st.commit()
	var paint = StandardMaterial3D.new(); paint.vertex_color_use_as_albedo = true; paint.cull_mode = BaseMaterial3D.CULL_DISABLED; paint.roughness = 1
	mesh.material_override = paint; parent.add_child(mesh)
	for x in [-1.45,0.78]:
		world.cylinder(parent,Vector3(x,0.94,2.51),0.045,1.88,Color("735940"),8)
		beam(world,parent,Vector3(x,1.38,2.51),Vector3(x,1.92,2.12),0.06,Color("735940"))
