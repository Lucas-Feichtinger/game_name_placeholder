extends SceneTree
## The production screen's numbers come from the buildings: steady, and moved by staffing and the gods' favour.
## Workplaces keep up to HOLD of their goods until a carrier comes.

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL: " + what)


func _init() -> void:
	var w := World.new()
	w.load_types()
	w.fill(40, 40, World.T.GRASS)
	var e := Economy.new(w)
	var s := e.isle(0)
	for k in 8:
		var h := w.add("house", w.footprint("house", Vector2i(4 + (k % 4) * 4, 4 + (k / 4) * 5), 0))
		h["residents"] = 5.0
	var fishery := w.add("fishery", w.footprint("fishery", Vector2i(10, 22), 0))
	s.stock["fish"] = 20.0
	var p: Dictionary = w.types["fishery"]["produce"]
	var full: float = p["out"]["fish"] / p["cycle"] * 60.0

	var seen := []
	for t in 120:
		e.tick(1.0)
		if t >= 60:
			seen.append(ProductionScreen.ledger(e, w, 0)["fish"]["made"])
	var r: Dictionary = ProductionScreen.ledger(e, w, 0)["fish"]
	print("fish: produced %.2f, houses %.2f, net %+.2f, held %s" % [r["made"], r["houses"], r["net"], fishery.get("held", {})])
	check(seen.min() == seen.max(), "produced holds steady from second to second")
	check(is_equal_approx(r["made"], full * e.mult("sea")), "a staffed fishery produces its full rate, with the god's favour")
	var homes := w.buildings.filter(func(b): return w.is_house(b["type"])).size()
	check(is_equal_approx(r["houses"], homes * e.tiers[1]["needs"]["fish"]["per_min"]), "each house eats per_house, however many live in it")
	check(is_equal_approx(r["net"], r["made"] - r["houses"]), "net is produced minus consumed")
	check(r["makers"].size() == 1, "one workshop")

	# no carrier: the catch waits at the fishery, at most HOLD, then the fishery stalls
	check(fishery["held"]["fish"] <= Economy.HOLD and fishery["held"]["fish"] >= Economy.HOLD - p["out"]["fish"], "the fishery holds up to %d fish (%.0f)" % [Economy.HOLD, fishery["held"]["fish"]])
	check(fishery["status"].begins_with("Waiting") or fishery["status"].begins_with("No harbour"), "and then waits (%s)" % fishery["status"])
	check(ProductionScreen.ledger(e, w, 0)["fish"]["stalled"] == 1, "the screen counts it as stalled")

	# fewer workers: the rate drops at once
	for b in w.buildings:
		if w.is_house(b["type"]):
			b["residents"] = 0.0
	e.tick(1.0)
	check(ProductionScreen.ledger(e, w, 0)["fish"]["made"] < full * 0.5, "an unstaffed fishery produces less")

	# the groups: what a tier wants or buildings cost, then all that goes into it
	var all: Array = load("res://scripts/main.gd").get_script_constant_map()["GOODS"]
	var got := ProductionScreen.goods_of(e, w, "west", ProductionScreen.MATERIALS, all)
	var want: Array = got[0].duplicate()
	want.sort()
	check(want == ["diagrammata", "poros", "tools", "wood"], "materials: wood, poros, tools, diagrammata: %s" % [got[0]])
	check("limestone" in got[1] and "parchment" in got[1] and "hides" in got[1] and "wood" not in got[1], "and what goes into them: %s" % [got[1]])
	got = ProductionScreen.goods_of(e, w, "west", 2, all)
	check("bread" in got[0] and "agora" not in got[0] and "flour" in got[1] and "grain" in got[1], "tier II: bread, with its flour and grain: %s" % [got])
	for t in e.tiers:
		got = ProductionScreen.goods_of(e, w, "east" if t > 10 else "west", t % 10, all)
		check(got[0].size() > 0, "tier %d has goods" % t)
	print("tests: %d failure(s)" % fails)
	quit(fails)
