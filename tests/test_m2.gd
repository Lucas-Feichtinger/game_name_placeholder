extends SceneTree
## Run: godot --headless --script res://tests/test_m2.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


## Offset column c in row r -> axial hex.
func at(c: int, r: int) -> Vector2i:
	return Vector2i(c, r)


## A workshop makes what the panels show (out / cycle x 60 x speed), and saves nothing up while it waits.
func _rate() -> void:
	var w := World.new()
	w.load_types()
	w.fill(12, 12, World.T.GRASS)
	var e := Economy.new(w)
	var s := e.isle(0)
	var mill := w.place("mill", at(4, 4), 0)
	var p: Dictionary = w.types["mill"]["produce"]
	p["cycle"] = 15.0  # its own numbers, whatever the rules sheet says
	p["in"] = {"grain": 1}
	p["out"] = {"flour": 1}
	var tier := e.worker_tier(w.types["mill"], 0)
	for crew: int in [100, 70, 45]:  # percent
		s.need = {tier: 100}
		s.have = {tier: crew}
		s.stock["grain"] = 9999.0
		mill["progress"] = 0.0
		var made := 0.0
		for t in 3600:
			e._produce(mill, s, 1.0)
			made += mill["held"].get("flour", 0.0) if mill.has("held") else 0.0
			mill["held"] = {}
		var shown: float = p["out"]["flour"] / p["cycle"] * 3600.0 * e.speed(mill)
		check(absf(made - shown) <= 1.0, "with %d%% of its people a mill makes %.0f an hour, as shown (%.0f)" % [crew, shown, made])
	# waiting for grain, for a carrier or for people: afterwards one round is ready, no more
	for wait in ["grain", "carrier", "people"]:
		s.have = {tier: 70}
		s.stock["grain"] = 0.0 if wait == "grain" else 9999.0
		mill["held"] = {"flour": Economy.HOLD} if wait == "carrier" else {}
		if wait == "people":
			s.have = {tier: 0}
			mill["progress"] = 0.5
		for t in 600:
			e._produce(mill, s, 1.0)
		check(mill["progress"] == (0.5 if wait == "people" else 1.0), "waiting for %s it stands at %s" % [wait, mill["progress"]])
		s.stock["grain"] = 9999.0
		s.have = {tier: 100}
		mill["held"] = {}
		for t in 14:
			e._produce(mill, s, 1.0)
		check(mill["held"].get("flour", 0.0) == 1.0, "after waiting for %s: one sack in the next 14 seconds, got %s" % [wait, mill["held"]])


## An island whose last building is gone pays, costs and houses nothing any more.
func _last_building() -> void:
	var w := World.new()
	w.load_types()
	w.fill(12, 12, World.T.GRASS)
	var e := Economy.new(w)
	var s := e.isle(0)
	w.place("house", at(4, 4), 0)
	w.place("mill", at(8, 4), 0)
	for t in 5:
		e.tick(1.0)
	check(s.tax > 0.0 and s.upkeep > 0.0 and s.have and s.need, "a house and a mill have figures")
	w.remove_at(at(4, 4))
	w.remove_at(at(8, 4))
	e.tick(1.0)
	check(s.tax == 0.0 and s.upkeep == 0.0 and s.have.is_empty() and s.need.is_empty() and e.income == 0.0,
		"without a building they are all zero: tax %s, upkeep %s, people %s, jobs %s, income %s" % [s.tax, s.upkeep, s.have, s.need, e.income])


func _init() -> void:
	# a grass map with a strip of shallow water in column 0 and a road along row 5
	var w := World.new()
	w.load_types()
	w.fill(12, 12, World.T.GRASS)
	for r in 12:
		w.terrain[at(0, r)] = World.T.SHALLOW
	for c in range(1, 9):
		w.place("road", at(c, 11), 0)
	var e := Economy.new(w)
	var s := e.isle(0)

	# location rules
	var spot := w.snap("fishery", at(1, 3), false)
	check(spot.size() == 2 and w.check("fishery", spot[0], spot[1]) == "", "fishery snaps to the coast")
	if spot:
		var wet := w.footprint("fishery", spot[0], spot[1]).filter(func(h): return w.terrain[h] == World.T.SHALLOW)
		check(wet.size() == 2, "two of its hexes on the water, two on land")
		check(w.terrain[w.hub({"tiles": w.footprint("fishery", spot[0], spot[1])})] == World.T.GRASS, "its hub is on land")
	check(w.check("fishery", at(6, 3), 0) == "Must stand half on the shore, half on the water", "fishery needs coast")

	# costs
	e.gold = 10
	check(e.cost_problem("fishery", 0) == "Not enough gold", "too poor for a fishery")
	e.gold = 2000
	var wood: float = s.stock["wood"]
	e.pay("fishery", 0)
	var price: Dictionary = w.types["fishery"]["cost"]  # from gamerules.cfg, so tweaking it never breaks this test
	check(e.gold == 2000 - price["gold"] and s.stock["wood"] == wood - price["wood"], "paying takes gold and wood")
	e.gold = -50.0
	check(e.cost_problem_of({"wood": 1}, 0) == "" and e.cost_problem_of({}, 0) == "" and e.cost_problem_of({"gold": 0}, 0) == "", "in debt one can still build what costs no gold")
	check(e.cost_problem_of({"gold": 1}, 0) == "Not enough gold", "but nothing that costs some")
	check(e.cost_problem_of({"wood": 9999}, 0) == "Not enough wood on this island", "and goods are still needed")
	e.gold = 2000 - price["gold"]

	var fishery := w.place("fishery", spot[0], spot[1])
	var house := w.place("house", at(5, 6), 0)
	var upgraded := []
	e.house_upgraded.connect(func(b): upgraded.append(b))

	# without fish a tier-1 house only holds its base residents
	for t in 10:
		e.tick(1.0)
	check(is_equal_approx(house["residents"], 2.0), "house fills to base 2, got %s" % house["residents"])
	check(e.staffing(0, 1) < 1.0, "fishery is short of workers (2 of 3)")
	check(fishery["status"].begins_with("Short of workers"), "fishery status shows worker shortage")

	# fish alone is not enough: tier 1 also wants olives and a temple nearby
	for t in 120:
		e.tick(1.0)
	check(house.get("tier", 1) == 1, "fish alone: no upgrade")
	check(e.need_met(house, "temple") == 0.0, "no temple in reach")
	w.place("temple", at(4, 8), 0)
	s.stock["olives"] = 20.0
	s.stock["fish"] = 20.0  # carried in from the fishery (no carriers in this test, see test_logistics)
	for t in 120:  # supply settles over about a minute and a half
		e.tick(1.0)
	check(house.get("tier", 1) == 1 and house["ready"], "fish, olives and temple: ready, but waits for the player")
	fishery["status"] = "Short of workers (50%)"
	check(e.problem(fishery) == "Short of workers (50%)", "a worker shortage is a problem to show")
	fishery["status"] = "Working"
	check(e.problem(fishery) == "", "a working workplace has none")
	s.stock["wood"] = 0.0
	check(e.upgrade_problem(house) == "Not enough wood on this island" and not e.upgrade(house), "upgrading pays its cost")
	s.stock["wood"] = 10.0
	check(e.upgrade(house) and house["tier"] == 2 and s.stock["wood"] == 10.0 - e.tiers[1]["upgrade"]["wood"], "upgraded to tier 2 by hand")
	check(upgraded.size() == 1, "upgrade signal fired once")
	check(e.upgrade_problem(house).begins_with("Needs") or e.upgrade_problem(house) == "Still filling up with residents", "a fresh tier-2 house isn't ready")

	# a workplace keeps what it makes until a carrier comes; full, it stops
	fishery["held"] = {"fish": Economy.HOLD}
	fishery["progress"] = 1.0
	s.have[1] = 99
	e._produce(fishery, s, 1.0)
	check(fishery["status"] == "No harbour or warehouse in reach", "full fishery with no depot says so")
	check(fishery["held"]["fish"] == Economy.HOLD and fishery["progress"] == 1.0, "and stops")

	# chain input: a mill without grain waits
	var mill := w.place("mill", at(9, 2), 0)
	mill["progress"] = 1.0
	e._produce(mill, s, 1.0)
	check(mill["status"] == "Waiting for grain", "mill waits for grain")

	_rate()
	_last_building()

	print("tests: %d failure(s)" % failures)
	quit(failures)
