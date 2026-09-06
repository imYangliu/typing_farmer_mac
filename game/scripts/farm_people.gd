class_name FarmPeople
extends Node3D
signal harvested(index: int, result: Dictionary)
const Harvest = preload("res://scripts/harvest_timing.gd")
const Actor = preload("res://scripts/farm_actor.gd")
const Navigation = preload("res://scripts/farm_navigation.gd")
var world: ValleyWorld
var state: ValleyState
var navigation: FarmNavigation
var player: FarmActor
var workers: Array[FarmActor] = []
var jobs: Array = []
var nearby: Dictionary = {}

func setup(scene: ValleyWorld, model: ValleyState) -> void:
	world = scene
	state = model
	navigation = Navigation.new()
	add_child(navigation)
	navigation.setup(world)
	player = Actor.new()
	add_child(player)
	player.setup(false,"你")
	player.position = navigation.safe_spawn(Vector2(state.player_position[0],state.player_position[1]))
	for i in range(2):
		var person = Actor.new()
		add_child(person)
		person.setup(true,ValleyState.WORKERS[i].name)
		person.position = Vector3(-2.8+i*1.2,0.04,-3.5)
		workers.append(person)
		jobs.append({"target":-1,"path":PackedVector2Array(),"wait":0.0,"work":0.0,"collected":false,"status":"等待成熟作物"})

func step(delta: float, direction: Vector2, camera: Camera3D, blocked: bool) -> void:
	var right: Vector3 = camera.global_basis.x
	right.y = 0
	right = right.normalized()
	var down = Vector3(-right.z,0,right.x)
	var intent: Vector3 = right*direction.x+down*direction.y
	player.velocity = intent.normalized()*3.6 if not blocked and intent.length() > 0.01 else Vector3.ZERO
	var player_before: Vector3 = player.position
	player.move_and_slide()
	player.position.y = navigation.ground_height(player.position)
	var traveled: Vector3 = (player.position-player_before)/maxf(delta,0.0001)
	player.animate_sprite(delta,traveled)
	player.appearance.set_night(world.night)
	state.player_position = [player.position.x,player.position.z]
	for i in range(2): worker_step(i,delta)
	nearby = nearest_interaction() if not blocked else {}

func worker_step(i: int, delta: float) -> void:
	var worker: FarmActor = workers[i]
	var spec: Dictionary = state.workers[i]
	var job: Dictionary = jobs[i]
	var worker_before: Vector3 = worker.position
	worker.work_progress = -1.0
	worker.visible = spec.hired
	worker.appearance.set_night(world.night)
	worker.velocity = Vector3.ZERO
	if not spec.hired or not spec.active:
		job.target = -1
		job.path = PackedVector2Array()
		job.work = 0.0
		job.status = "休息中" if spec.hired else "等待雇佣"
		worker.animate_sprite(delta,Vector3.ZERO)
		return
	job.wait = maxf(0.0,job.wait-delta)
	# A picked plot may already be empty or reseeded; finish depositing without harvesting twice.
	if job.target >= 0 and not job.collected and not state.ripe(int(job.target)):
		job.target = -1
		job.work = 0.0
		job.path = PackedVector2Array()
	if job.target < 0 and job.wait <= 0:
		var best: int = -1
		var best_distance: float = INF
		for plot in range(state.plot_count()):
			if not state.ripe(plot) or jobs[1-i].target == plot: continue
			var d: float = worker.position.distance_squared_to(world.plot_position(plot))
			if d < best_distance:
				best_distance = d
				best = plot
		if best >= 0:
			job.target = best
			job.collected = false
			job.path = navigation.path(worker.position,world.plot_position(best)+Vector3(0,0,0.4))
			if job.path.is_empty(): job.target = -1
		job.wait = 1.0
	if job.target >= 0:
		var target: Vector3 = world.plot_position(int(job.target))
		if worker.position.distance_to(target) < 0.9:
			job.status = "收获 " + ValleyState.KEYS[int(job.target)]
			job.work += delta
			worker.work_progress = minf(job.work/Harvest.DURATION,1.0)
			worker.work_direction = target-worker.position
			if not job.collected and worker.work_progress >= Harvest.PICK:
				var index: int = int(job.target)
				var result = state.worker_harvest(i,index)
				if result.ok: harvested.emit(index,result)
				job.collected = true
			if job.work >= Harvest.DURATION:
				job.target = -1
				job.work = 0.0
				job.wait = 1.5
		else:
			job.status = "前往 " + ValleyState.KEYS[int(job.target)] + " 田"
			var route: PackedVector2Array = job.path
			while not route.is_empty() and Vector2(worker.position.x,worker.position.z).distance_to(route[0]) < 0.12: route.remove_at(0)
			job.path = route
			if not route.is_empty():
				var destination = Vector3(route[0].x,worker.position.y,route[0].y)
				worker.velocity = (destination-worker.position).normalized()*2.2
				worker.move_and_slide()
			else:
				job.target = -1
				job.work = 0.0
				job.wait = 1.0
	else: job.status = "等待成熟作物"
	worker.position.y = navigation.ground_height(worker.position)
	var traveled: Vector3 = (worker.position-worker_before)/maxf(delta,0.0001)
	worker.animate_sprite(delta,traveled)

func nearest_interaction() -> Dictionary:
	var result: Dictionary = {}
	var best: float = 1.65
	# Static props take precedence over a plot only when they are closer.
	for action in world.landscape.prop_targets:
		var pos: Vector3 = world.landscape.prop_targets[action]
		pos.y = player.position.y
		var distance_: float = player.position.distance_to(pos)
		if distance_ < best:
			best = distance_
			result = {"action":action,"label":{"orders":"面包房来信","mill":"加工面粉","inventory":"收成仓库","build":"建设工作台","water_all":"取水照料","staff":"雇佣与管理职工","pond":"溪边钓鱼"}.get(action,action)}
	var dog_pos: Vector3 = world.dog.position
	dog_pos.y = player.position.y
	if player.position.distance_to(dog_pos) < minf(best,1.25):
		best = player.position.distance_to(dog_pos)
		result = {"action":"pet","label":"摸摸阿麦"}
	for i in range(2):
		if state.workers[i].hired and player.position.distance_to(workers[i].position) < minf(best,1.2):
			best = player.position.distance_to(workers[i].position)
			result = {"action":"staff","label":"和%s安排工作" % ValleyState.WORKERS[i].name}
	for i in range(state.plot_count()):
		var pos: Vector3 = world.plot_position(i)
		pos.y = player.position.y
		var distance_: float = player.position.distance_to(pos)
		if distance_ < minf(best,1.0):
			best = distance_
			var crop: int = int(state.plots[i].crop)
			var label_: String = "播种" if crop < 0 else ("收起花圃" if crop == 3 else ("收获" if state.ripe(i) else "照料"))
			result = {"plot":i,"label":label_+" · "+ValleyState.KEYS[i]+" 田"}
	return result
