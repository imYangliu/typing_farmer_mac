extends SceneTree
const State = preload("res://scripts/farm_state.gd")
var checks: int = 0
var failed: int = 0
func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		push_error(message)
func grow(s: ValleyState, seconds: int) -> void:
	for _i in range(ceili(seconds/5.0)): s.tick(5)
func harvest_all(s: ValleyState) -> void:
	for i in range(s.plot_count()): s.harvest(i)
func _init() -> void:
	var s = State.new()
	check(s.plot_count() == 26 and s.unlocked_crops() == 1 and s.order_choice == -1,"new farm offers a genuine choice")
	check(not s.order_ready() and not s.deliver().ok,"cannot deliver without choosing")
	s.harvest(0)
	s.harvest(1)
	check(s.inventory[0] == 6,"first two fields give six wheat")
	check(s.choose_order(0).ok and s.order_ready(),"market accepts starter goods")
	s.choose_order(1)
	check(s.inventory[0] == 6 and s.coins == 35,"changing order does not consume goods; harvest awards immediate bounty + combo")
	check(s.deliver().ok and s.coins == 70 and s.flowers_unlocked and s.bakery_stage == 1,"community unlocks flowers and preparation table")
	check(s.unlocked_crops() == 2 and s.order_choice == -1 and not s.deliver().ok,"delivery advances once and asks for next choice")
	check(not s.choose_order(2).ok,"invalid choice rejected")
	var market = State.new()
	market.harvest(0)
	market.harvest(1)
	market.choose_order(0)
	market.deliver()
	check(market.coins == 100 and not market.flowers_unlocked and market.bakery_stage == 0 and market.unlocked_crops() == 2,"market earns more money with same crop progression")
	s.selected = 3
	check(s.plant(0).ok and s.coins == 58 and s.plots[0].crop == 3,"flower occupies and costs a plot")
	check(not s.plant(0).ok and not s.harvest(0).ok,"flower cannot be overwritten or harvested")
	s.selected = 0
	s.plant(1)
	check(s.flower_supported(1) and s.flower_supported(10) and not s.flower_supported(9),"flower geometry follows staggered keyboard rows")
	grow(s,90)
	check(float(s.plots[1].flower_care) >= 0.5,"adjacent flower accompanies actual growth")
	var collected = s.harvest(1)
	check(collected.quality == 1 and s.quality[0] == 1 and s.inventory[0] == 3,"quality is one item within harvest, not extra inventory")
	var before: int = s.coins
	check(s.act(0).ok and s.coins == before+12 and s.plots[0].crop == -1,"flower relocation refunds exact cost")
	s.selected = 3
	s.plant(0)
	check(not s.harvest(2).get("quality",0) > 0,"flower next to already-ripe crop cannot award quality")
	# Complete the first bakery loop with earned resources only.
	harvest_all(s)
	s.choose_order(1)
	var earned: int = s.sell_surplus()
	check(earned > 0 and s.inventory[0] == 9,"sale reserves wheat required for outstanding flour")
	check(s.upgrade("watermill").ok,"earned mill repair without gifted currency")
	before = s.coins
	check(not s.upgrade("watermill").ok and s.coins == before,"repeat construction cannot charge")
	check(s.start_milling(3).ok and s.inventory[0] == 0 and s.mill_batch == 3,"milling atomically consumes nine wheat")
	check(not s.start_milling(1).ok,"cannot double-submit an occupied mill")
	grow(s,40)
	check(s.flour == 0 and s.mill_batch == 3,"flour not awarded early")
	grow(s,5)
	check(s.flour == 3 and s.mill_batch == 0 and s.order_ready(),"mill finishes after paid duration")
	grow(s,30)
	check(s.flour == 3,"completed batch cannot duplicate")
	check(s.deliver().ok and s.bakery_stage == 2 and s.flour == 0 and s.unlocked_crops() == 3,"earned bakery opening and third crop")
	# Produce premium wheat and flour for the breakfast garden, still without gifts.
	s.choose_order(1)
	s.selected = 0
	for i in [1,10,2,3]: check(s.plant(i).ok,"plant breakfast wheat %d" % i)
	s.selected = 1
	for i in [4,5]: check(s.plant(i).ok,"plant breakfast carrots %d" % i)
	grow(s,90)
	harvest_all(s)
	check(s.quality[0] >= 2 and s.inventory[0] >= 9 and s.inventory[1] == 4,"flower layout supplies premium breakfast ingredients")
	check(s.start_milling(1).ok,"first breakfast flour")
	grow(s,15)
	check(s.start_milling(1).ok,"second breakfast flour")
	grow(s,15)
	check(s.inventory[0] >= 3 and s.quality[0] >= 2,"milling preserves reserved premium wheat")
	check(s.deliver().ok and s.bakery_stage == 3 and s.order_index == 3,"earned complete garden progression")
	check(s.quality[0] >= 0 and s.quality[0] <= s.inventory[0],"quality subset invariant after delivery")
	check(s.upgrade("expanded").ok and s.plot_count() == 36,"earned expansion remains available")
	s.selected = 0
	for i in range(s.plot_count()): s.plant(i)
	grow(s,70)
	harvest_all(s)
	s.sell_surplus()
	check(s.upgrade("helper").ok,"earned helper through actual harvest income")
	check(s.plots[0].crop == 3,"bulk harvest leaves flower intact")
	var care = State.new()
	care.plots[2].growth = 0.0
	check(care.water(2).ok and care.care_charges == 2 and not care.water(2).ok,"targeted care costs once and enforces cooldown")
	grow(care,5)
	check(not care.water(2).ok and care.care_charges == 2,"repeat clicks after two seconds no longer accelerate freely")
	grow(care,20)
	check(care.water(2).ok and care.care_charges == 1 and care.total_keys == 0,"care resumes without changing typing telemetry")
	care.care_charges = 0
	check(not care.water(3).ok,"cannot care without earned charge")
	care.typing(119)
	check(care.care_charges == 0 and care.care_keys == 119,"charge threshold")
	care.typing(1)
	check(care.care_charges == 1 and care.care_keys == 0,"120 physical keys earn one charge")
	for i in range(10): care.typing(120)
	check(care.care_charges == 5 and care.care_keys == 0,"bank capped at five without hidden overflow")
	grow(care,50)
	check(care.care_charges == 5,"banked charges do not decay")
	var mapped = State.new()
	mapped.plots[10].crop = 0
	mapped.plots[10].growth = 0.0
	mapped.plots[2].growth = 0.0
	mapped.typing(1,0)
	check(mapped.last_key_index == 10 and mapped.plots[10].growth > mapped.plots[2].growth*10,"physical A targets matching plot")
	var growth: float = mapped.plots[2].growth
	mapped.typing(1,49)
	check(mapped.space_pulse > 0 and mapped.plots[2].growth > growth,"space shares natural growth")
	check(KeyboardFarm.mac_for_local(KEY_Q) == 12 and KeyboardFarm.mac_for_local(KEY_SPACE) == 49,"native/local physical key parity")
	var shop = State.new()
	shop.inventory = [15,0,0]
	shop.quality = [4,0,0]
	shop.bakery_stage = 2
	shop.order_choice = 1
	var quote := shop.surplus_quote()
	check(quote.count == 6 and quote.coins == 24 and shop.inventory[0] == 15 and shop.quality[0] == 4,"surplus quote does not consume reserved goods")
	check(shop.sell_surplus() == quote.coins and shop.surplus_quote().count == 0,"sale matches live quote exactly once")
	check(shop.inventory[0] == 9 and shop.quality[0] == 2,"selling reserves both flour ingredients and premium quota")
	shop.inventory = [4,0,0]
	shop.quality = [1,0,0]
	shop.order_choice = -1
	check(shop.sell_surplus() == 15 and shop.quality[0] == 0,"premium sell price doubles only premium quantity")
	var saved = s.to_dict()
	var roundtrip = State.new()
	check(roundtrip.restore(JSON.parse_string(JSON.stringify(saved)),false),"current JSON roundtrip")
	var same_plots: bool = true
	for i in range(s.plots.size()):
		same_plots = same_plots and roundtrip.plots[i].crop == s.plots[i].crop and is_equal_approx(roundtrip.plots[i].growth,s.plots[i].growth) and is_equal_approx(roundtrip.plots[i].flower_care,float(s.plots[i].get("flower_care",0)))
	check(same_plots and roundtrip.quality == s.quality and roundtrip.bakery_stage == 3 and roundtrip.helper,"save retains crops, quality, garden and helper")
	for field in ["mill_remaining","care_keys","bakery_stage"]:
		var broken = saved.duplicate(true)
		broken[field] = "bad"
		before = roundtrip.coins
		check(not roundtrip.restore(broken) and roundtrip.coins == before,"atomic rejection: "+field)
	var broken = saved.duplicate(true)
	broken.quality[0] = 999999
	check(not roundtrip.restore(broken),"quality outside inventory rejected")
	broken = saved.duplicate(true)
	broken.plots[1].flower_care = {"bad":true}
	check(not roundtrip.restore(broken),"invalid flower exposure rejected")
	for version in [1,2,3,4,5,7,6.5]:
		var unsupported = saved.duplicate(true)
		unsupported.version = version
		before = roundtrip.coins
		check(not roundtrip.restore(unsupported,false) and roundtrip.coins == before,"unsupported save version rejected atomically: "+str(version))
	for field in saved:
		var incomplete = saved.duplicate(true)
		incomplete.erase(field)
		if field == "post":
			# 邮局加入前写入的 v6 没有这一段。旧的农田字段仍逐一检查。
			check(roundtrip.restore(incomplete,false) and roundtrip.post.total() == 0 and roundtrip.coins == s.coins and roundtrip.bakery_stage == s.bakery_stage,"existing v6 starts a fresh postal route")
		else:
			check(not roundtrip.restore(incomplete,false),"incomplete current save rejected: "+field)
	var away = State.new()
	away.watermill = true
	away.inventory = [6,0,0]
	away.start_milling(1)
	away.selected = 0
	away.plant(10)
	var offline = away.to_dict()
	offline.saved_at = Time.get_unix_time_from_system()-100000
	check(roundtrip.restore(offline) and roundtrip.flour == 1 and roundtrip.mill_batch == 0 and roundtrip.plots[10].growth == 1 and roundtrip.coins == away.coins,"offline completes only paid batch and caps crop maturity")
	grow(roundtrip,100)
	check(roundtrip.flour == 1,"offline completion cannot repeat")
	roundtrip.focus_remaining = 1
	roundtrip.focus_running = true
	before = roundtrip.coins
	grow(roundtrip,10)
	check(roundtrip.coins == before+25 and roundtrip.focus_sessions == 1,"focus reward paid once")
	var staff = State.new()
	check(not staff.hire_worker(0).ok and staff.coins == 30,"unaffordable worker does not charge")
	staff.coins = 240
	check(staff.hire_worker(0).ok and staff.coins == 150,"first worker costs 90 once")
	check(not staff.hire_worker(0).ok and staff.coins == 150,"duplicate hire rejected")
	check(staff.hire_worker(1).ok and staff.coins == 0,"second worker costs 150 once")
	check(not staff.hire_worker(-1).ok and not staff.toggle_worker(2,"active"),"invalid worker rejected")
	staff.plots[0].flower_care = 0.7
	staff.selected = 2
	var work = staff.worker_harvest(0,0)
	check(work.ok and staff.inventory[0] == 3 and staff.quality[0] == 1 and staff.workers[0].harvests == 1,"worker collects actual crop quality")
	check(not staff.worker_harvest(1,0).ok and staff.inventory[0] == 3,"two workers cannot duplicate a harvest")
	check(staff.selected == 2 and staff.plots[0].crop == -1,"default harvest only preserves seed choice")
	staff.toggle_worker(0,"active")
	check(not staff.worker_harvest(0,1).ok and staff.plots[1].crop == 0,"paused worker cannot harvest")
	staff.toggle_worker(0,"active")
	staff.toggle_worker(0,"replant")
	staff.order_index = 2
	var staff_coins_before: int = staff.coins
	staff.plots[1].crop = 1
	staff.plots[1].growth = 1.0
	work = staff.worker_harvest(0,1)
	check(work.ok and work.replanted and staff.coins == staff_coins_before + 2 and staff.plots[1].crop == 1 and staff.selected == 2,"worker harvest awards bounty and replants without changing player selection")
	var flow_test: ValleyState = State.new()
	flow_test.plots[0].crop = 0
	flow_test.plots[0].growth = 1.0
	var fh_before: int = flow_test.total_harvests
	flow_test.typing(1, KeyboardFarm.MAC_CODES[0])
	check(flow_test.total_harvests == fh_before + 1 and flow_test.plots[0].crop == 0 and flow_test.plots[0].growth == 0.0,"typing a ripe key auto-harvests and replants")
	flow_test.typing(40, KeyboardFarm.MAC_CODES[1])
	check(flow_test.flow_active,"sustained typing activates typing flow")
	var pa: Dictionary = flow_test.plant_all()
	check(pa.ok and pa.planted.size() > 0,"plant_all fills empty plots")
	var pre_fish_coins: int = flow_test.coins
	var pre_fish_growth: float = flow_test.plots[10].growth
	var fish_reward: Dictionary = flow_test.claim_fish_reward({"fish": 0, "new": true, "record": true})
	check(fish_reward.ok and flow_test.coins > pre_fish_coins and flow_test.plots[10].growth > pre_fish_growth,"fishing reward pays coins and boosts farm growth")
	staff.plots[3].crop = 3
	staff.plots[3].growth = 1.0
	check(not staff.worker_harvest(0,3).ok and not staff.worker_harvest(0,1).ok,"staff leaves flowers and immature plants alone")
	staff.player_position = [3.2,6.4]
	var staff_save = staff.to_dict()
	check(roundtrip.restore(JSON.parse_string(JSON.stringify(staff_save)),false) and roundtrip.workers == staff.workers and roundtrip.player_position == staff.player_position,"current save retains staff jobs and player position")
	var corrupt_staff = staff_save.duplicate(true)
	corrupt_staff.workers[1].hired = "yes"
	before = roundtrip.coins
	check(not roundtrip.restore(corrupt_staff) and roundtrip.coins == before,"malformed worker save rejected atomically")
	corrupt_staff = staff_save.duplicate(true)
	corrupt_staff.player_position[0] = INF
	check(not roundtrip.restore(corrupt_staff),"non-finite player position rejected")
	test_statistics_and_fishing()
	test_post()
	print("STATE TESTS: %d checks, %d failures" % [checks,failed])
	quit(0 if failed == 0 else 1)

func test_statistics_and_fishing() -> void:
	var s = State.new()
	s.statistics.record(0,12,"2026-09-01")
	s.statistics.record(12,8,"2026-09-06")
	s.statistics.record(0,3,"2026-09-06")
	check(KeyStatistics.total(s.statistics.counts(0,"2026-09-06")) == 11,"statistics isolate local calendar day")
	check(KeyStatistics.total(s.statistics.counts(1,"2026-09-06")) == 23,"seven-day totals include each day once")
	check(KeyStatistics.total(s.statistics.counts(1,"2026-09-12")) == 11,"seven-day window excludes older records")
	check(s.statistics.counts(2).get("0") == 15,"lifetime aggregates physical A without input text")
	s.statistics.record(-1,5)
	s.statistics.record(128,5)
	s.statistics.record(0,-1)
	s.statistics.record(0,99,"2026-02-30")
	check(KeyStatistics.total(s.statistics.counts(2)) == 23,"invalid key/count/date never pollutes statistics")
	s.typing(500,49)
	check(s.total_keys == 120 and s.statistics.lifetime["49"] == 500,"raw statistics independent of growth reward cap")
	var restored = State.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(s.to_dict())),false) and restored.statistics.to_dict() == s.statistics.to_dict(),"current JSON round-trip preserves heatmap")
	var broken = s.to_dict()
	broken.statistics.days["2026-09-06"]["0"] = 999999
	var before = restored.to_dict()
	check(not restored.restore(broken,false) and restored.coins == before.coins and restored.statistics.to_dict() == before.statistics,"inconsistent statistics reject whole save atomically")
	broken = s.to_dict()
	broken.statistics.lifetime["0"] = "text"
	check(not restored.restore(broken,false),"malformed statistics rejected")
	broken = s.to_dict()
	broken.statistics.lifetime["128"] = 1
	check(not restored.restore(broken,false),"unknown out-of-range key rejected in save")
	check(KeyStatistics.date_before("2024-03-01",1) == "2024-02-29" and KeyStatistics.date_before("2026-01-01",1) == "2025-12-31","calendar rollover handles leap years and year boundaries")
	var history = KeyStatistics.new()
	for i in range(45): history.record(1,1,KeyStatistics.date_before("2026-09-06",44-i))
	check(history.days.size() == 31 and history.lifetime["1"] == 45,"daily history bounded while lifetime retained")
	check(history.counts(1,"2026-09-06")["1"] == 7,"retained daily history supports rolling week")

	var fish: FishingState = s.fishing
	fish.rng.seed = 42
	check(fish.collection.size() == 12 and fish.records.size() == 12,"twelve stable species and size records")
	check(fish.cast() and not fish.cast(),"only one cast can be active")
	check(not fish.select_spot(2),"cannot change fish pool during a cast")
	var wait_before = fish.time_left
	fish.tick(1,false)
	check(fish.time_left == wait_before and not fish.holding,"away pauses fishing and clears hold")
	fish.tick(4,true)
	check(fish.phase == "bite","waiting progresses to visual bite")
	check(fish.reel().ok and fish.phase == "reeling" and fish.collection.reduce(func(a,b): return a+b,0) == 0,"hook starts tug without instant reward")
	fish.holding = true
	fish.tick(5,true)
	check(fish.phase == "result" and fish.last_catch.is_empty(),"holding continuously snaps line without reward")
	fish.cast()
	fish.tick(4,true)
	fish.reel()
	var hooked = fish.hooked
	for i in range(900):
		if fish.phase != "reeling": break
		fish.holding = fish.tension < 0.58
		fish.tick(0.02,true)
	check(fish.phase == "result" and fish.collection[hooked] == 1 and not fish.last_catch.is_empty(),"balanced press-release lands an actual fish")
	check(fish.records[hooked] >= FishingState.SPECIES[hooked].size.x and fish.records[hooked] <= FishingState.SPECIES[hooked].size.y,"catch length respects species size range")
	check(fish.last_catch.new and fish.last_catch.record,"first catch reports discovery and record")
	fish.land()
	check(not fish.reel().ok and fish.collection[hooked] == 1,"completed catch cannot be duplicated")
	check(s.coins == 30 and s.inventory == [0,0,0],"fishing never consumes farm resources")
	var roundtrip_ok: bool = restored.restore(JSON.parse_string(JSON.stringify(s.to_dict())),false)
	for i in range(12): roundtrip_ok = roundtrip_ok and is_equal_approx(restored.fishing.records[i],fish.records[i])
	check(roundtrip_ok and restored.fishing.collection == fish.collection and restored.fishing.phase == "idle","fish collection and sizes survive JSON round-trip")
	var pool = FishingState.new()
	var incomplete_fish = pool.to_dict()
	incomplete_fish.collection = [3,2,1,4]
	check(not pool.restore(incomplete_fish),"four-entry fish collection rejected")
	incomplete_fish = pool.to_dict()
	incomplete_fish.erase("records")
	check(not pool.restore(incomplete_fish),"missing fish length records rejected")
	check(not pool.select_spot(-1) and not pool.select_spot(3),"invalid fishing spot rejected")
	pool.spot = 2
	pool.night = false
	check(3 not in pool.candidates() and 11 not in pool.candidates(),"moonlight species hidden in daytime")
	pool.night = true
	check(3 in pool.candidates() and 11 in pool.candidates(),"night unlocks both moonlight species")
	# 对照同一组随机数。鱼群提高新鱼权重，但白天仍遇不到夜钓限定鱼。
	var targeted := FishingState.new()
	targeted.spot = 2
	targeted.collection[6] = 1
	targeted.collection[4] = 1
	var finds := [0, 0]
	for mode in 2:
		targeted.aim = targeted.school() if mode == 1 else Vector2(.5,.6)
		check(targeted.at_school() == (mode == 1), "gold ripple aim test")
		targeted.rng.seed = 65
		for i in 200:
			targeted.phase = "idle"
			targeted.cast()
			if targeted.hooked == 2: finds[mode] += 1
			if targeted.hooked in [3,11]: check(false, "school does not bypass time restriction")
	check(finds[1] > finds[0] and finds[1] < 200, "school favors undiscovered fish without guaranteeing one")
	var seen: Dictionary = {}
	for region in range(3):
		for is_night in [false,true]:
			pool.spot = region
			pool.night = is_night
			for i in range(250):
				pool.phase = "idle"
				pool.cast()
				seen[pool.hooked] = true
	check(seen.size() == 12,"all twelve fish obtainable across three spots and day/night")
	pool.phase = "idle"
	pool.cast()
	pool.tick(4,true)
	pool.tick(5,true)
	check(pool.phase == "result" and pool.last_catch.is_empty(),"missed bite expires without reward")
	broken = s.to_dict()
	broken.fishing.collection[0] = -1
	check(not restored.restore(broken,false),"negative fish collection rejected")
	broken = s.to_dict()
	broken.fishing.records[0] = 999
	check(not restored.restore(broken,false),"impossible fish length rejected")
	broken = s.to_dict()
	broken.fishing.best = INF
	check(not restored.restore(broken,false),"nonfinite fish record rejected")
	s.music_enabled = true
	s.music_volume = 0.35
	check(restored.restore(JSON.parse_string(JSON.stringify(s.to_dict())),false) and restored.music_enabled and is_equal_approx(restored.music_volume,0.35),"independent BGM settings persist")
	broken = s.to_dict()
	broken.music_volume = 4
	check(not restored.restore(broken,false),"invalid music volume rejected atomically")
	broken = s.to_dict()
	broken.music_enabled = "yes"
	check(not restored.restore(broken,false),"invalid music enabled flag rejected")

func test_post() -> void:
	var post := ValleyPost.new("2028-02-28")
	var start_notes := post.melody()
	check(start_notes.size() == 12 and start_notes == post.melody(), "12 daily notes reproducible")
	for i in start_notes.size():
		check(start_notes[i] >= 0 and start_notes[i] < 26 and start_notes[i] not in start_notes.slice(maxi(0,i-4), i), "distinct recent notes")
	check(not post.plan(-1) and not post.plan(4) and post.plan(2) and post.today_card() == 12, "choose today before first delivery")
	post.work(post.key_target()-1,post.harvest_target()-1)
	check(post.total() == 0 and not post.delivered_today(), "partial tasks cannot be added together")
	var partial := ValleyPost.from_dict(JSON.parse_string(JSON.stringify(post.to_dict())))
	check(partial != null and partial.keys == post.keys and partial.harvests == post.harvests, "partial progress persists")
	post.work(0,1)
	check(post.total() == 1 and post.leaves == 1 and post.placed == 6 and post.unread == 12, "first harvest delivery places route gift")
	check(post.plan(3) and post.today_card() == 12 and post.next_card() == 18, "change tomorrow without moving today's letter")
	check(not post.fish_at((post.spot()+1)%3,post.night()) and not post.fish_at(post.spot(),not post.night()),"fish spot and lighting required")
	check(post.fish_at(post.spot(),post.night()) and not post.fish_at(post.spot(),post.night()),"one fishing credit")
	for result in [5555,5560,5200]: post.finish_tune(result)
	post.work(1050,120)
	check(post.total() == 1 and post.leaves == 3 and post.done_count() == 3 and post.best_ms == 5200 and post.record_ms == 5200,"one card, three leaves, best of three plays")
	check(not post.advance_to("2028-02-27") and not post.advance_to(post.day) and not post.advance_to("2028-02-30") and post.done_count() == 3, "same date, rollback and invalid date keep daily receipts")
	check(post.advance_to("2028-02-29") and post.melody() != start_notes and post.today_card() == 18 and post.done_count() == 0 and post.best_ms == 0 and post.record_ms == 5200, "leap day resets only daily progress")
	check(post.advance_to("2028-06-07") and post.total() == 1 and post.unread == 12 and post.leaves == 3, "no decay, skip or free mail after long absence")
	post.fish_at(post.spot(),post.night())
	check(post.copies(18) == 1 and post.has_gift(9) and post.placed == 6,"first summer or winter visit does not replace a chosen gift")
	var data := post.to_dict()
	for field in data:
		var invalid := data.duplicate(true)
		invalid.erase(field)
		check(ValleyPost.from_dict(invalid) == null, "reject missing postal field " + field)
	for item in [["visits", [1,0,0]],["visits",[0,0,1,0]],["keys",1.5],["leaves",7],["owned",4095],["placed",11],["unread",5],["best_ms",35],["route",-1]]:
		var invalid := data.duplicate(true)
		invalid[item[0]] = item[1]
		check(ValleyPost.from_dict(invalid) == null,"reject invalid mail " + item[0])

	var farm := ValleyState.new()
	farm.post = ValleyPost.new("2026-12-12")
	farm.harvest_and_replant(0, true)
	check(farm.post.harvests == 0,"helper harvests cannot deliver mail")
	farm.harvest(1)
	check(farm.post.harvests == 1,"manual harvest credited")
	farm.typing(80)
	farm.typing(80)
	check(farm.post.total() == 1 and farm.post.placed == 0,"typing alone delivers a letter")
	check(not farm.place_souvenir(-1) and not farm.place_souvenir(12) and not farm.place_souvenir(1) and not farm.rain_for_leaves(),"out of range or locked, cannot spend missing leaves")
	for i in 2:
		farm.post.advance_to(KeyStatistics.date_before(farm.post.day,-1))
		farm.post.finish_tune(6500)
	farm.coins = 59
	check(farm.post.unlocked(1) and not farm.place_souvenir(1) and farm.post.leaves == 3 and farm.coins == 59,"no partial payment")
	farm.coins = 100
	check(farm.place_souvenir(1) and farm.post.leaves == 1 and farm.coins == 40, "craft tier two once")
	check(farm.place_souvenir(0) and farm.place_souvenir(1) and farm.coins == 40 and farm.post.leaves == 1,"owned gifts free to swap")
	farm.post.work(200,0)
	for plot in farm.plots:
		if plot.crop >= 0: plot.growth = 1.0
	check(not farm.rain_for_leaves() and farm.post.leaves == 2,"no rain charge for fully grown farm")
	farm.plots[0].crop = 0
	farm.plots[0].growth = .2
	check(farm.rain_for_leaves() and is_equal_approx(farm.plots[0].growth,.55) and farm.post.leaves == 0,"rain growth and exact spend")
	var saved := farm.to_dict()
	var restored := ValleyState.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(saved)),false) and restored.post.to_dict() == farm.post.to_dict(), "v6 retains completed mail and purchases")
	saved.post.leaves = -1
	saved.coins = 0
	check(not restored.restore(saved,false) and restored.coins == 40 and restored.post.placed == 1, "damaged mail rejected before applying farm changes")

	# 走完四条邮路，再重走一轮。每天模拟关机重开，确认集齐前不发重复卡。
	post = ValleyPost.new("2027-12-19")
	for i in 48:
		var id := i % 24
		check(post.today_card() == id and post.copies(id) == i / 24,"next unseen card or gold stamp on day %d" % i)
		post.finish_tune(3000+i)
		var reload := ValleyPost.from_dict(JSON.parse_string(JSON.stringify(post.to_dict())))
		check(reload != null and reload.today_card() == id and reload.total() == i+1 and reload.collected() == mini(24,i+1),"roundtrip mail on day %d" % i)
		if reload == null: return
		post = reload
		post.finish_tune(2900)
		check(post.leaves == i+1 and post.copies(id) == i/24 + 1,"no duplicate on replay")
		if i in [5,11,17]: check(not post.plan(i/6),"complete routes wait until all cards found")
		post.advance_to(KeyStatistics.date_before(post.day,-1))
	check(post.collected() == 24 and post.total() == 48 and post.visits == [12,12,12,12] and post.plan(3),"two full routes through the valley")
	for id in 12: check(post.unlocked(id),"all souvenir patterns available")

	# 招待不动委托和待磨的材料。好感只增不减，满档后不消耗。
	farm = ValleyState.new()
	farm.post = ValleyPost.new("2026-11-24")
	farm.inventory = [9,4,1]
	farm.quality = [2,0,0]
	farm.order_choice = 1
	farm.bakery_stage = 2
	check(farm.post.guest() == -1 and not farm.treat_guest(0), "no treat without guest")
	for i in 6:
		farm.post.advance_to(KeyStatistics.date_before(farm.post.day,-1))
		farm.post.work(300,0)
	check(farm.post.guest() == 0 and not farm.treat_guest(0) and not farm.treat_guest(1), "guest joins on last letter, flour and order reserved")
	farm.inventory[0] += 1
	check(not farm.treat_guest(3) and not farm.treat_guest(-1) and farm.treat_guest(0) and farm.inventory[0] == 9 and farm.quality[0] == 2, "favorite uses one spare normal wheat")
	check(farm.post.bonds[0] == 2 and not farm.treat_guest(2) and farm.inventory[2] == 1, "favorite earns two hearts, once per day")
	check(restored.restore(JSON.parse_string(JSON.stringify(farm.to_dict())),false) and restored.post.bonds[0] == 2 and not restored.treat_guest(2), "meal and progress survive relaunch")
	farm.post.advance_to("2027-04-01")
	check(farm.post.bonds[0] == 2 and farm.treat_guest(2) and farm.post.friendship_bonus() == 1, "no decay, other food earns one point, first permanent bonus")
	var growth: float = farm.plots[2].growth
	farm.tick(1)
	check(is_equal_approx(farm.plots[2].growth,growth + 1.01/85.0),"friend bonus applied to real growth")
	farm.post = post
	farm.inventory = [99,99,99]
	for i in 32:
		post.advance_to(KeyStatistics.date_before(post.day,-1))
		var who := post.guest()
		check(who >= 0 and farm.treat_guest(ValleyPost.FAVORITES[who]) and post.guest() == who,"daily visitor rotates")
	post.advance_to(KeyStatistics.date_before(post.day,-1))
	check(post.bonds == [15,15,15,15] and post.friendship_bonus() == 12 and not farm.treat_guest(0),"all bonds capped and no wasted treats")
	for entry in [["bonds",[0,0,0,16]],["bonds",[1,0]],["treated",4],["treated",-2]]:
		var bad := post.to_dict()
		bad[entry[0]] = entry[1]
		check(ValleyPost.from_dict(bad) == null,"reject bad guest data")
