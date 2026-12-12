class_name FishingState
extends RefCounted
## Free catch-and-collect fishing with twelve species and per-species length records.
const FISH = ["溪鳉","银鲫","金色鲤鱼","月光鳟","锦鲤","蓝鳃太阳鱼","虹鳟","大口鲈","鲶鱼","泥鳅","绿斑河豚","星河神仙鱼"]
const SPOTS = ["芦苇浅滩","桥下深潭","水车湾"]
const SPECIES = [
	{"rarity":0,"spots":[0],"night":false,"size":Vector2(4,12),"hint":"喜欢白天的芦苇浅滩","color":"d5ae65"},
	{"rarity":0,"spots":[0,1],"night":false,"size":Vector2(12,30),"hint":"浅滩和深潭都有它的身影","color":"bfcfc6"},
	{"rarity":2,"spots":[2],"night":false,"size":Vector2(25,60),"hint":"白天去水车湾找找金色的波纹","color":"ecbb52"},
	{"rarity":3,"spots":[2],"night":true,"size":Vector2(20,45),"hint":"只在夜晚的水车湾出现","color":"9ecddd"},
	{"rarity":1,"spots":[0,2],"night":false,"size":Vector2(18,55),"hint":"喜欢浅滩与水车湾的日光","color":"e57b65"},
	{"rarity":0,"spots":[0],"night":false,"size":Vector2(8,22),"hint":"浅滩里的彩色小邻居","color":"7caeb0"},
	{"rarity":1,"spots":[2],"night":false,"size":Vector2(20,50),"hint":"常在水车湾逆流而上","color":"cd9bad"},
	{"rarity":1,"spots":[1],"night":false,"size":Vector2(20,55),"hint":"白天藏在桥下深潭","color":"8ea86b"},
	{"rarity":1,"spots":[1],"night":true,"size":Vector2(25,75),"hint":"夜晚的桥下深潭里最活跃","color":"82939a"},
	{"rarity":0,"spots":[0,1],"night":true,"size":Vector2(6,18),"hint":"夜里喜欢浅滩与深潭","color":"b29b70"},
	{"rarity":2,"spots":[1],"night":false,"size":Vector2(8,20),"hint":"桥下深潭有时会冒出圆圆的气泡","color":"a6bd78"},
	{"rarity":3,"spots":[2],"night":true,"size":Vector2(12,28),"hint":"夜晚水车湾传说中的星光","color":"c3a5d8"}
]
const RARITIES = ["常见","少见","稀有","珍稀"]
var collection: Array = []
var records: Array = []
var best: float = 0.0
var spot: int = 0
var night: bool = false
var phase: String = "idle"
var time_left: float = 0.0
var clock: float = 0.0
var progress: float = 0.0
var tension: float = 0.25
var holding: bool = false
var aim = Vector2(0.62,0.54)
var hooked: int = -1
var last_catch: Dictionary = {}
var result: String = "点击水面抛竿"
var rng = RandomNumberGenerator.new()

func _init() -> void:
	collection.resize(FISH.size())
	collection.fill(0)
	records.resize(FISH.size())
	records.fill(0.0)

func select_spot(index: int) -> bool:
	if index < 0 or index >= SPOTS.size() or busy(): return false
	spot = index
	clear_result()
	return true

func clear_result() -> void:
	if phase == "result":
		phase = "idle"
		last_catch.clear()
		result = "点击水面抛竿"

func candidates() -> Array[int]:
	var result_: Array[int] = []
	for i in range(FISH.size()):
		if spot not in SPECIES[i].spots: continue
		if i in [3,11] and not night: continue
		result_.append(i)
	return result_

func busy() -> bool:
	return phase in ["waiting","bite","reeling"]

func school() -> Vector2:
	# 金色鱼群的位置随昼夜和钓点变化。空格与抛竿按钮也能瞄准它。
	return ([Vector2(.66,.60), Vector2(.56,.64), Vector2(.72,.57)][spot]
		+ (Vector2(-.07,.05) if night else Vector2.ZERO))

func at_school() -> bool:
	return ((aim - school()) * Vector2(1440,900) / Vector2(93,55)).length() <= 1.0

func cast() -> bool:
	if busy(): return false
	var pool = candidates()
	var weights: Array[float] = []
	var total: float = 0
	for fish in pool:
		var weight: float = [12.0,7.0,3.0,1.8][SPECIES[fish].rarity]
		weight *= 1.6 if SPECIES[fish].night == night else 0.55
		# 鱼群只提高未收录鱼种的相对权重，稀有度和时段限制仍然有效。
		if collection[fish] == 0 and at_school(): weight *= 2.0
		weights.append(weight)
		total += weight
	var pick = rng.randf()*total
	hooked = pool.back()
	for i in range(pool.size()):
		pick -= weights[i]
		if pick <= 0:
			hooked = pool[i]
			break
	phase = "waiting"
	time_left = rng.randf_range(1.8,3.2)
	progress = 0.12
	tension = 0.25
	clock = 0
	holding = false
	last_catch.clear()
	result = "等候咬钩…"
	return true

func reel() -> Dictionary:
	# Hooking begins a tug-of-war; it never instantly awards a fish.
	if phase != "bite": return {"ok":false}
	phase = "reeling"
	time_left = 35.0
	holding = true
	result = "按住收线 · 松开缓压"
	return {"ok":true,"hooked":true}

func tick(delta: float, enabled: bool) -> void:
	if not enabled:
		holding = false
		return
	# Small steps keep tension/catch outcomes consistent at low background frame rates.
	var remaining: float = clampf(delta,0,5)
	while remaining > 0:
		var dt: float = minf(remaining,0.05)
		advance(dt)
		remaining -= dt

func advance(delta: float) -> void:
	clock += delta
	if phase == "waiting":
		time_left -= delta
		if time_left <= 0:
			phase = "bite"
			time_left = 4.0
			result = "咬钩了！按住空格或鼠标"
	elif phase == "bite":
		time_left -= delta
		if time_left <= 0: miss("鱼儿游走了，再抛一竿吧")
	elif phase == "reeling":
		time_left -= delta
		var pull: float = 0.28 + float(SPECIES[hooked].rarity)*0.025 + maxf(0,sin(clock*2.3))*0.10
		tension = clampf(tension+delta*(pull if holding else -0.46),0,1)
		progress = clampf(progress+delta*(0.19 if holding and tension < 0.90 else -0.025),0,1)
		if tension >= 0.999: miss("鱼线绷得太紧！下次松手缓一缓")
		elif progress >= 1: land()
		elif time_left <= 0: miss("鱼儿挣脱了，再试一次吧")

func miss(message: String) -> void:
	phase = "result"
	holding = false
	result = message

func land() -> void:
	if phase != "reeling" or hooked < 0: return
	var size_range: Vector2 = SPECIES[hooked].size
	var length_: float = snappedf(rng.randf_range(size_range.x,size_range.y),0.1)
	var new_species: bool = collection[hooked] == 0
	var new_record: bool = length_ > records[hooked]
	collection[hooked] += 1
	records[hooked] = maxf(records[hooked],length_)
	best = maxf(best,1.0-tension)
	last_catch = {"fish":hooked,"length":length_,"new":new_species,"record":new_record}
	phase = "result"
	holding = false
	result = "新发现！" if new_species else ("新纪录！" if new_record else "收获入册")

func to_dict() -> Dictionary:
	return {"collection":collection.duplicate(),"records":records.duplicate(),"best":best,"spot":spot}

static func valid_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

func restore(data: Variant) -> bool:
	if not data is Dictionary: return false
	var bag = data.get("collection")
	var record_ = data.get("best")
	var lengths = data.get("records")
	var location = data.get("spot")
	if not bag is Array or bag.size() != FISH.size(): return false
	for count in bag:
		if not valid_number(count) or count < 0 or count > 999999999 or float(count) != floorf(float(count)): return false
	if not valid_number(record_) or record_ < 0 or record_ > 1: return false
	if not valid_number(location) or float(location) != floorf(float(location)) or int(location) not in [0,1,2]: return false
	if not lengths is Array or lengths.size() != FISH.size(): return false
	for i in range(lengths.size()):
		if not valid_number(lengths[i]) or lengths[i] < 0 or lengths[i] > SPECIES[i].size.y: return false
		if lengths[i] > 0 and bag[i] == 0: return false
	collection.fill(0)
	records.fill(0.0)
	for i in range(bag.size()): collection[i] = int(bag[i])
	for i in range(lengths.size()): records[i] = float(lengths[i])
	best = float(record_)
	spot = int(location)
	phase = "idle"
	holding = false
	last_catch.clear()
	return true
