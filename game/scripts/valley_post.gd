class_name ValleyPost
extends RefCounted
## 每份活动给一片金叶。当天第一次达成时送一张卡，按参与天数续写故事。
signal delivered(first: bool)
const ROUTES := ["春樱坡", "夏灯湾", "枫糖镇", "雪松岭"]
const GIFTS := ["樱花信箱", "花铺小车", "樱树秋千", "晚归灯", "睡莲小舟", "流萤木桥",
	"苹果筐", "南瓜车", "枫糖派铺", "雪人朋友", "星星松树", "炉火小屋"]
const UNLOCK := [1, 3, 6]
const COST := [0, 2, 4]
const PRICE := [0, 60, 120]
const CARDS := 6
const NOTES := 12
const FRIENDS := ["小黄鸡", "小水獭", "红松鼠", "白兔"]
const FAVORITES := [0, 2, 2, 1]
const LEVELS := [3, 8, 15]
var bonds: Array[int] = [0,0,0,0]
var treated := -1
var day := ""
var route := 0
var tomorrow := 0
var visits: Array[int] = [0, 0, 0, 0]
var leaves := 0
var owned := 0
var placed := -1
var keys := 0
var harvests := 0
var catch_done := false
var best_ms := 0
var record_ms := 0
var unread := -1
var day_number := 0

func _init(date := "") -> void:
	advance_to(KeyStatistics.today() if date.is_empty() else date)

func advance_to(date: String) -> bool:
	# 使用本地日历日。跨越多日只换一次题，回拨时不重开已经领过的日期。
	if date <= day or not KeyStatistics.valid_date(date): return false
	day = date
	day_number = int(Time.get_unix_time_from_datetime_string(day + "T00:00:00") / 86400)
	route = tomorrow
	treated = -1
	keys = 0
	harvests = 0
	catch_done = false
	best_ms = 0
	return true

func harvest_target() -> int:
	return 3 + day_number % 4

func key_target() -> int:
	return 80 + (day_number % 5) * 20

func spot() -> int:
	return day_number % 3

func night() -> bool:
	return day_number % 2 == 1

func farm_done() -> bool:
	return harvests >= harvest_target() or keys >= key_target()

func done_count() -> int:
	return int(farm_done()) + int(catch_done) + int(best_ms > 0)

func delivered_today() -> bool:
	return done_count() > 0

func today_card() -> int:
	return route * CARDS + (visits[route] - int(delivered_today())) % CARDS

func next_card() -> int:
	return tomorrow * CARDS + visits[tomorrow] % CARDS

func copies(id: int) -> int:
	return (visits[id / CARDS] + CARDS - 1 - id % CARDS) / CARDS

func total() -> int:
	return visits[0] + visits[1] + visits[2] + visits[3]

func collected() -> int:
	var count := 0
	for n in visits: count += mini(n, CARDS)
	return count

func available(index: int) -> bool:
	# 集齐前先送新信，之后每次重游都能为对应卡增加一枚邮戳。
	return index >= 0 and index < 4 and (visits[index] < CARDS or collected() == 24)

func plan(index: int) -> bool:
	if not available(index): return false
	if not delivered_today(): route = index
	tomorrow = index
	return true

func _finish() -> void:
	leaves += 1
	var first := done_count() == 1
	if first:
		visits[route] += 1
		unread = today_card()
		if visits[route] == 1:
			owned |= 1 << (route * 3)
			if total() == 1: placed = route * 3
		if visits[route] % CARDS == 0:
			for offset in range(1, 5):
				if plan((route + offset) % 4): break
	delivered.emit(first)

func work(key_count: int, picked: int) -> void:
	if farm_done(): return
	keys += clampi(key_count, 0, key_target() - keys)
	harvests += clampi(picked, 0, harvest_target() - harvests)
	if farm_done(): _finish()

func fish_at(location: int, after_dark: bool) -> bool:
	if catch_done or location != spot() or after_dark != night(): return false
	catch_done = true
	_finish()
	return true

func finish_tune(ms: int) -> void:
	var first := best_ms == 0
	ms = clampi(ms, 1, 86400000)
	if first or ms < best_ms: best_ms = ms
	if record_ms == 0 or ms < record_ms: record_ms = ms
	if first: _finish()

func melody() -> Array[int]:
	# 固定同一天的键序。相邻音符跨键跳动，连续四音不重复。
	var rng := RandomNumberGenerator.new()
	rng.seed = day_number * 13007 + 17
	var notes: Array[int] = []
	while notes.size() < NOTES:
		var key := rng.randi_range(0, 25)
		if key in notes.slice(maxi(0, notes.size()-4)): continue
		notes.append(key)
	return notes

func guest() -> int:
	# 新朋友会随第六封信一起到家。一天只开一次饭，吃过的客人留下作伴。
	if treated >= 0: return treated
	if delivered_today() and visits[route] == CARDS: return route
	var count := 0
	for n in visits:
		if n >= CARDS: count += 1
	if not count: return -1
	var turn := day_number % count
	for i in 4:
		if visits[i] < CARDS: continue
		if turn == 0: return i
		turn -= 1
	return -1

func friendship_bonus() -> int:
	var percent := 0
	for points in bonds:
		for step in LEVELS:
			if points >= step: percent += 1
	return percent

func has_gift(id: int) -> bool:
	return id >= 0 and id < 12 and (owned & (1 << id)) != 0

func unlocked(id: int) -> bool:
	return id >= 0 and id < 12 and visits[id/3] >= UNLOCK[id%3]

func can_place(id: int, balance: int) -> bool:
	return unlocked(id) and (has_gift(id) or (leaves >= COST[id%3] and balance >= PRICE[id%3]))

func to_dict() -> Dictionary:
	return {"day":day, "bonds":bonds.duplicate(), "treated":treated, "route":route, "tomorrow":tomorrow, "visits":visits.duplicate(),
		"leaves":leaves, "owned":owned, "placed":placed, "keys":keys, "harvests":harvests,
		"fish":catch_done, "best_ms":best_ms, "record_ms":record_ms, "unread":unread}

static func integer(value: Variant, low: int, high: int) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and low <= value and value <= high and floorf(value) == value

static func from_dict(data: Variant) -> ValleyPost:
	# 先完整校验候选记录，损坏的邮局也会走原有 v6 备份恢复路径。
	if not data is Dictionary or not data.get("day") is String or not KeyStatistics.valid_date(data.day): return null
	if not data.get("fish") is bool or not data.get("visits") is Array or data.visits.size() != 4: return null
	if not data.get("bonds") is Array or data.bonds.size() != 4 or not integer(data.get("treated"),-1,3): return null
	var post := ValleyPost.new(data.day)
	for n in data.visits:
		if not integer(n, 0, 3000000): return null
	var limits := {"route":3, "tomorrow":3, "leaves":9000000, "owned":4095, "placed":11,
		"keys":post.key_target(), "harvests":post.harvest_target(), "best_ms":86400000,
		"record_ms":86400000, "unread":23}
	for field in limits:
		if not integer(data.get(field), -1 if field in ["placed","unread"] else 0, limits[field]): return null
		post.set(field, int(data[field]))
	for i in 4:
		post.visits[i] = int(data.visits[i])
		if not integer(data.bonds[i],0,LEVELS.back()): return null
		post.bonds[i] = int(data.bonds[i])
		if post.bonds[i] > 0 and post.visits[i] < CARDS: return null
	post.treated = int(data.treated)
	if post.treated >= 0 and post.bonds[post.treated] == 0: return null
	post.catch_done = data.fish
	if post.delivered_today():
		if post.visits[post.route] < 1: return null
	elif post.route != post.tomorrow: return null
	if not post.available(post.tomorrow): return null
	if post.best_ms > 0 and (post.record_ms == 0 or post.record_ms > post.best_ms): return null
	if post.unread >= 0 and post.copies(post.unread) == 0: return null
	if post.placed >= 0 and not post.has_gift(post.placed): return null
	var spent := 0
	for id in 12:
		if post.has_gift(id):
			if not post.unlocked(id): return null
			spent += COST[id%3]
		elif id % 3 == 0 and post.unlocked(id): return null
	if post.leaves + spent > post.total()*3: return null
	return post
