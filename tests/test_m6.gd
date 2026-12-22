extends SceneTree
## Run: godot --headless --script res://tests/test_m6.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func one(h: Vector2i) -> Array[Vector2i]:
	return [h] as Array[Vector2i]


func _init() -> void:
	var w := World.new()
	w.load_types()
	w.fill(40, 40, World.T.GRASS)
	var e := Economy.new(w)
	var s := e.isle(0)

	# --- a tier-3 house needs a bathhouse in reach and poros AND copper tools to move up ---
	var house := w.add("house", one(Vector2i(2, 2)))
	house["tier"] = 3
	house["residents"] = e.max_residents(3)
	s.stock = {"wood": 10.0, "poros": 5.0, "bread": 50.0, "chitons": 50.0, "wine": 50.0, "oil": 50.0}
	e.tick(1.0)
	check(not e.upgrade(house) and house["tier"] == 3, "no bathhouse: house stays tier 3")
	w.add("bathhouse", w.footprint("bathhouse", Vector2i(4, 2), 0))
	w.add("gymnasium", w.footprint("gymnasium", Vector2i(2, 4), 0))
	for i in 120:  # supply fades in; the house is ready only once every need is met
		e.tick(1.0)
	s.stock["poros"] = 5.0
	house["residents"] = e.max_residents(3)
	e.tick(1.0)
	check(not e.upgrade(house) and house["tier"] == 3, "no tools: house stays tier 3")
	s.stock["tools"] = 5.0
	e.tick(1.0)
	e.upgrade(house)
	check(house["tier"] == 4, "with bathhouse and tools: house moves to tier 4")
	check(is_equal_approx(s.stock["tools"], 3.0), "upgrade took 2 tools, left %s" % s.stock["tools"])

	# --- tier 2 moves up only with clay pots and an agora in reach as well (user, 2026-12-22) ---
	check(not e.tiers[2]["needs"]["pottery"].get("optional", false) and not e.tiers[2]["needs"]["agora"].get("optional", false), "pottery and the agora are tier-2 needs")
	var far := w.add("house", one(Vector2i(20, 30)))
	far["tier"] = 2
	for g in ["fish", "olives", "bread", "chitons"]:
		s.stock[g] = 50.0
	s.stock["poros"] = 5.0
	for i in 120:  # supply builds up over two minutes (the house eats from the start, so it fades in)
		e.tick(1.0)
	far["residents"] = e.max_residents(2, false)
	e.tick(1.0)
	check(not e.upgrade(far) and far["tier"] == 2, "bread and chitons alone are not enough any more")
	s.stock["pottery"] = 50.0
	for i in 120:
		e.tick(1.0)
	far["residents"] = e.max_residents(2, false)
	e.tick(1.0)
	check(not e.upgrade(far) and far["tier"] == 2, "clay pots without an agora: still tier 2")
	var market := w.add("agora", w.footprint("agora", Vector2i(23, 30), 0))
	far["residents"] = e.max_residents(2, false)
	e.tick(1.0)
	e.upgrade(far)
	check(far["tier"] == 3, "with clay pots and an agora in reach: tier 3")
	w.remove_at(market["tiles"][0])
	var near := w.add("house", one(Vector2i(0, 1)))
	near["tier"] = 2
	w.add("agora", w.footprint("agora", Vector2i(1, 1), 0))
	check(e.need_met(near, "agora") == 1.0 and e.need_met(far, "agora") == 0.0, "agora reaches 6 hexes")
	check(e.need_met(far, "agora") == 0.0 and e.tiers[3]["needs"]["agora"]["optional"], "tier 3 keeps the agora as a bonus")
	var extra2 := 0.0
	for g in e.tiers[2]["needs"]:
		if e.tiers[2]["needs"][g].get("optional", false):
			extra2 += e.tiers[2]["needs"][g]["bonus"]
	check(e.max_residents(2) - e.max_residents(2, false) == extra2 and extra2 >= 2.0, "the optional needs (bakery, potter) add their residents on top")
	near["residents"] = 8.0
	var money := e._tick_isle(0, [near] as Array, 1.0)
	check(near["residents"] > 8.0, "agora lets a tier-2 house grow past 8")
	var paid: float = near["residents"] * e.tiers[2]["tax"]
	for g in e.tiers[2]["needs"]:
		paid += e.tiers[2]["needs"][g].get("tax", 0.0) * e.need_met(near, g)
	check(is_equal_approx(money, paid / 60.0) and paid >= near["residents"] * e.tiers[2]["tax"] + e.tiers[2]["needs"]["agora"]["tax"], "agora adds its gold on top of the goods, got %s" % money)

	if Economy.GODS_ON:
		# --- the gods woke up when the tier-3 house existed ---
		check(e.gods_awake, "gods awake once citizens live here")
		check(e.mood("demeter") == 0, "favour starts neutral")

		# --- a temple turns offerings into favour; without offerings favour decays ---
		var temple := w.add("temple", one(Vector2i(6, 6)))
		e.tick(1.0)
		check(temple["status"].begins_with("Not dedicated"), "undedicated temple says so")
		temple["god"] = "demeter"
		var before: float = e.favour["demeter"]
		for t in 20:
			e.tick(1.0)
		check(e.favour["demeter"] > before, "bread offering raised Demeter's favour")
		check(s.stock["bread"] < 50.0, "offering took bread")
		s.stock["bread"] = 0.0
		before = e.favour["demeter"]
		for t in 40:
			e.tick(1.0)
		check(e.favour["demeter"] < before, "without bread favour decays")
		check(temple["status"].begins_with("No bread"), "temple reports missing offering")

		# --- blessing and wrath change production speed and taxes ---
		e.favour["demeter"] = 80.0
		check(e.mult("harvest") == 1.25, "blessed harvest is 25% faster")
		e.favour["demeter"] = 5.0
		check(e.mult("harvest") == 0.5, "angry Demeter halves harvests")
		e.favour["athena"] = 80.0
		check(e.mult("city") == 1.2, "blessed Athena raises taxes 20%")
	else:  # parked: temples take nothing and favour changes nothing
		var temple := w.add("temple", one(Vector2i(6, 6)))
		temple["god"] = "demeter"
		for t in 30:
			e.tick(1.0)
		check(not e.gods_awake and e.problem(temple) == "", "gods stay asleep, the temple has no problem")
		check(temple.get("progress", 0.0) == 0.0, "no offerings taken")
		e.favour["demeter"] = 80.0
		check(e.mult("harvest") == 1.0 and e.mult("city") == 1.0, "favour changes no speed or tax")
	check(e.mult("") == 1.0, "buildings without a domain are unaffected")

	w.types["farm"]["area"]["tiles"] = 6  # whatever the sheet says
	var farm := w.add("farm", w.footprint("farm", Vector2i(8, 1), 0))
	for q in range(6, 12):
		w.add("wheatfield", one(Vector2i(q, 3)))
	s.have[1] = 99
	s.need[1] = 4
	farm["progress"] = 0.0
	e._produce(farm, s, 15.0)
	var cycle: float = w.types["farm"]["produce"]["cycle"]  # from gamerules.cfg
	check(is_equal_approx(farm["progress"], 15.0 / cycle * e.mult("harvest")), "Demeter's mood: 15 s of a %d s cycle at half speed, got %s" % [cycle, farm["progress"]])

	# --- rock and resources ---
	var g := World.new()
	g.load_types()
	g.generate(42, 277, 135)
	var near_rock := func(h: Vector2i) -> bool:
		return g.footprint("tinmine", h, 0).any(g.by_rock)
	var by_rock := []
	var flat := []
	for h: Vector2i in g.island:
		if g.check("house", h, 0) != "":
			continue
		if g.island[h] == 2 and near_rock.call(h):
			by_rock.append(h)
		if g.island[h] == 0 and not near_rock.call(h) and flat.size() < 5:
			flat.append(h)
	check(by_rock.size() > 0, "tin mine fits next to rock on Kythos")
	if by_rock:
		var spot: Dictionary = g.spots_for("tinmine", 2)[0]
		check(g.check("tinmine", spot["origin"], spot["rot"]) == "", "a tin mine fits on its spot")
		check(g.check("coppermine", by_rock[0], 0).ends_with("has no copper"), "no copper on Kythos")
	check(g.check("coppermine", flat[0], 0) == "Must be built next to rock or at the foot of a cliff", "mines need rock")

	# --- a bakery or a potter in reach: an optional +1 resident and +1 gold for each house (user, 2026-12-22) ---
	var w2 := World.new()
	w2.load_types()
	w2.fill(40, 40, World.T.GRASS)
	var e2 := Economy.new(w2)
	w2.add("bakery", w2.footprint("bakery", Vector2i(4, 4), 0))
	var reach: int = w2.types["bakery"]["reach"]
	var close := w2.add("house", w2.footprint("house", Vector2i(4, 8), 0))
	var away := w2.add("house", w2.footprint("house", Vector2i(10 + reach, 10 + reach), 0))
	for h in [close, away]:
		h["tier"] = 2
		h["residents"] = 5.0
	var buff: Dictionary = e2.tiers[2]["needs"]["bakery"]
	check(buff["optional"] and buff["service"], "the bakery buff is an optional service")
	check(e2.need_met(close, "bakery") == 1.0 and e2.need_met(away, "bakery") == 0.0, "only houses within %d tiles of the bakery get it" % reach)
	check(is_equal_approx(e2.house_tax(close) - e2.house_tax(away), buff["tax"]) and buff["tax"] == 1.0, "+1 gold a minute for the house in reach")
	check(buff["bonus"] == 1.0, "+1 resident")
	var s2 := e2.isle(0)
	s2.need[2] = 10  # nobody to work it
	check(e2.need_met(close, "bakery") == 0.0, "an unstaffed bakery gives nothing")
	s2.have[2] = 10
	w2.buildings.filter(func(o: Dictionary) -> bool: return o["type"] == "bakery")[0]["status"] = "Waiting for flour"
	check(e2.need_met(close, "bakery") == 0.0, "nor one without flour")
	w2.buildings.filter(func(o: Dictionary) -> bool: return o["type"] == "bakery")[0]["status"] = "Working"
	check(e2.need_met(close, "bakery") == 1.0, "a working one does")
	# in a tick the workshops are looked up once for all houses: it must come out the same as asking house by house
	var oven: Dictionary = w2.buildings.filter(func(o: Dictionary) -> bool: return o["type"] == "bakery")[0]
	for flour: float in [500.0, 0.0]:
		s2.stock["flour"] = flour
		oven["progress"] = 1.0 if flour == 0.0 else 0.0
		oven["held"] = {}
		close["residents"] = 20.0  # enough people for the bakery
		away["residents"] = 20.0
		e2.tick(1.0)
		var met := e2.need_met(close, "bakery")
		check(met == (1.0 if flour else 0.0), "flour %d: bakery %s" % [flour, met])
		check(is_equal_approx(s2.tax, e2.house_tax(close) + e2.house_tax(away)), "the tick takes what the houses' panels say: %s and %s" % [s2.tax, e2.house_tax(close) + e2.house_tax(away)])
	var gone := w2.remove_at(oven["tiles"][0])
	e2.tick(1.0)
	check(is_equal_approx(s2.tax, e2.house_tax(close) + e2.house_tax(away)) and e2.need_met(close, "bakery") == 0.0, "nor does a %s that is gone" % gone["type"])
	w2.add("bakery", gone["tiles"])["status"] = "Working"
	s2.supply[2] = {}
	s2.need = {2: 10}
	s2.have = {2: 10}

	# --- the bonuses never stand in for a need: no agora, no moving up, however full the house (review, 2026-12-22) ---
	w2.add("potter", w2.footprint("potter", Vector2i(8, 4), 0))
	s2.supply[2] = {}
	for need in e2.tiers[2]["needs"]:
		if not e2.tiers[2]["needs"][need].get("service", false):
			s2.supply[2][need] = 1.0
	close["residents"] = e2.max_residents(2, false)
	e2._house_tick(close, 1.0, 1.0)
	check(close["residents"] >= e2.max_residents(2, false) - 0.01 and not close["ready"], "bakery and potter make up the agora's resident, but the house isn't ready without it")
	w2.add("agora", w2.footprint("agora", Vector2i(4, 11), 0))
	e2._house_tick(close, 1.0, 1.0)
	check(close["ready"], "with the agora it is")
	for t in [2, 3, 4, 5]:
		check(e2.tiers[t]["needs"].has("bakery") and e2.tiers[t]["needs"].has("potter"), "tier %d houses like a bakery and a potter nearby" % t)
	check(not e2.tiers[1]["needs"].has("bakery"), "tier 1 doesn't")

	print("tests: %d failure(s)" % failures)
	quit(failures)
