extends SceneTree
## Run: godot --headless --script res://tests/test_balance.gd   (exit code = number of failures)
## Keeps the economy's numbers honest: a well-supplied town of a tier makes money (the surplus pays for building), a bare one much less,
## and prints how many houses one producer of each good serves (the ratios the player plans with).

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


## Puts a building on the first free spot scanning from `from`; returns it.
func put(w: World, id: String, from: Vector2i) -> Dictionary:
	for d in 30:
		for h in Tile.within(from, d):
			if Tile.distance(h, from) != d:
				continue
			var tiles := w.footprint(id, h, 0)
			if tiles.all(func(t): return w.terrain.has(t) and not w.occupant.has(t)):
				return w.add(id, tiles)
	return {}


## Net gold per minute of a town after it settles, its upkeep and its people. `houses` maps tier -> count,
## `make` maps building -> count; area producers get their fields. Goods go straight to storage (instant carriers).
func town(houses: Dictionary, make: Dictionary, temple := true) -> Array:
	var w := World.new()
	w.load_types()
	w.fill(90, 90, World.T.GRASS)
	var e := Economy.new(w)
	var s := e.isle(0)
	var mid := Vector2i(20, 70)
	var quarter := {1: mid, 2: mid + Vector2i(0, 12), 3: mid + Vector2i(18, -14)}  # each tier its own part of town
	var list: Array[Dictionary] = []
	for tier in houses:
		for k in houses[tier]:
			var h := put(w, "house", quarter[tier])
			h["tier"] = tier
			list.append(h)
	if temple:
		list.append(put(w, "temple", mid))
	var spot := 0
	for id in make:
		if not w.types[id].has("produce"):  # a service (bathhouse, gymnasium): among the houses that need it
			for k in make[id]:
				list.append(put(w, id, quarter[3 if houses.has(3) else 1] + Vector2i(k * 4, 0)))
			continue
		for k in make[id]:
			spot += 1
			var b := put(w, id, Vector2i(4 + (spot % 9) * 9, 4 + (spot / 9) * 9))  # a grid of spots over the 90 x 90 map
			if b.is_empty():
				check(false, "no room for %s #%d" % [id, k + 1])
				continue
			list.append(b)
			var area: Dictionary = w.types[id].get("area", {})
			if area and area["module"] != "trees":
				for n in area["tiles"]:
					put(w, area["module"], w.hub(b))
	list.append(put(w, "lumberjack", mid + Vector2i(30, 0)))
	list.append(put(w, "storehouse", mid + Vector2i(6, 6)))
	var upkeep: float = w.types["warehouse"]["upkeep"]  # the harbour every island has
	for b in list:
		upkeep += w.types[b["type"]].get("upkeep", 0)
	var before := 0.0
	for b in list:
		assert(not b.is_empty(), "every building found room")
	for t in 900:
		e.tick(1.0)
		for b in w.buildings:  # carriers, instantly
			for g in b.get("held", {}):
				s.stock[g] = s.stock.get(g, 0.0) + b["held"][g]
				b["held"][g] = 0.0
		if t == 839:
			before = e.gold
	var net: float = e.gold - before - w.types["warehouse"]["upkeep"]  # per minute, harbour included
	var people := 0.0
	for b in w.buildings:
		if w.is_house(b["type"]):
			people += b["residents"]
	print("    people by tier %s, jobs %s, fish stock %.0f" % [s.have, s.need, s.stock.get("fish", 0.0)])
	return [net, upkeep, people]


func _init() -> void:
	var w := World.new()
	w.load_types()
	var e := Economy.new(w)

	# the ratios: how many full houses one producer keeps supplied
	for t in e.tiers:
		for g in e.tiers[t]["needs"]:
			var n: Dictionary = e.tiers[t]["needs"][g]
			if n.get("service", false):
				continue
			for id in w.types:
				var p: Dictionary = w.types[id].get("produce", {})
				if p.get("out", {}).has(g):
					var per_min: float = 60.0 / p["cycle"] * p["out"][g]
					print("tier %d  %-8s 1 %-12s per %4.1f houses" % [t, g, id, per_min / n["per_min"]])

	# tier 1: 30 houses with a fishery and 2 olive groves, a temple, a lumberjack, a warehouse
	var t1 := {1: 30}
	var full := town(t1, {"fishery": 1, "olivegrove": 2})
	print("tier 1 full town: net %+.1f gold/min on %.0f upkeep, %d people" % full)
	check(full[0] > 0.0, "a well-supplied tier-1 town makes money")
	check(absf(full[2] - 150.0) < 3.0, "30 full houses hold about 150 people (%d)" % full[2])
	var bare := town(t1, {}, false)
	print("tier 1 bare town:  net %+.1f gold/min, %d people" % [bare[0], bare[2]])
	check(bare[0] < full[0] * 0.6, "supplying the houses pays clearly better than leaving them bare")
	var over := town(t1, {"fishery": 3, "olivegrove": 2})
	print("tier 1 with 2 fisheries too many: net %+.1f gold/min" % over[0])
	check(over[0] < full[0], "producers beyond the need cost more than they bring")
	var under := town(t1, {"olivegrove": 2})
	print("tier 1 without its fishery: net %+.1f gold/min" % under[0])
	check(under[0] < full[0], "too few producers leave gold on the table")

	# tier 2: 24 villas and the 20 tier-1 houses whose people work the fisheries, groves, farms and flax fields.
	# One bread chain is 2 farms, a mill and a bakery
	var t2 := {1: 20, 2: 24}
	var chains := {"fishery": 3, "olivegrove": 3, "farm": 2, "mill": 1, "bakery": 1, "flax": 1, "weaver": 1, "tailor": 1}
	var full2 := town(t2, chains)
	print("tier 2 full town: net %+.1f gold/min on %.0f upkeep, %d people" % full2)
	check(full2[0] > 0.0, "a well-supplied tier-2 town makes money")
	check(absf(full2[2] - (20 * 5 + 24 * 10.0)) < 6.0, "20 full tier-1 houses and 24 full villas: %d people" % full2[2])
	var less := chains.duplicate()
	for id in ["farm", "mill", "bakery"]:
		less.erase(id)
	var under2 := town(t2, less)
	print("tier 2 without bread: net %+.1f gold/min" % under2[0])
	check(under2[0] < full2[0], "too little bread leaves gold on the table")
	var more := chains.duplicate()
	for id in ["flax", "weaver", "tailor"]:
		more[id] = 2
	var over2 := town(t2, more)
	print("tier 2 with a chiton chain too many: net %+.1f gold/min" % over2[0])
	check(over2[0] < full2[0], "an extra chiton chain costs more than it brings")

	# tier 3: 24 citizens' houses (13 people each) on top of 30 villas and 50 tier-1 houses who staff the workshops.
	# Citizens: bread and chitons 1 chain per 8 houses, wine and oil 1 per 6; the villas share a chain more of each
	var t3 := {1: 50, 2: 30, 3: 24}
	var chains3 := {"fishery": 4, "olivegrove": 8, "farm": 8, "mill": 4, "bakery": 4, "flax": 4, "weaver": 4, "tailor": 4,
		"vineyard": 4, "winepress": 4, "olivepress": 4, "bathhouse": 1, "gymnasium": 1}
	var full3 := town(t3, chains3)
	print("tier 3 full town: net %+.1f gold/min on %.0f upkeep, %d people" % full3)
	check(full3[0] > 0.0, "a well-supplied tier-3 town makes money")
	check(absf(full3[2] - (50 * 5 + 30 * 10 + 24 * 13.0)) < 10.0, "every house full: %d people" % full3[2])
	var dry := chains3.duplicate()
	dry["winepress"] = 2
	dry["vineyard"] = 2
	var under3 := town(t3, dry)
	print("tier 3 with half the wine: net %+.1f gold/min" % under3[0])
	check(under3[0] < full3[0], "too little wine leaves gold on the table")

	print("tests: %d failure(s)" % failures)
	quit(failures)
