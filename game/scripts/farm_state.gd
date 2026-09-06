class_name ValleyState
extends RefCounted
## Rules are separate from the scene: actions never depend on animation timing.

const CROPS = [
	{"id": "wheat", "name": "小麦", "cost": 0, "yield": 3, "price": 3, "time": 85.0, "color": Color("eabc55")},
	{"id": "carrot", "name": "胡萝卜", "cost": 2, "yield": 2, "price": 9, "time": 125.0, "color": Color("f2954d")},
	{"id": "pumpkin", "name": "南瓜", "cost": 5, "yield": 1, "price": 28, "time": 180.0, "color": Color("da784a")},
	{"id": "flowers", "name": "花圃", "cost": 12, "yield": 0, "price": 0, "time": 1.0, "color": Color("f1df9a")}
]
const Layout = preload("res://scripts/keyboard_farm.gd")
const KEYS = Layout.LABELS
const WORKERS = [{"name":"阿禾","cost":90},{"name":"小满","cost":150}]
var workers: Array = [{"hired":false,"active":true,"replant":false,"harvests":0},{"hired":false,"active":true,"replant":false,"harvests":0}]
var player_position: Array = [0.0,6.8]
const Statistics = preload("res://scripts/key_statistics.gd")
const Fishing = preload("res://scripts/fishing_state.gd")
var statistics = Statistics.new()
var fishing = Fishing.new()
const CARE_CAP = 5
const CARE_KEYS = 120
var neighbors: Array = []
var order_choice: int = -1
var bakery_stage: int = 0
var flowers_unlocked: bool = false
var quality: Array = [0,0,0] # Subset of inventory, not additional items.
var flour: int = 0
var mill_batch: int = 0
var mill_remaining: float = 0.0
var care_charges: int = 3
var care_keys: int = 0
var care_mode: bool = false
var coins: int = 30
var inventory: Array = [0, 0, 0]
var plots: Array = []
var selected: int = 0
var order_index: int = 0
var watermill: bool = false
var expanded: bool = false
var helper: bool = false
var sound: bool = true
var music_enabled: bool = false
var music_volume: float = 0.20
var show_keys: bool = true
var last_key_index: int = -1
var last_key_at: float = -100.0
var space_pulse: float = 0.0
var total_keys: int = 0
var total_harvests: int = 0
var lifetime_coins: int = 0
var combo: int = 0
var last_harvest: float = -100.0
var care_clock: float = 0.0
var elapsed: float = 0.0
var focus_remaining: float = 0.0
var focus_running: bool = false
var focus_sessions: int = 0
var help_seen: bool = false
var typing_charge: float = 0.0
var input_cursor: int = 0

func _init() -> void:
	for i in range(Layout.TOTAL_COUNT):
		var nearby: Array[int] = []
		for j in range(Layout.TOTAL_COUNT):
			if j != i and Layout.position(j).distance_to(Layout.position(i)) < 1.96: nearby.append(j)
		neighbors.append(nearby)
	for i in range(Layout.TOTAL_COUNT):
		plots.append({"crop": -1, "growth": 0.0, "watered_until": 0.0, "care_after": 0.0})
	# A first harvest teaches the loop immediately, without a wall of instructions.
	for i in range(6):
		plots[i].crop = 0
		plots[i].growth = 1.0 if i < 2 else 0.25 + i * 0.1

func unlocked_crops() -> int:
	return mini(3, order_index + 1)

func plot_count() -> int:
	return Layout.TOTAL_COUNT if expanded else Layout.BASE_COUNT

func order_offers() -> Array:
	var chapter: int = mini(2,order_index)
	var market = {"name": ["集市的新麦", "春日蔬菜篮", "丰收集市"][chapter], "from": "溪谷集市 · 赚取金币",
		"description": "直接出售当季收成，积攒金币，按自己的计划建设农场。", "need": [[6,0,0],[3,4,0],[6,4,3]][chapter],
		"reward": [65,100,180][chapter], "flour": 0, "quality": 0, "unlock": "更多金币，建设由你决定"}
	var stage: int = mini(2,bakery_stage)
	var community = {"name": ["把花种在麦田旁", "面包房的第一炉", "花田早餐会"][stage], "from": "诺拉 · 一起建设面包房",
		"description": ["送来新麦，我把花圃种苗送给你。花田照料的麦子，会成为这里的招牌。", "磨坊需要修复。把新麦磨成三袋面粉，我们就能开炉迎客。", "带来花圃陪伴长大的优质麦子和新鲜面粉，在店前摆一桌早餐吧。"][stage],
		"need": [[6,0,0],[0,0,0],[3,4,0]][stage], "reward": [35,75,120][stage], "flour": [0,3,2][stage], "quality": [0,0,2][stage],
		"unlock": ["解锁花圃 · 店前搭起备料台", "面包店开张 · 烤炉、面包货架与客人", "开放店前早餐桌与花园"][stage]}
	if bakery_stage >= 3: community.unlock = "早餐会持续营业 · 优质作物有了稳定去处"
	return [market,community]

func active_order() -> Dictionary:
	if order_choice < 0:
		return {"name":"选择一份委托", "from":"溪谷来信", "description":"金币或村庄建设，由你决定。", "need":[0,0,0], "reward":0, "flour":0, "quality":0, "unlock":""}
	return order_offers()[order_choice]

func choose_order(choice: int) -> Dictionary:
	if choice not in [0,1]: return {"ok":false}
	order_choice = choice
	return {"ok":true, "message":"接下了「%s」· 交付前可以改选" % active_order().name}

func order_ready() -> bool:
	if order_choice < 0: return false
	var order = active_order()
	for c in range(3):
		if inventory[c] < order.need[c]: return false
	return flour >= order.flour and quality[0] >= order.quality

func consume_crop(crop: int, amount: int, required_quality: int = 0) -> void:
	# Use ordinary goods first, preserving premium harvests unless explicitly requested.
	var normal: int = int(inventory[crop])-int(quality[crop])
	var used_quality: int = maxi(required_quality,amount-normal)
	inventory[crop] -= amount
	quality[crop] -= used_quality

func deliver() -> Dictionary:
	if not order_ready(): return {"ok":false,"message":"委托还没备齐，先看看缺少哪些收成。"}
	var order = active_order()
	for c in range(3): consume_crop(c,int(order.need[c]),int(order.quality) if c == 0 else 0)
	flour -= int(order.flour)
	coins += int(order.reward)
	lifetime_coins += int(order.reward)
	if order_choice == 1:
		bakery_stage = mini(3,bakery_stage+1)
		flowers_unlocked = true
	order_index += 1
	order_choice = -1
	return {"ok":true,"message":"+%d 金币 · %s" % [order.reward,order.unlock],"coins":order.reward}

func flower_neighbors(index: int) -> Array[int]:
	var result: Array[int] = []
	for i in neighbors[index]:
		if i < plot_count(): result.append(i)
	return result

func flower_supported(index: int) -> bool:
	for i in neighbors[index]:
		if i < plot_count() and plots[i].crop == 3: return true
	return false

func advance_plot(index: int, amount: float) -> void:
	var p: Dictionary = plots[index]
	if p.crop < 0 or p.crop == 3 or p.growth >= 1 or amount <= 0: return
	var gained: float = minf(amount,1.0-float(p.growth))
	# Quality is earned during growth, so moving a flower beside ripe crops cannot farm bonuses.
	if flower_supported(index): p.flower_care = float(p.get("flower_care",0.0))+gained
	p.growth = minf(1.0,float(p.growth)+gained)

func mill_available_wheat() -> int:
	return maxi(0,int(inventory[0])-int(active_order().need[0]))

func start_milling(amount: int) -> Dictionary:
	if not watermill: return {"ok":false,"message":"先在磨坊修复水车。"}
	if amount not in [1,3] or mill_batch > 0: return {"ok":false,"message":"等这一批磨好，再放入新麦。"}
	if mill_available_wheat() < amount*3: return {"ok":false,"message":"每袋面粉需要 3 份小麦；当前委托用麦会保留。"}
	consume_crop(0,amount*3)
	mill_batch = amount
	mill_remaining = amount*15.0
	return {"ok":true,"message":"磨坊开始工作 · %d 秒后得到 %d 袋面粉" % [amount*15,amount]}

func advance_mill(delta: float) -> void:
	if mill_batch <= 0: return
	mill_remaining = maxf(0.0,mill_remaining-delta)
	if mill_remaining <= 0:
		flour += mill_batch
		mill_batch = 0

func plant(index: int) -> Dictionary:
	if index < 0 or index >= plot_count() or plots[index].crop != -1:
		return {"ok": false}
	if selected < 0 or selected > 3 or (selected == 3 and not flowers_unlocked) or (selected < 3 and selected >= unlocked_crops()):
		return {"ok": false, "message": "完成订单，就能解锁这袋种子。"}
	var crop: Dictionary = CROPS[selected]
	if coins < crop.cost:
		return {"ok": false, "message": "金币不足。小麦种子一直免费。"}
	coins -= int(crop.cost)
	plots[index] = {"crop": selected, "growth": 1.0 if selected == 3 else 0.0, "flower_care":0.0, "watered_until": 0.0, "care_after": 0.0}
	return {"ok": true, "kind": "plant", "crop": selected, "message": "种下一小份期待"}

func water(index: int) -> Dictionary:
	if index < 0 or index >= plot_count() or plots[index].crop < 0 or plots[index].growth >= 1.0:
		return {"ok": false}
	var plot: Dictionary = plots[index]
	if elapsed < plot.care_after:
		return {"ok": false, "message": "让水慢慢渗进土里吧。"}
	if care_charges <= 0: return {"ok":false,"message":"照料用完了 · 每 120 次日常打字积攒 1 次，作物仍会自然生长"}
	care_charges -= 1
	advance_plot(index,0.18)
	plot.watered_until = elapsed + 24.0
	plot.care_after = elapsed + 24.0
	return {"ok": true, "kind": "water", "message": "照料 -1 · 生长 +18%，滋润 24 秒"}

func harvest(index: int, by_helper: bool = false) -> Dictionary:
	if index < 0 or index >= plot_count() or plots[index].crop < 0 or plots[index].crop == 3 or plots[index].growth < 1.0:
		return {"ok": false}
	var crop_id: int = int(plots[index].crop)
	var crop: Dictionary = CROPS[crop_id]
	var premium: int = 1 if float(plots[index].get("flower_care",0.0)) >= 0.49999 else 0
	inventory[crop_id] += int(crop.yield)
	quality[crop_id] += premium
	total_harvests += 1
	if not by_helper:
		combo = mini(8, combo + 1) if elapsed - last_harvest < 3.0 else 1
		last_harvest = elapsed
	var bonus: int = 0 # Bulk and individual harvests have the same economy; quality rewards planning.
	coins += bonus
	lifetime_coins += bonus
	plots[index] = {"crop": -1, "growth": 0.0, "watered_until": 0.0, "care_after": 0.0}
	return {"ok": true, "kind": "harvest", "crop": crop_id, "amount": crop.yield, "bonus": bonus,
		"quality":premium, "message": "%s +%d%s" % [crop.name, crop.yield," · 优质 1" if premium else ""]}

func act(index: int) -> Dictionary:
	if index < 0 or index >= plot_count():
		return {"ok": false, "message": "完成三份委托，就能在建设中扩建这片田。"}
	if care_mode: return water(index)
	if plots[index].crop == 3:
		plots[index] = {"crop":-1,"growth":0.0,"watered_until":0.0,"care_after":0.0}
		coins += 12
		return {"ok":true,"kind":"plant","message":"花圃已收起 · 退回 12 金币，可重新布置"}
	if plots[index].crop < 0:
		return plant(index)
	if plots[index].growth >= 1.0:
		return harvest(index)
	return water(index)

func tick(delta: float) -> void:
	# Growth uses elapsed seconds, not rendered frames; background throttling is safe.
	delta = clampf(delta, 0.0, 5.0)
	elapsed += delta
	space_pulse = maxf(0.0, space_pulse - delta)
	advance_mill(delta)
	for i in range(plot_count()):
		var p: Dictionary = plots[i]
		if p.crop < 0 or p.growth >= 1.0:
			continue
		var speed: float = 1.0 + (0.55 if p.watered_until > elapsed else 0.0) + (0.45 if watermill else 0.0)
		advance_plot(i,delta * speed / float(CROPS[p.crop].time))
	if focus_running:
		focus_remaining = maxf(0.0, focus_remaining - delta)
		if focus_remaining == 0.0:
			focus_running = false
			focus_sessions += 1
			coins += 25
			lifetime_coins += 25

func typing(count: int, mac_code: int = -1, record_stats: bool = true) -> int:
	if record_stats: statistics.record(mac_code,count)
	count = clampi(count, 0, 120)
	total_keys += count
	if care_charges < CARE_CAP:
		care_keys += count
		while care_keys >= CARE_KEYS and care_charges < CARE_CAP:
			care_keys -= CARE_KEYS
			care_charges += 1
		if care_charges == CARE_CAP: care_keys = 0
	typing_charge = float(care_keys)/CARE_KEYS
	var key_index: int = Layout.index_for_mac(mac_code)
	var target: int = -1
	if key_index >= 0:
		last_key_index = key_index
		last_key_at = elapsed
	if mac_code == Layout.SPACE_CODE:
		space_pulse = 0.7
	for k in range(count):
		if mac_code == Layout.SPACE_CODE:
			# Space irrigates the whole farm. Rare keys still grow naturally too.
			for i in range(plot_count()): advance_plot(i,0.002)
			continue
		if key_index >= 0 and key_index < plot_count() and plots[key_index].crop >= 0 and plots[key_index].growth < 1.0:
			advance_plot(key_index,0.022)
			target = key_index
			# A little shared growth makes uneven typing useful to the whole farm.
			for i in range(plot_count()): advance_plot(i,0.0002)
		else:
			for step in range(plot_count()):
				var i: int = (input_cursor + step) % plot_count()
				if plots[i].crop >= 0 and plots[i].growth < 1.0:
					advance_plot(i,0.012)
					input_cursor = (i + 1) % plot_count()
					target = i
					break
	return target

func sell_surplus() -> int:
	# Reserve the active order automatically so selling cannot erase its progress.
	var order = active_order()
	var need: Array = order.need.duplicate()
	# Reserve the wheat needed for outstanding flour too, avoiding accidental softlocks.
	need[0] += maxi(0,int(order.flour)-flour-mill_batch)*3
	var earned: int = 0
	for c in range(3):
		var spare: int = maxi(0, int(inventory[c]) - int(need[c]))
		var premium_spare: int = mini(spare,maxi(0,int(quality[c])-(int(order.quality) if c == 0 else 0)))
		earned += (spare+premium_spare) * int(CROPS[c].price)
		inventory[c] -= spare
		quality[c] -= premium_spare
	coins += earned
	lifetime_coins += earned
	return earned

func upgrade(kind: String) -> Dictionary:
	var price: int = {"watermill": 60, "expanded": 110, "helper": 95}.get(kind, 999999)
	var unlocked: bool = order_index >= (1 if kind == "watermill" else 3)
	if not kind in ["watermill", "expanded", "helper"] or not unlocked:
		return {"ok": false, "message": "继续完成溪谷订单，就能解锁。"}
	if get(kind):
		return {"ok": false, "message": "已经建好了。"}
	if coins < price:
		return {"ok": false, "message": "还需要 %d 金币。" % (price - coins)}
	coins -= price
	set(kind, true)
	return {"ok": true, "message": {"watermill": "水车修好了 · 可以磨面粉，田地生长加快 45%。", "expanded": "新田地开放！数字键区开放了 10 块新田地。", "helper": "阿麦成为农场帮手！每隔 16 秒替你收获并补种。"}[kind]}

func ripe(index: int) -> bool:
	return index >= 0 and index < plot_count() and plots[index].crop >= 0 and plots[index].crop < 3 and plots[index].growth >= 1.0

func hire_worker(index: int) -> Dictionary:
	if index < 0 or index >= WORKERS.size(): return {"ok":false,"message":"没有这位职工。"}
	if workers[index].hired: return {"ok":false,"message":"已经雇佣过了。"}
	if coins < WORKERS[index].cost: return {"ok":false,"message":"金币不足，可以先出售收成。"}
	coins -= int(WORKERS[index].cost)
	workers[index].hired = true
	workers[index].active = true
	return {"ok":true,"message":"%s 加入农场 · 会走到成熟田地收获" % WORKERS[index].name}

func toggle_worker(index: int, option: String) -> bool:
	if index < 0 or index >= workers.size() or not workers[index].hired or option not in ["active","replant"]: return false
	workers[index][option] = not workers[index][option]
	return true

func worker_harvest(worker: int, plot: int) -> Dictionary:
	if worker < 0 or worker >= workers.size() or not workers[worker].hired or not workers[worker].active or not ripe(plot): return {"ok":false}
	var crop: int = int(plots[plot].crop)
	var result = harvest(plot,true)
	if result.ok:
		workers[worker].harvests += 1
		# Harvest and replant are committed together before effects/save; the current seed selection is preserved.
		if workers[worker].replant:
			var previous: int = selected
			selected = crop
			result.replanted = plant(plot).ok
			selected = previous
	return result

func to_dict() -> Dictionary:
	return {"version": 6, "music_enabled":music_enabled,"music_volume":music_volume, "statistics":statistics.to_dict(),"fishing":fishing.to_dict(), "workers":workers.duplicate(true),"player_position":player_position.duplicate(), "order_choice":order_choice,"bakery_stage":bakery_stage,"flowers_unlocked":flowers_unlocked,
		"quality":quality.duplicate(),"flour":flour,"mill_batch":mill_batch,"mill_remaining":mill_remaining,"care_charges":care_charges,"care_keys":care_keys, "coins": coins, "inventory": inventory.duplicate(), "plots": plots.duplicate(true),
		"selected": selected, "order_index": order_index, "watermill": watermill, "expanded": expanded,
		"helper": helper, "sound": sound, "show_keys": show_keys, "total_keys": total_keys,
		"total_harvests": total_harvests, "lifetime_coins": lifetime_coins, "elapsed": elapsed,
		"focus_remaining": focus_remaining, "focus_sessions": focus_sessions, "help_seen": help_seen,
		"saved_at": Time.get_unix_time_from_system()}

func restore(data: Dictionary, offline: bool = true) -> bool:
	if not valid_number(data.get("version")) or not int(data.version) in [1,2,3,4,5,6] or not data.get("plots") is Array:
		return false
	if data.plots.size() != (18 if data.version == 1 else Layout.TOTAL_COUNT):
		return false
	var bags = data.get("inventory", [])
	if not bags is Array or bags.size() != 3:
		return false
	# Validate the complete payload before mutating a running farm.
	# Reject nonnumeric JSON fields before conversion; damaged saves must fall back cleanly.
	for key in ["coins", "order_index", "selected", "elapsed", "focus_remaining", "saved_at", "total_keys", "total_harvests", "lifetime_coins", "focus_sessions","order_choice","bakery_stage","flour","mill_batch","mill_remaining","care_charges","care_keys"]:
		if data.has(key) and not valid_number(data[key]):
			return false
	for count in bags:
		if not valid_number(count):
			return false
	for p in data.plots:
		if not p is Dictionary or not p.get("crop") is float and not p.get("crop") is int:
			return false
		for key in ["crop", "growth", "watered_until", "care_after","flower_care"]:
			if p.has(key) and not valid_number(p[key]):
				return false
		if int(p.crop) < -1 or int(p.crop) > (3 if int(data.version) >= 3 else 2):
			return false
	var premium = data.get("quality",[0,0,0])
	if not premium is Array or premium.size() != 3: return false
	for c in range(3):
		if not valid_number(premium[c]) or float(premium[c]) < 0 or float(premium[c]) > float(bags[c]): return false
	if int(data.get("order_choice",-1)) not in [-1,0,1]: return false
	if int(data.get("mill_batch",0)) not in [0,1,3]: return false
	if float(data.get("mill_remaining",0)) < 0 or float(data.get("mill_remaining",0)) > int(data.get("mill_batch",0))*15.0: return false
	var staff = data.get("workers",[{"hired":false,"active":true,"replant":false,"harvests":0},{"hired":false,"active":true,"replant":false,"harvests":0}])
	if not staff is Array or staff.size() != 2: return false
	for person in staff:
		if not person is Dictionary: return false
		for key in ["hired","active","replant"]:
			if not person.get(key) is bool: return false
		if not valid_number(person.get("harvests")) or person.harvests < 0: return false
	var location = data.get("player_position",[0.0,6.8])
	if not location is Array or location.size() != 2 or not valid_number(location[0]) or not valid_number(location[1]): return false
	if not data.get("music_enabled",false) is bool or not valid_number(data.get("music_volume",0.2)): return false
	if float(data.get("music_volume",0.2)) < 0 or float(data.get("music_volume",0.2)) > 1: return false
	var stats_candidate = Statistics.new()
	var fishing_candidate = Fishing.new()
	if not stats_candidate.restore(data.get("statistics",{})) or not fishing_candidate.restore(data.get("fishing",{})): return false
	music_enabled = bool(data.get("music_enabled",false))
	music_volume = float(data.get("music_volume",0.2))
	statistics = stats_candidate
	fishing = fishing_candidate
	workers = staff.duplicate(true)
	for person in workers: person.harvests = clampi(int(person.harvests),0,999999999)
	player_position = [clampf(float(location[0]),-13.5,17.5),clampf(float(location[1]),-10.5,12.5)]
	coins = clampi(int(data.get("coins", 30)), 0, 9999999)
	order_index = clampi(int(data.get("order_index", 0)), 0, 99999)
	bakery_stage = clampi(int(data.get("bakery_stage",1 if order_index > 0 else 0)),0,3)
	flowers_unlocked = bool(data.get("flowers_unlocked",bakery_stage > 0))
	order_choice = int(data.get("order_choice",-1))
	flour = clampi(int(data.get("flour",0)),0,999999)
	mill_batch = int(data.get("mill_batch",0))
	mill_remaining = float(data.get("mill_remaining",0))
	care_charges = clampi(int(data.get("care_charges",3)),0,CARE_CAP)
	care_keys = clampi(int(data.get("care_keys",0)),0,CARE_KEYS-1)
	typing_charge = float(care_keys)/CARE_KEYS
	selected = clampi(int(data.get("selected", 0)), 0, 3 if flowers_unlocked else unlocked_crops()-1)
	for c in range(3):
		inventory[c] = clampi(int(bags[c]), 0, 999999)
		quality[c] = clampi(int(premium[c]),0,inventory[c])
	for flag in ["watermill", "expanded", "helper", "sound", "show_keys", "help_seen"]:
		set(flag, bool(data.get(flag, flag == "sound")))
	if int(data.version) < 5: show_keys = true
	for stat in ["total_keys", "total_harvests", "lifetime_coins", "focus_sessions"]:
		set(stat, clampi(int(data.get(stat, 0)), 0, 999999999))
	elapsed = maxf(0.0, float(data.get("elapsed", 0.0)))
	focus_remaining = clampf(float(data.get("focus_remaining", 0)), 0, 1500)
	focus_running = false # Returning to the app never silently starts a focus timer.
	if data.version == 1:
		var migrated: Array = []
		for i in range(Layout.TOTAL_COUNT):
			migrated.append({"crop": -1,"growth":0.0,"watered_until":0.0,"care_after":0.0})
		for i in range(18):
			var index: int = Layout.LABELS.find(Layout.LEGACY_LABELS[i])
			migrated[index] = data.plots[i].duplicate()
		plots = migrated
		show_keys = true
	else:
		plots = data.plots.duplicate(true)
	for p in plots:
		p.crop = int(p.crop)
		p.growth = clampf(float(p.get("growth", 0)), 0, 1)
		p.watered_until = clampf(float(p.get("watered_until", 0)), 0, elapsed + 24)
		p.care_after = clampf(float(p.get("care_after",0)),0,elapsed+24)
		p.flower_care = clampf(float(p.get("flower_care",0)),0,1)
	if offline:
		var away: float = clampf(Time.get_unix_time_from_system() - float(data.get("saved_at", Time.get_unix_time_from_system())), 0, 3600)
		# Offline progress stops at ripe crops; it does not simulate endless income.
		for i in range(plot_count()):
			var p: Dictionary = plots[i]
			if p.crop >= 0: advance_plot(i,away*(1.45 if watermill else 1.0)/float(CROPS[p.crop].time))
		advance_mill(away)
	return true

static func valid_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))
