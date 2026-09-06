class_name FarmNavigation
extends Node3D
## Walking colliders use layer 2; existing click targets stay on layer 1.
## The path grid and the physical bodies share these footprints, so workers cannot path through walls.
const STEP = 0.4
var grid = AStarGrid2D.new()
var footprints: Array[Rect2] = []
var world: ValleyWorld
const BOUNDS = Rect2(-14,-11,32,24)

func setup(scene: ValleyWorld) -> void:
	world = scene
	for rect in [Rect2(-7.65,-6.45,3.7,3.0),Rect2(5.8,-6.2,3.6,2.95),Rect2(-1.05,-5.6,1.7,1.4),Rect2(-3.15,-6.15,1.7,0.9),Rect2(2.25,-6.75,1.9,1.65),Rect2(-9.15,1.1,1.9,1.0),Rect2(-4.05,3.85,3.5,0.8),Rect2(0.55,3.85,1.9,0.8),Rect2(-6.2,5.22,5.6,0.16),Rect2(1.0,5.22,5.85,0.16)]:
		obstacle(rect)
	# Solid map edges, with no invisible ocean fall-off.
	for rect in [Rect2(-14.5,-11.5,33,0.5),Rect2(-14.5,13,33,0.5),Rect2(-14.5,-11,0.5,24),Rect2(18,-11,0.5,24)]: obstacle(rect)
	# Water is impassable except the actual wooden bridge deck at z=3.6.
	for i in range(60):
		var z: float = -11.0+i*0.4
		if z > 2.65 and z < 4.4: continue
		var width_: float = world.landscape.creek_width(z)+0.12
		obstacle(Rect2(world.landscape.creek_center(z)-width_/2,z,width_,0.42))
	var center: float = world.landscape.creek_center(3.6)
	obstacle(Rect2(center-2.2,2.77,4.4,0.10))
	obstacle(Rect2(center-2.2,4.35,4.4,0.10))
	# Tree trunks block walking; the canopy does not form an invisible wall.
	for sprite in world.pixel_sprites:
		if sprite.texture == ValleyPixelArt.FLORA and sprite.region_rect.position.y == 0:
			var pos: Vector3 = sprite.global_position
			if BOUNDS.has_point(Vector2(pos.x,pos.z)): obstacle(Rect2(pos.x-0.25,pos.z-0.2,0.5,0.4))
	grid.region = Rect2i(-35,-27,80,60)
	grid.cell_size = Vector2.ONE*STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in range(-35,45):
		for z in range(-27,33): grid.set_point_solid(Vector2i(x,z),not walkable(Vector2(x,z)*STEP))

func obstacle(rect: Rect2) -> void:
	footprints.append(rect)
	var body = StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = Vector3(rect.get_center().x,0.7,rect.get_center().y)
	var collider = CollisionShape3D.new()
	var shape_ = BoxShape3D.new()
	shape_.size = Vector3(rect.size.x,1.5,rect.size.y)
	collider.shape = shape_
	body.add_child(collider)
	add_child(body)

func walkable(pos: Vector2) -> bool:
	if not BOUNDS.grow(-0.25).has_point(pos): return false
	for rect in footprints:
		if rect.grow(0.25).has_point(pos): return false
	return true

func nearest(pos: Vector2) -> Vector2i:
	var center = Vector2i((pos/STEP).round())
	var best: Vector2i = Vector2i(0,17)
	var distance_: float = INF
	for x in range(center.x-5,center.x+6):
		for z in range(center.y-5,center.y+6):
			var cell = Vector2i(x,z)
			if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):
				var d: float = (Vector2(cell)*STEP).distance_squared_to(pos)
				if d < distance_:
					distance_ = d
					best = cell
	return best

func path(from: Vector3, to: Vector3) -> PackedVector2Array:
	return grid.get_point_path(nearest(Vector2(from.x,from.z)),nearest(Vector2(to.x,to.z)))

func safe_spawn(pos: Vector2) -> Vector3:
	var safe: Vector2 = pos if walkable(pos) else Vector2(nearest(pos))*STEP
	return Vector3(safe.x,0.04,safe.y)

func ground_height(pos: Vector3) -> float:
	if absf(pos.z-3.6) < 0.65 and absf(pos.x-world.landscape.creek_center(3.6)) < 2.2: return 0.25
	if absf(pos.z-4.25) < 0.5 and absf(pos.x) < 0.55: return 0.25
	return 0.04
