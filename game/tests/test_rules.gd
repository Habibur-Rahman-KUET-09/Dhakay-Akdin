## The map, driving and shift rules (§৪.১).
extends "res://tests/check.gd"

const RoadMap = preload("res://scripts/rules/road_map.gd")
const Driver = preload("res://scripts/rules/driver.gd")
const Shift = preload("res://scripts/rules/shift.gd")

## A small map: a two-way loop, a one-way lane going east, a dead end.
##   0123456
## 0 #######
## 1 #H....#
## 2 #.##.##
## 3 #.eee.#
## 4 #.##..#
## 5 #######
const SMALL := ["#######", "#H....#", "#.##.##", "#.eee.#", "#.##..#", "#######"]


func small() -> RoadMap:
	return RoadMap.parse("small", PackedStringArray(SMALL))


func p(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


## Runs the driver until it enters n tiles or stops.
func drive(d: Driver, n: int) -> Array:
	var all := []
	var entered := 0
	var i := 0
	while i < 1000 and entered < n and d.moving:
		var e := d.update(0.1)
		entered += e.count(Driver.Event.ENTERED)
		all.append_array(e)
		i += 1
	return all


func test_tiles_home_and_one_way_rules() -> void:
	var m := small()
	eq(m.home, p(1, 1), "home")
	eq(m.one_way(p(2, 3)), RoadMap.E, "lane direction")
	eq(m.move(p(1, 3), RoadMap.E), RoadMap.Move.OK, "into the lane its way")
	eq(m.move(p(5, 3), RoadMap.W), RoadMap.Move.WRONG_WAY, "into the lane against it")
	eq(m.move(p(3, 3), RoadMap.W), RoadMap.Move.WRONG_WAY, "back along the lane")
	eq(m.move(p(4, 2), RoadMap.S), RoadMap.Move.OK, "crossing the lane")
	eq(m.move(p(1, 1), RoadMap.N), RoadMap.Move.BLOCKED, "into a building")
	check(not m.is_road(p(-1, 0)), "outside the map is not road")


func test_routes_are_shortest_and_legal() -> void:
	var m := small()
	eq(m.distance(p(1, 3), p(5, 3)), 4, "through the lane")
	eq(m.distance(p(5, 3), p(1, 3)), 10, "round the loop, not back through the lane")
	eq(m.route(p(1, 1), p(1, 1)), [], "already there")
	eq(m.distance(p(1, 1), p(5, 4)), 7, "")
	eq(m.distances_from(p(1, 1)).size(), m.roads().size(), "every road reachable from home")


func test_bad_maps_are_refused() -> void:
	check(RoadMap.parse("x", PackedStringArray(["###", "#.#", "###"])) == null, "no home")
	check(RoadMap.parse("x", PackedStringArray(["###", "#H", "###"])) == null, "ragged rows")
	check(RoadMap.parse("x", PackedStringArray(["###", "#H?", "###"])) == null, "unknown tile")
	var bad_place := [{"id": "x", "names": {"en": "X"}, "at": p(0, 0)}]
	check(RoadMap.parse("x", PackedStringArray(["###", "#H#", "###"]), bad_place) == null, "place off the road")


func test_main_roads_and_roundabouts() -> void:
	var m: RoadMap = RoadMap.parse("ring", PackedStringArray(["#####", "#HMM#", "#MOM#", "#MMM#", "#####"]))
	check(not m.is_road(p(2, 2)), "the island is not road")
	eq(m.kind_at(p(2, 1)), RoadMap.Kind.MAIN_ROAD, "main road")
	eq(m.distance(p(1, 1), p(3, 3)), 4, "round the island")


func test_mirpur_every_road_reaches_every_other() -> void:
	_whole("mirpur")


func test_old_dhaka_every_road_reaches_every_other() -> void:
	_whole("old_dhaka")


## Every road of an area reachable from home and back, its places real
## and one to a tile, with some one-way lanes.
func _whole(area: String) -> void:
	var m: RoadMap = RoadMap.load_area(area)
	check(m != null, "loads")
	if m == null:
		return
	var roads := m.roads()
	check(roads.size() > 500, "a real town's worth of roads")
	eq(m.distances_from(m.home).size(), roads.size(), "every road reachable from home")
	# And home reachable from every road: a search backwards from home.
	var seen := {m.home: true}
	var queue: Array[Vector2i] = [m.home]
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		for d in 4:
			var n := RoadMap.step(c, d)
			if m.is_road(n) and not seen.has(n) and m.move(n, RoadMap.opposite(d)) == RoadMap.Move.OK:
				seen[n] = true
				queue.append(n)
	eq(seen.size(), roads.size(), "home reachable from every road")
	check(m.credit.contains("OpenStreetMap"), "credits OpenStreetMap")
	check(m.places.size() >= 10, "real places")
	var tiles := {}
	for pl in m.places:
		tiles[pl.at] = true
	eq(tiles.size(), m.places.size(), "one place per tile")
	var one_way := roads.filter(func(r): return m.one_way(r) >= 0)
	check(not one_way.is_empty(), "some one-way lanes")


func test_follows_the_road_and_stops_at_a_dead_end() -> void:
	var d := Driver.new(small(), 2.0, p(1, 1), RoadMap.E)
	var e := drive(d, 10)
	eq([d.cell, d.heading, d.moving], [p(5, 1), RoadMap.E, false], "at the dead end")
	eq(e.count(Driver.Event.ENTERED), 4, "tiles entered")
	eq(e.back(), Driver.Event.WAITING, "waiting")


func test_follows_a_bend_with_one_way_on() -> void:
	var d := Driver.new(small(), 2.0, p(4, 4), RoadMap.E)
	drive(d, 2)
	eq([d.cell, d.heading], [p(5, 3), RoadMap.N], "round the bend")


func test_a_turn_is_used_at_the_next_junction_that_has_it() -> void:
	var d := Driver.new(small(), 2.0, p(1, 1), RoadMap.E)
	d.swipe(Driver.RIGHT)
	drive(d, 1)
	eq(d.queued, Driver.RIGHT, "no road right at (2,1): kept for later")
	drive(d, 2)
	eq([d.cell, d.heading], [p(4, 1), RoadMap.S], "turned right at (4,1)")
	eq(d.queued, -1, "used up")


func test_swiping_back_turns_round_at_once_mid_tile() -> void:
	var d := Driver.new(small(), 2.0, p(1, 1), RoadMap.E)
	d.update(0.25)
	eq(d.swipe(Driver.BACK), [Driver.Event.U_TURN], "events")
	eq([d.cell, d.heading], [p(2, 1), RoadMap.W], "turned round")
	near(d.progress, 0.5, "progress")
	near(d.position().x, 1.5, "same place on screen")


func test_a_t_junction_waits_and_a_swipe_gets_it_going() -> void:
	var d := Driver.new(small(), 2.0, p(4, 3), RoadMap.N)
	var e := drive(d, 2)
	eq(d.cell, p(4, 1), "at the junction")
	eq(e.back(), Driver.Event.WAITING, "left or right?")
	check(not d.moving, "stopped")
	d.swipe(Driver.RIGHT)
	eq([d.moving, d.heading], [true, RoadMap.E], "going right")


func test_going_the_wrong_way_is_allowed_but_reported() -> void:
	var d := Driver.new(small(), 2.0, p(5, 4), RoadMap.N)
	d.swipe(Driver.LEFT)
	var e := drive(d, 1)
	check(e.has(Driver.Event.WRONG_WAY), "reported")
	eq([d.cell, d.heading], [p(5, 3), RoadMap.W], "into the lane")


func test_it_never_goes_the_wrong_way_by_itself() -> void:
	var d := Driver.new(small(), 2.0, p(5, 4), RoadMap.N)
	var e := drive(d, 1)
	check(not e.has(Driver.Event.WRONG_WAY), "no wrong way")
	eq([d.cell, d.moving], [p(5, 3), false], "waits: west is the lane")


func test_destinations_are_real_places_far_enough() -> void:
	var m: RoadMap = RoadMap.load_area("mirpur")
	for seed_value in 20:
		var s := Shift.new(m, 2.0, 0.5, 8, seed_value)
		check(not s.place.is_empty(), "a place")
		eq(s.destination, s.place.get("at"), "at the place")
		check(s.remaining >= 8, "far enough (%d)" % s.remaining)


func test_reaching_the_destination_counts_and_picks_another() -> void:
	var s := Shift.new(small(), 2.0, 0.5, 3, 1)
	s.pedal = true
	s.accel = 10.0
	var events := []
	var i := 0
	# Drive the legal route, swiping each turn a tile ahead as a player would.
	while i < 400 and s.delivered == 0:
		var path = s.map.route(s.driver.cell, s.destination)
		var h := s.driver.heading
		var first := _dir(s.driver.cell, path[0])
		if first != h:
			s.swipe((first - h + 4) % 4)
		elif path.size() > 1:
			s.swipe((_dir(path[0], path[1]) - h + 4) % 4)
		events.append_array(s.update(0.05))
		i += 1
	eq(s.delivered, 1, "delivered")
	check(events.has(Driver.Event.ARRIVED), "arrived event")
	check(not events.has(Driver.Event.WRONG_WAY), "never the wrong way")
	check(s.destination != s.driver.cell, "a new destination")


func test_a_waterlogged_road_halves_the_speed() -> void:
	var m: RoadMap = RoadMap.parse("wet", PackedStringArray(["######", "#HW..#", "######"]))
	var s := Shift.new(m, 2.0, 0.5, 1, 1)
	s.pedal = true
	s.accel = 100.0
	s.update(0.05)
	near(s.driver.speed, 1.0, "top speed on the water is half")


func test_pedal_brake_and_coast() -> void:
	var s := Shift.new(small(), 1.0, 0.5, 3, 1)
	s.update(0.5)
	near(s.speed_now, 0.0, "no pedalling, no moving")
	eq(s.driver.cell, small().home, "still at home")
	s.pedal = true
	for i in 10:
		s.update(0.1)
	near(s.speed_now, minf(1.0, s.accel * 1.0), "gathers speed", 1e-3)
	s.accel = 100.0
	s.update(0.1)
	near(s.speed_now, 1.0, "never above the top speed")
	s.pedal = false
	s.update(1.0)
	near(s.speed_now, 1.0 - s.coast, "rolls on, slowing", 1e-3)
	s.brake = true
	s.update(1.0)
	near(s.speed_now, 0.0, "the brake stops it")


func _dir(a: Vector2i, b: Vector2i) -> int:
	for d in 4:
		if RoadMap.step(a, d) == b:
			return d
	return -1


func test_traffic_ahead_holds_the_rickshaw_back() -> void:
	var s := Shift.new(small(), 1.0, 0.5, 3, 1)
	s.pedal = true
	s.accel = 100.0
	s.room = 0.0
	s.update(0.1)
	near(s.speed_now, 0.0, "blocked: no speed")
	s.room = 0.5
	s.update(0.1)
	near(s.speed_now, 0.5, "half the road free: half speed")


# --- The day with passengers (day.gd, fares.gd) --------------------------

const Day = preload("res://scripts/rules/day.gd")
const Fares = preload("res://scripts/rules/fares.gd")
const Balance = preload("res://scripts/rules/balance.gd")


func test_fares_and_ratings() -> void:
	var f := Fares.new(Balance.new())
	eq(f.fair(30), 80, "25 + 30 x 1.8 = 79, to the nearest 5: 80")
	eq(f.fair(0), 25, "the base fare")
	eq(f.counter(65), 80, "1.2 x 65 = 78, rounded to 80")
	eq(f.stars(10.0, 10.0, 0, "normal"), 5.0, "on time")
	eq(f.stars(11.5, 10.0, 0, "normal"), 4.0, "15% late: one star off")
	eq(f.stars(12.5, 10.0, 0, "normal"), 4.0, "25% late: one off (a star for every 15%)")
	eq(f.stars(13.5, 10.0, 0, "normal"), 3.0, "35% late: two off")
	eq(f.stars(10.0, 10.0, 2, "normal"), 4.0, "two flooded tiles: one off")
	eq(f.stars(30.0, 10.0, 0, "normal"), 1.0, "never below one")
	eq(f.stars(11.5, 10.0, 0, "elder"), 4.5, "elders give half a star more")
	eq(f.tip(5.0), 10, "a tip for five stars")
	eq(f.tip(4.5), 0, "none below")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 50:
		var t := f.pick_type(rng)
		check(Fares.TYPES.has(t), "a known type")
		var o := f.offer(t, 65, rng)
		check(o % 5 == 0 and o >= 35 and o <= 75, "offer %d in range for %s" % [o, t])


func _mirpur() -> RoadMap:
	return RoadMap.load_area("mirpur")


func test_the_day_keeps_passengers_waiting() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 3)
	check(d.waiting.size() >= 3 and d.waiting.size() <= 5, "3 to 5 waiting (%d)" % d.waiting.size())
	for w in d.waiting:
		check(d.map.is_road(w.at), "waiting on a road")
		check(w.tiles >= 8, "a real trip")
		eq(d.map.distance(w.at, w.place.at), w.tiles, "fare distance is the legal route")
	check(d.riding.is_empty(), "nobody aboard yet")
	check(d.waiting.any(func(w): return w.at == d.destination), "the arrow points at a passenger")


func test_a_day_in_old_dhaka() -> void:
	var d := Day.new(RoadMap.load_area("old_dhaka"), Balance.new(), 3)
	check(d.waiting.size() >= 3, "passengers waiting in Old Dhaka")
	for w in d.waiting:
		check(d.map.is_road(w.at), "waiting on a road")
		eq(d.map.distance(w.at, w.place.at), w.tiles, "fare distance is the legal route")
	for i in 600:
		d.update(0.1)
	check(d.map.is_road(d.driver.cell), "a minute later, still on the road")


func test_bargain_ride_and_get_paid() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 5)
	var w: Dictionary = d.waiting[0]
	# Pull up beside the passenger.
	d.driver.cell = w.at
	d.driver.progress = 0.0
	var events := d.update(0.01)
	check(events.has(Day.OFFER), "stopping beside them opens the bargaining")
	eq(d.offer_for, w, "talking to them")
	d.accept()
	eq(d.riding.fare, w.offer, "rides at the offered fare")
	eq(d.destination, w.place.at, "the arrow points at the drop-off")
	# Drive the route, swiping each turn a tile ahead.
	d.pedal = true
	d.accel = 100.0
	var got := []
	var i := 0
	while i < 6000 and d.trips == 0:
		var path = d.map.route(d.driver.cell, d.destination)
		if path == null or path.is_empty():
			break
		var h := d.driver.heading
		var first := _dir(d.driver.cell, path[0])
		if first != h:
			d.swipe((first - h + 4) % 4)
		elif path.size() > 1:
			d.swipe((_dir(path[0], path[1]) - h + 4) % 4)
		got.append_array(d.update(0.05))
		i += 1
	eq(d.trips, 1, "delivered")
	check(got.has(Day.DELIVERED), "delivered event")
	check(d.money + d.fines >= w.offer, "paid at least the fare (%d, fines %d)" % [d.money, d.fines])
	check(d.riding.is_empty(), "the passenger got off")


func test_counter_offer_and_refusal() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 9)
	var w: Dictionary = d.waiting[0]
	d.driver.cell = w.at
	d.update(0.01)
	d.refuse()
	check(d.offer_for.is_empty() and w.refused, "said no: they stay, refused")
	check(d.waiting.has(w), "still waiting")
	d.update(0.01)
	check(d.offer_for.is_empty(), "not asked again while still beside them")
	var agreed := 0
	for seed_value in 20:
		var e := Day.new(_mirpur(), Balance.new(), 100 + seed_value)
		var p: Dictionary = e.waiting[0]
		e.driver.cell = p.at
		e.update(0.01)
		if e.counter():
			agreed += 1
			eq(e.riding.fare, e.fares.counter(p.fair), "rides at the counter fare")
		else:
			check(not e.waiting.has(p), "said no to the counter: walked off")
	check(agreed > 0 and agreed < 20, "some agree, some walk off (%d of 20)" % agreed)


func test_the_day_ends_and_red_lights_fine() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 2)
	eq(d.hour(), 7.0, "7 in the morning")
	var events := d.update(d.day_seconds / 2.0)
	near(d.hour(), 14.0, "half way: 2 pm")
	events = d.update(d.day_seconds)
	check(events.has(Day.DAY_OVER) and d.over, "the day is over")
	eq(d.update(1.0), [], "nothing happens after")
	# A red light at a signal tile, for one road through it.
	var p := Vector2i(-1, -1)
	for r in d.map.roads():
		if d.map.kind_at(r) == RoadMap.Kind.SIGNAL:
			p = r
			break
	check(p.x >= 0, "the map has a signal")
	var e := Day.new(_mirpur(), Balance.new(), 2)
	check(e.red_at(p, RoadMap.N) != e.red_at(p, RoadMap.E), "one road red, the other green")
	var red := RoadMap.N if e.red_at(p, RoadMap.N) else RoadMap.E
	e.driver.cell = RoadMap.step(p, RoadMap.opposite(red))
	e.driver.heading = red
	e.driver.moving = true
	e.driver.progress = 0.99
	e.speed_now = 1.0
	e.pedal = true
	var before := e.money
	var got := e.update(0.05)
	if e.driver.cell == p:
		check(got.has(Day.FINED), "fined for running the red")
		eq(e.money, before - 50, "50 taka")


# --- Week 4: energy and tea, the police, rain (§৪.১ বাধা, এনার্জি) ---------


func _tile(m: RoadMap, kind: int) -> Vector2i:
	for r in m.roads():
		if m.kind_at(r) == kind:
			return r
	return Vector2i(-1, -1)


func test_energy_runs_down_and_tea_brings_it_back() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 3)
	d.rain_at = -1.0
	eq(d.energy, 100.0, "full in the morning")
	var ev := []
	d.energy = 20.1
	d._entered(ev)
	near(d.energy, 19.85, "a quarter a tile", 1e-4)
	check(ev.has(Day.TIRED), "tired below 20")
	d.update(0.01)
	near(d.speed_factor, 0.7, "tired: 70% of the top speed")
	# Pull up at a tea stall, nobody else about.
	var tea := _tile(d.map, RoadMap.Kind.TEA)
	check(tea.x >= 0, "the map has a tea stall")
	d.waiting.clear()
	d.driver.cell = tea
	d.driver.progress = 0.0
	d.speed_now = 0.0
	var got := d.update(0.01)
	check(got.has(Day.TEA_NEAR) and d.at_tea, "tea on offer")
	var money := d.money
	check(d.drink_tea(), "a cup")
	eq(d.money, money - 20, "20 taka")
	near(d.energy, 59.85, "+40 energy", 1e-4)
	eq(d.teas, 1, "one cup")
	d.update(0.01)
	near(d.speed_factor, 1.0, "not tired any more")
	# Worn out: the day ends.
	d.energy = 0.1
	ev = []
	d._entered(ev)
	check(ev.has(Day.WORN_OUT), "worn out")
	check(d.update(0.01).has(Day.DAY_OVER) and d.over, "he goes home")


func test_battery_rickshaw_halves_the_energy_cost() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 3)
	d.rain_at = -1.0
	d.energy_factor = 0.5
	d._entered([])
	near(d.energy, 99.875, "an eighth a tile", 1e-4)


func test_the_police_stop_a_wrong_way_turn() -> void:
	var d := Day.new(small(), Balance.new(), 1)
	d.rain_at = -1.0
	d.driver.cell = p(3, 3)
	d.driver.heading = RoadMap.E
	d.driver.progress = 0.0
	d.driver.moving = true
	var got := d.swipe(Driver.BACK)
	check(got.has(Day.POLICE), "turning back up the one-way lane: police")
	eq(d.money, -50, "fined 50")
	eq(d.police_fines, 50, "counted as a police fine")
	d.pedal = true
	d.accel = 100.0
	for i in 40:
		d.update(0.1)
	eq(d.driver.cell, p(3, 3), "held for 5 seconds")
	eq(d.speed_now, 0.0, "standing")
	for i in 30:
		d.update(0.1)
	check(d.driver.cell != p(3, 3) or d.driver.progress > 0.0, "then free to go")
	# Straight back again: not fined twice for the same stretch.
	check(not d.swipe(Driver.BACK).has(Day.POLICE) or d.money == -50, "no second fine at once")


func test_rain_spreads_the_water_and_softens_bargains() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 4)
	# A dry road tile next to a flooded one.
	var beside := Vector2i(-1, -1)
	for r in d.map.roads():
		if d.map.kind_at(r) == RoadMap.Kind.FLOOD:
			continue
		for k in 4:
			if d.map.kind_at(RoadMap.step(r, k)) == RoadMap.Kind.FLOOD:
				beside = r
		if beside.x >= 0:
			break
	check(beside.x >= 0, "the map has a flooded tile")
	d.rain_at = -1.0
	d.update(0.01)
	check(not d.wet(beside), "dry before the rain")
	d.start_rain()
	var got := d.update(0.01)
	check(got.has(Day.RAIN_START) and d.raining, "it rains")
	check(d.wet(beside), "the water spreads")
	var before := d.energy
	d._entered([])
	near(before - d.energy, 0.4, "rain costs more energy", 1e-4)
	got = d.update(d.rain_seconds)
	check(got.has(Day.RAIN_END) and not d.raining, "and stops")
	# Some days rain, most do not.
	var wet_days := 0
	for s in 50:
		if Day.new(_mirpur(), Balance.new(), s).rain_at >= 0.0:
			wet_days += 1
	check(wet_days > 5 and wet_days < 40, "rain on some days (%d of 50)" % wet_days)


func test_the_year_in_dhaka() -> void:
	var cal = load("res://scripts/rules/calendar.gd").new()
	eq(cal.month_of("2026-07-10"), 7, "July")
	eq(cal.month_of("nonsense"), 0, "an unreadable date")
	check(cal.rain_chance(0.4, "2026-07-10") > 0.4, "the monsoon rains more")
	check(cal.rain_chance(0.4, "2026-12-10") < 0.4, "December hardly rains")
	eq(cal.rain_chance(0.4, ""), 0.4, "no date, the usual chance")
	eq(cal.festival("2027-04-14").get("id", ""), "boishakh", "Pohela Boishakh")
	eq(cal.festival("2026-12-16").get("id", ""), "bijoy", "Victory Day")
	check(cal.festival("2026-11-21").is_empty(), "an ordinary day")


func test_monsoon_days_rain_more_and_winter_mornings_are_foggy() -> void:
	var wet := 0
	var dry := 0
	var fog := 0
	for i in 40:
		if Day.new(_mirpur(), Balance.new(), 500 + i, "2026-07-20").rain_at >= 0.0:
			wet += 1
		if Day.new(_mirpur(), Balance.new(), 500 + i, "2026-12-20").rain_at >= 0.0:
			dry += 1
		var winter := Day.new(_mirpur(), Balance.new(), 500 + i, "2026-01-05")
		if winter.foggy:
			fog += 1
			eq(winter.fog(), 1.0, "thickest at dawn")
			winter.clock = winter.day_seconds * 0.5
			eq(winter.fog(), 0.0, "gone by midday")
			for late in ["night", "delivery"]:
				winter.clock = 0.0
				winter.hours_key = late
				eq(winter.fog(), 0.0, "no morning fog on the %s shift, which starts after dark or at dusk" % late)
	check(wet > dry + 15, "July rains more than December (%d to %d)" % [wet, dry])
	check(fog > 10, "some foggy January mornings (%d)" % fog)
	check(not Day.new(_mirpur(), Balance.new(), 3, "2026-07-20").foggy, "no fog in July")


func test_a_festival_adds_to_every_tip() -> void:
	var plain := Day.new(_mirpur(), Balance.new(), 5)
	var fest := Day.new(_mirpur(), Balance.new(), 5, "2026-04-14")
	eq(fest.festival.get("id", ""), "boishakh", "Pohela Boishakh")
	for d in [plain, fest]:
		var w: Dictionary = d.waiting[0]
		d.driver.cell = w.at
		d.driver.progress = 0.0
		d.update(0.01)
		d.accept()
		# Straight to the drop-off: the same ride on both days.
		d._deliver([])
	check(not plain.last_trip.is_empty() and not fest.last_trip.is_empty(), "both trips done")
	if not plain.last_trip.is_empty() and not fest.last_trip.is_empty():
		eq(int(fest.last_trip.tip) - int(plain.last_trip.tip), 20, "20 taka more")



func test_a_tap_keeps_it_pedalling_until_the_brake() -> void:
	var s := Shift.new(small(), 1.0, 0.5, 3, 1)
	s.cruise = true
	for i in 10:
		s.update(0.1)
	check(s.speed_now > 0.3, "cruising with no finger on the pedal")
	s.brake = true
	s.update(0.1)
	check(not s.cruise, "the brake ends the cruise")
	s.brake = false
	s.update(2.0)
	near(s.speed_now, 0.0, "then it rolls to a stop", 1e-3)


func test_the_next_turn_on_the_way() -> void:
	var s := Shift.new(small(), 2.0, 0.5, 3, 1)
	s.driver = Driver.new(s.map, 2.0, p(4, 3), RoadMap.N)
	s.destination = p(5, 1)
	eq(s.next_turn(), {"turn": Driver.RIGHT, "tiles": 2}, "right at the junction two tiles on")
	s.driver = Driver.new(s.map, 2.0, p(1, 1), RoadMap.E)
	s.destination = p(3, 1)
	eq(s.next_turn(), {"turn": -1, "tiles": 2}, "straight there")
	s.driver = Driver.new(s.map, 2.0, p(3, 1), RoadMap.E)
	s.destination = p(1, 1)
	eq(s.next_turn(), {"turn": Driver.BACK, "tiles": 0}, "behind: turn round")


func test_auto_off_hands_the_turns_back() -> void:
	var s := Shift.new(small(), 2.0, 0.5, 3, 1)
	s.driver = Driver.new(s.map, 2.0, p(4, 3), RoadMap.N)
	s.set_follow(true)
	s.driver.queued = Driver.LEFT
	s._auto_turn = true
	s.set_follow(false)
	check(not s.follow_route, "by hand now")
	eq(s.driver.queued, -1, "the turn auto asked for is dropped")
	s.driver.queued = Driver.RIGHT
	s.set_follow(false)
	eq(s.driver.queued, Driver.RIGHT, "a turn the player swiped is kept")


func test_easy_driving_takes_the_way_at_a_junction() -> void:
	var s := Shift.new(small(), 2.0, 0.5, 3, 1)
	s.driver = Driver.new(s.map, 2.0, p(4, 3), RoadMap.N)
	s.destination = p(5, 1)
	s.follow_route = true
	s.pedal = true
	s.accel = 100.0
	var got := []
	for i in 100:
		var e := s.update(0.05)
		if s.delivered > 0:
			break
		got.append_array(e)
	eq(s.delivered, 1, "got there with no swipe")
	check(not got.has(Driver.Event.WAITING), "never stopped to wait")


func test_easy_driving_goes_on_after_a_drop_off_at_a_junction() -> void:
	var s := Shift.new(small(), 2.0, 0.5, 3, 1)
	s.driver = Driver.new(s.map, 2.0, p(4, 3), RoadMap.N)
	# The drop-off is the T-junction itself: straight on is a wall.
	s.destination = p(4, 1)
	s.follow_route = true
	s.pedal = true
	s.accel = 100.0
	for i in 100:
		s.update(0.05)
		if s.delivered > 0:
			break
	eq(s.delivered, 1, "dropped off at the junction")
	var at := s.driver.cell
	for i in 60:
		s.update(0.05)
	check(s.driver.cell != at or s.delivered > 1, "drove on to the next place, not stuck waiting")


func test_easy_driving_rolls_on_with_nowhere_to_go() -> void:
	# The arrow points where it already is (just dropped someone, no one
	# waiting): at a junction it goes on by itself, not stand and wait.
	var m: RoadMap = RoadMap.parse("cross", PackedStringArray(["#######", "#H....#", "#.#.#.#", "#.....#", "#######"]))
	var s := Shift.new(m, 2.0, 0.5, 3, 1)
	s.driver = Driver.new(m, 2.0, p(1, 3), RoadMap.E)
	s.follow_route = true
	s.cruise = true
	s.accel = 100.0
	var cells := {}
	for i in 200:
		s.destination = s.driver.cell
		s.update(0.05)
		cells[s.driver.cell] = true
	check(cells.size() >= 4, "kept driving through junctions: %d tiles" % cells.size())


func test_easy_driving_turns_at_a_crossing_it_could_go_straight_through() -> void:
	var m: RoadMap = RoadMap.parse("cross", PackedStringArray(["#######", "#H....#", "#.#.#.#", "#.....#", "#######"]))
	var s := Shift.new(m, 2.0, 0.5, 3, 1)
	s.driver = Driver.new(m, 2.0, p(1, 3), RoadMap.E)
	# Up the middle street: a left turn at (3, 3), where straight on is open.
	s.destination = p(3, 1)
	s.follow_route = true
	s.pedal = true
	s.accel = 100.0
	var went_past := false
	for i in 120:
		s.update(0.05)
		if s.driver.cell == p(4, 3):
			went_past = true
		if s.delivered > 0:
			break
	check(not went_past, "did not go straight on past the turn")
	eq(s.delivered, 1, "got there")


func test_following_the_hints_delivers_a_passenger() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 5)
	var w: Dictionary = d.waiting[0]
	d.driver.cell = w.at
	d.driver.progress = 0.0
	d.update(0.01)
	d.accept()
	d.pedal = true
	d.accel = 100.0
	var i := 0
	while i < 6000 and d.trips == 0:
		var way := d.next_turn()
		if way.turn >= 0 and way.tiles <= 1:
			d.swipe(way.turn)
		d.update(0.05)
		i += 1
	eq(d.trips, 1, "the hints lead to the drop-off")
	eq(d.trip_times.size(), 1, "the trip's time is kept")
	var t: Dictionary = d.trip_times[0]
	check(float(t.riding) > 0.0, "time riding counted")
	eq(int(t.detours), 0, "no tile away from the drop-off")
	check(d.average_trip_seconds() > 0.0, "an average for the day")


func test_easy_driving_waits_at_a_red_light() -> void:
	var e := Day.new(_mirpur(), Balance.new(), 2)
	var p := Vector2i(-1, -1)
	for r in e.map.roads():
		if e.map.kind_at(r) == RoadMap.Kind.SIGNAL:
			p = r
			break
	var red := RoadMap.N if e.red_at(p, RoadMap.N) else RoadMap.E
	e.driver.cell = RoadMap.step(p, RoadMap.opposite(red))
	e.driver.heading = red
	e.driver.moving = true
	e.driver.progress = 0.7
	e.speed_now = 1.0
	e.pedal = true
	e.easy = true
	var fined := false
	for i in 10:
		if not e.red_at(p, red):
			break
		fined = fined or e.update(0.05).has(Day.FINED)
	check(not fined and e.driver.cell != p, "stood at the red light, no fine")


func test_easy_driving_stops_for_a_waiting_passenger() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 5)
	d.easy = true
	d.follow_route = true
	d.pedal = true
	var offered := false
	for i in 4000:
		d.update(0.05)
		if not d.offer_for.is_empty():
			offered = true
			break
	check(offered, "with the pedal held, the rickshaw stopped by a passenger and the fare was offered")
	for i in 40:
		d.update(0.05)
	check(not d.offer_for.is_empty(), "and it waits there while the fare is talked over")


func test_short_rides_in_the_first_days() -> void:
	eq(Day.trip_for_level(1), 5, "level 1")
	eq(Day.trip_for_level(3), 6, "level 3")
	eq(Day.trip_for_level(7), 8, "level 7")
	eq(Day.trip_for_level(40), 8, "never more than 8")
	var d := Day.new(_mirpur(), Balance.new(), 3, "", 5)
	for x in d.waiting:
		check(x.tiles >= 5, "at least 5 tiles")


func test_the_hood_in_the_rain() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 5)
	d.interactive = true
	var w: Dictionary = d.waiting[0]
	d.driver.cell = w.at
	d.driver.progress = 0.0
	d.update(0.01)
	d.accept()
	d.start_rain()
	var got := []
	for i in 5:
		got.append_array(d.update(0.05))
	eq(got.count(Day.HOOD), 1, "the hood is asked for once")
	d.raise_hood(1.0)
	check(d.hood_up, "up")
	check(d.riding.get("dry", false), "quick: the passenger stays dry")
	d.update(0.05)
	near(d.speed_factor, d.balance.n("rickshaw.hood_drag"), "a little slower under the hood", 1e-3)
	d.riding.erase("dry")
	d.raise_hood(0.1)
	eq(int(d.riding.flooded), 1, "slow: they got wet")


func test_without_the_hands_the_hood_goes_up_by_itself() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 5)
	d.start_rain()
	var got := d.update(0.05)
	check(got.has(Day.RAIN_START) and not got.has(Day.HOOD), "no asking")
	check(d.hood_up, "up by itself")


func test_eid_ramadan_and_the_morning_news() -> void:
	const Calendar = preload("res://scripts/rules/calendar.gd")
	var c := Calendar.new()
	eq(c.festival("2027-03-10").get("id", ""), "eid_fitr", "Eid ul-Fitr moves with the moon")
	eq(c.festival("2026-05-27").get("id", ""), "eid_adha", "Eid ul-Adha")
	check(c.ramadan("2027-02-20"), "Ramadan in February 2027")
	check(not c.ramadan("2027-03-10"), "over by Eid")
	eq(Calendar.next_day("2026-12-31"), "2027-01-01", "the next day, across a year")
	var keys := func(date: String) -> Array: return c.news(date).map(func(n): return n.key)
	check(keys.call("2026-12-15").has("news_festival_tomorrow"), "Victory Day is tomorrow")
	check(keys.call("2026-12-16").has("news_festival_today"), "Victory Day today")
	check(keys.call("2026-07-10").has("news_rain"), "the monsoon")
	check(keys.call("2027-02-20").has("news_ramadan"), "Ramadan")
	check(not c.news("2026-10-05").is_empty(), "always something to say")
	var d := Day.new(_mirpur(), Balance.new(), 3, "2027-02-20")
	check(d.ramadan, "the day knows it is Ramadan")


func test_the_hood_stays_up_after_the_rain_until_folded() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 3)
	d.interactive = true
	d.rain_at = 0.0
	d.rain_seconds = 5.0
	d.update(0.1)
	check(d.raining, "raining")
	d.raise_hood(1.0)
	d.update(6.0)
	check(not d.raining and d.hood_up, "the rain is over, the hood still up")
	d.update(0.1)
	near(d.speed_factor, Balance.new().n("rickshaw.hood_drag"), "and it slows him")
	d.lower_hood()
	d.update(0.1)
	near(d.speed_factor, 1.0, "folded: full speed")


func test_easy_driving_lower_fares_and_fines() -> void:
	var b := Balance.new()
	var hard := Day.new(_mirpur(), b, 7)
	var easy := Day.new(_mirpur(), b, 7)
	easy.easy = true
	easy.waiting.clear()
	easy._top_up()
	var fair_hard := 0
	var fair_easy := 0
	for w in hard.waiting:
		fair_hard += int(w.fair)
	for w in easy.waiting:
		fair_easy += int(w.fair)
	check(fair_easy < fair_hard, "fares a little lower (%d < %d)" % [fair_easy, fair_hard])
	near(easy._fine_share(), 0.5, "fines halved")
	near(hard._fine_share(), 1.0, "not when driving normally")


func test_the_paper_knows_tomorrows_rain() -> void:
	const Calendar = preload("res://scripts/rules/calendar.gd")
	var c := Calendar.new()
	var b := Balance.new()
	var usual := b.n("rickshaw.rain_chance_per_day")
	var said := 0
	var day := "2026-07-01"
	for i in 30:
		var tomorrow := Calendar.next_day(day)
		var keys: Array = c.news(day, usual).map(func(n): return n.key)
		var d := Day.new(_mirpur(), b, -1, tomorrow)
		eq(keys.has("news_rain_tomorrow"), d.rain_at >= 0.0, "%s: the paper is right about %s" % [day, tomorrow])
		if keys.has("news_rain_tomorrow"):
			said += 1
		day = tomorrow
	check(said > 0, "some rain in July")


func test_a_warning_before_he_tires() -> void:
	var d := Day.new(_mirpur(), Balance.new(), 5)
	d.energy = 36.0
	d.follow_route = true
	d.pedal = true
	d.accel = 100.0
	var got := []
	for i in 3000:
		got.append_array(d.update(0.05))
		if got.has(Day.TIRED):
			break
	check(got.has(Day.ENERGY_LOW), "a warning at 35")
	check(got.find(Day.ENERGY_LOW) < got.find(Day.TIRED), "before tiring at 20")
	eq(got.count(Day.ENERGY_LOW), 1, "once")


func test_a_quick_day_lets_the_last_trip_finish() -> void:
	Balance.quick = true
	var d := Day.new(_mirpur(), Balance.new(), 5)
	d.interactive = true
	eq(int(d.day_seconds), 60, "a quick day is a minute")
	var w: Dictionary = d.waiting[0]
	d.driver.cell = w.at
	d.driver.progress = 0.0
	d.update(0.01)
	d.accept()
	check(not d.riding.is_empty(), "a passenger aboard")
	d.clock = d.day_seconds
	d.update(0.05)
	check(not d.over, "the minute is up, but the passenger is taken first")
	d.clock = d.day_seconds + d.balance.plain("quick_day.last_trip_s")
	d.update(0.05)
	check(d.over, "not for ever")
	Balance.quick = false


## A quick day's minute holds a few rides and a few orders, driven with
## easy driving (nearer passengers, shorter rides, orders at once).
func test_a_quick_minute_holds_a_few_trips() -> void:
	Balance.quick = true
	var b := Balance.new()
	var d := Day.new(_mirpur(), b, 3, "", Day.trip_for_level(3))
	d.follow_route = true
	d.easy = true
	d.cruise = true
	var t := 0.0
	while not d.over and t < 200.0:
		d.room = 1.0
		d.update(0.1)
		t += 0.1
		if not d.offer_for.is_empty():
			d.accept()
	check(d.trips >= 2, "rides in a quick day (%d)" % d.trips)
	var map := _mirpur()
	var r := Day.new(map, b, 4, "", Day.trip_for_level(3))
	var orders = load("res://scripts/rules/delivery.gd").new(b, map, 4, [])
	r.start_delivery(orders)
	r.day_seconds = b.n("delivery.day_seconds")
	r.base_speed *= b.n("delivery.speed")
	r.follow_route = true
	r.easy = true
	r.cruise = true
	t = 0.0
	while not r.over and t < 200.0:
		r.room = 1.0
		r.update(0.1)
		t += 0.1
		if not orders.offer.is_empty() and orders.active.size() < 3:
			orders.accept()
			r._aim()
	check(orders.delivered >= 2, "orders in a quick day (%d)" % orders.delivered)
	Balance.quick = false


## Dhaka's real weather this morning, from Open-Meteo's answer.
func test_the_real_morning_fog() -> void:
	var W = load("res://scripts/ui/live_weather.gd")
	var hours := []
	for h in 24:
		hours.append("2026-12-01T%02d:00" % h)
	var clear := []
	var see := []
	for h in 24:
		clear.append(0)
		see.append(20000.0)
	eq(W.decide({"hourly": {"time": hours, "weather_code": clear, "visibility": see}}), 0, "a clear morning: no fog")
	var foggy := clear.duplicate()
	foggy[7] = 45
	eq(W.decide({"hourly": {"time": hours, "weather_code": foggy, "visibility": see}}), 1, "fog at seven")
	var low := see.duplicate()
	low[6] = 400.0
	eq(W.decide({"hourly": {"time": hours, "weather_code": clear, "visibility": low}}), 1, "can see only 400 m at six")
	var late := clear.duplicate()
	late[14] = 45
	eq(W.decide({"hourly": {"time": hours, "weather_code": late, "visibility": see}}), 0, "fog in the afternoon is not the morning's")
	eq(W.decide({}), -1, "no answer: cannot tell")
