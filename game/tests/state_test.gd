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
	check(s.inventory[0] == 6 and s.coins == 30,"changing order does not consume goods")
	check(s.deliver().ok and s.coins == 65 and s.flowers_unlocked and s.bakery_stage == 1,"community unlocks flowers and preparation table")
	check(s.unlocked_crops() == 2 and s.order_choice == -1 and not s.deliver().ok,"delivery advances once and asks for next choice")
	check(not s.choose_order(2).ok,"invalid choice rejected")
	var market = State.new()
	market.harvest(0)
	market.harvest(1)
	market.choose_order(0)
	market.deliver()
	check(market.coins == 95 and not market.flowers_unlocked and market.bakery_stage == 0 and market.unlocked_crops() == 2,"market earns more money with same crop progression")
	s.selected = 3
	check(s.plant(0).ok and s.coins == 53 and s.plots[0].crop == 3,"flower occupies and costs a plot")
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
	shop.sell_surplus()
	check(shop.inventory[0] == 9 and shop.quality[0] == 2,"selling reserves both flour ingredients and premium quota")
	shop.inventory = [4,0,0]
	shop.quality = [1,0,0]
	shop.order_choice = -1
	check(shop.sell_surplus() == 15 and shop.quality[0] == 0,"premium sell price doubles only premium quantity")
	var saved = s.to_dict()
	var roundtrip = State.new()
	check(roundtrip.restore(JSON.parse_string(JSON.stringify(saved)),false),"v3 JSON roundtrip")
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
	var legacy = State.new().to_dict()
	legacy.version = 2
	legacy.order_index = 2
	legacy.coins = 127
	legacy.watermill = true
	for field in ["bakery_stage","flowers_unlocked","order_choice","quality","flour","mill_batch","mill_remaining","care_charges","care_keys"]: legacy.erase(field)
	check(roundtrip.restore(legacy,false) and roundtrip.coins == 127 and roundtrip.watermill and roundtrip.bakery_stage == 1 and roundtrip.order_choice == -1,"v2 migration retains economy and credits old bakery introduction")
	legacy.version = 1
	legacy.plots = legacy.plots.slice(0,18)
	legacy.plots[6].crop = 1
	legacy.plots[6].growth = 0.42
	check(roundtrip.restore(legacy,false) and roundtrip.plots[10].crop == 1 and is_equal_approx(roundtrip.plots[10].growth,0.42),"v1 physical A mapping preserved")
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
	staff.plots[1].crop = 1
	staff.plots[1].growth = 1.0
	work = staff.worker_harvest(0,1)
	check(work.ok and not work.replanted and staff.coins == 0 and staff.plots[1].crop == -1,"unaffordable replant leaves empty field without debt")
	staff.coins = 2
	staff.plots[1].crop = 1
	staff.plots[1].growth = 1.0
	work = staff.worker_harvest(0,1)
	check(work.ok and work.replanted and staff.coins == 0 and staff.plots[1].crop == 1 and staff.selected == 2,"replant pays original seed cost without changing player selection")
	staff.plots[3].crop = 3
	staff.plots[3].growth = 1.0
	check(not staff.worker_harvest(0,3).ok and not staff.worker_harvest(0,1).ok,"staff leaves flowers and immature plants alone")
	staff.player_position = [3.2,6.4]
	var staff_save = staff.to_dict()
	check(roundtrip.restore(JSON.parse_string(JSON.stringify(staff_save)),false) and roundtrip.workers == staff.workers and roundtrip.player_position == staff.player_position,"v4 retains staff jobs and player position")
	var corrupt_staff = staff_save.duplicate(true)
	corrupt_staff.workers[1].hired = "yes"
	before = roundtrip.coins
	check(not roundtrip.restore(corrupt_staff) and roundtrip.coins == before,"malformed worker save rejected atomically")
	corrupt_staff = staff_save.duplicate(true)
	corrupt_staff.player_position[0] = INF
	check(not roundtrip.restore(corrupt_staff),"non-finite player position rejected")
	var v3 = staff_save.duplicate(true)
	v3.version = 3
	v3.erase("workers")
	v3.erase("player_position")
	check(roundtrip.restore(v3,false) and not roundtrip.workers[0].hired and roundtrip.coins == staff.coins and roundtrip.plots[3].crop == 3,"v3 migration preserves garden and money without hiring automatically")
	test_statistics_and_fishing()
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
	check(restored.restore(JSON.parse_string(JSON.stringify(s.to_dict())),false) and restored.statistics.to_dict() == s.statistics.to_dict(),"v5 JSON round-trip preserves heatmap")
	var legacy = s.to_dict()
	legacy.version = 4
	legacy.erase("statistics")
	legacy.erase("fishing")
	check(restored.restore(legacy,false) and restored.total_keys == 120 and restored.statistics.lifetime.is_empty(),"old total retained without fabricated key distribution")
	var broken = s.to_dict()
	broken.statistics.days["2026-09-06"]["0"] = 999999
	var before = restored.to_dict()
	check(not restored.restore(broken,false) and restored.coins == before.coins and restored.statistics.lifetime.is_empty(),"inconsistent statistics reject whole save atomically")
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
	var old_fishing = {"collection":[3,2,1,4],"best":0.8}
	var migrated = FishingState.new()
	check(migrated.restore(old_fishing) and migrated.collection.slice(0,4) == [3,2,1,4] and migrated.collection.slice(4).reduce(func(a,b): return a+b,0) == 0,"four-fish saves expand without losing or inventing catches")
	check(migrated.records.reduce(func(a,b): return a+b,0) == 0,"legacy catches receive no fabricated size records")
	check(not migrated.select_spot(-1) and not migrated.select_spot(3),"invalid fishing spot rejected")
	migrated.spot = 2
	migrated.night = false
	check(3 not in migrated.candidates() and 11 not in migrated.candidates(),"moonlight species hidden in daytime")
	migrated.night = true
	check(3 in migrated.candidates() and 11 in migrated.candidates(),"night unlocks both moonlight species")
	var seen: Dictionary = {}
	for region in range(3):
		for is_night in [false,true]:
			migrated.spot = region
			migrated.night = is_night
			for i in range(250):
				migrated.phase = "idle"
				migrated.cast()
				seen[migrated.hooked] = true
	check(seen.size() == 12,"all twelve fish obtainable across three spots and day/night")
	migrated.phase = "idle"
	migrated.cast()
	migrated.tick(4,true)
	migrated.tick(5,true)
	check(migrated.phase == "result" and migrated.last_catch.is_empty(),"missed bite expires without reward")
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
	var old_save = s.to_dict()
	old_save.version = 5
	old_save.fishing = old_fishing
	old_save.erase("music_enabled")
	old_save.erase("music_volume")
	check(restored.restore(old_save,false) and not restored.music_enabled and restored.fishing.collection[3] == 4,"v5 save migration keeps old fish and starts music muted")
