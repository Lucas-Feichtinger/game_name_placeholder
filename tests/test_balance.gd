extends SceneTree
## Run: godot --headless --script res://tests/test_balance.gd   (exit code = number of failures)
## Keeps the economy's numbers honest: a well-supplied town of a tier makes money (the surplus pays for building), a bare one much less,
## and prints how many houses one producer of each good serves (the ratios the player plans with).

const SHIPPED := ["clay", "copper", "wine", "oil"]  # what the Jade isles get from the Greek islands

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
## In the east the tiers are 11 to 13, and what only the Greek islands make comes by ship.
func town(houses: Dictionary, make: Dictionary, temple := true, east := false) -> Array:
	var w := World.new()
	w.load_types()
	w.fill(90, 90, World.T.GRASS, "east" if east else "west")
	var e := Economy.new(w)
	var s := e.isle(0)
	var mid := Vector2i(20, 70)
	var quarter := {1: mid, 2: mid + Vector2i(0, 12), 3: mid + Vector2i(18, -14)}
	quarter.merge({11: quarter[1], 12: quarter[2], 13: quarter[3]})  # each tier its own part of town
	var list: Array[Dictionary] = []
	for tier in houses:
		for k in houses[tier]:
			var h := put(w, "jadehouse" if east else "house", quarter[tier])
			h["tier"] = tier
			list.append(h)
	if temple and not east:
		list.append(put(w, "temple", mid))
	var spot := 0
	for id in make:
		if not w.types[id].has("produce"):  # a service (bathhouse, gymnasium): among the houses that need it
			var home := 0  # among the houses of the lowest tier that can't do without it
			for t in houses:
				var n: Dictionary = e.tiers[t]["needs"].get(id, {})
				if n.get("service", false) and not n.get("optional", false) and (home == 0 or t < home):
					home = t
			for k in make[id]:
				list.append(put(w, id, quarter[home if home else houses.keys().max()] + Vector2i(k * 4, 0)))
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
	if not east:
		list.append(put(w, "lumberjack", mid + Vector2i(30, 0)))
	list.append(put(w, "storehouse", mid + Vector2i(6, 6)))
	var upkeep: float = w.types["warehouse"]["upkeep"]  # the harbour every island has
	for b in list:
		upkeep += w.types[b["type"]].get("upkeep", 0)
	var before := 0.0
	for b in list:
		assert(not b.is_empty(), "every building found room")
	for t in 900:
		if east:
			for g in SHIPPED:
				s.stock[g] = 50.0
		e.tick(1.0)
		for b in w.buildings:  # carriers, instantly
			for g in b.get("held", {}):
				s.stock[g] = s.stock.get(g, 0.0) + b["held"][g]
				b["held"][g] = 0.0
		if t == 839:
			before = e.gold
	var net: float = e.gold - before - w.types["warehouse"]["upkeep"]  # per minute, harbour included
	var people := 0.0
	var room := 0.0  # what the houses hold when every need is met, counting the optional ones each actually gets
	for b in w.buildings:
		if w.is_house(b["type"]):
			people += b["residents"]
			var t: int = b["tier"]
			room += e.max_residents(t, false)
			for g in e.tiers[t]["needs"]:
				var n: Dictionary = e.tiers[t]["needs"][g]
				if n.get("optional", false):
					room += n["bonus"] * e.need_met(b, g)
	print("    people by tier %s, jobs %s, fish stock %.0f" % [s.have, s.need, s.stock.get("fish", 0.0)])
	return [net, upkeep, people, room]


## A town sized from the rules sheet, so edits to the sheet don't break the test: `top_houses` houses of tier `top`,
## enough producers (and their suppliers) for every good the houses need, its services, and enough lower-tier houses
## to staff every workplace. Optional needs (pottery, agora, statues) are left out. Returns [houses, make].
func sized(top: int, top_houses: int) -> Array:
	var region := "east" if top > 10 else "west"
	var w := World.new()
	w.load_types()
	var e := Economy.new(w)
	var maker := {}  # good -> the building that makes it there
	for id in w.types:
		var p: Dictionary = w.types[id].get("produce", {})
		if w.types[id].get("region", "west") not in ["any", region]:
			continue
		for g in p.get("out", {}):
			if not maker.has(g):
				maker[g] = id
	var houses := {top: top_houses}
	var make := {}
	for round in 8:
		var want := {}  # good -> units a minute
		make = {}
		for t in houses:
			for g in e.tiers[t]["needs"]:
				var n: Dictionary = e.tiers[t]["needs"][g]
				if n.get("optional", false):
					continue
				if n.get("service", false):
					if g != "temple":  # town() always builds the temple
						make[g] = 1
					continue
				want[g] = want.get(g, 0.0) + houses[t] * n["per_min"] * 1.1  # 10% headroom: a well-supplied town, not one on the edge
		var exact := {}  # building -> how many are needed, not yet rounded
		var todo: Array = want.keys()
		while todo:
			var g: String = todo.pop_front()
			if not maker.has(g) or want[g] <= 0.0:
				continue
			var id: String = maker[g]
			var p: Dictionary = w.types[id]["produce"]
			var n: float = want[g] / (60.0 / p["cycle"] * p["out"][g])
			exact[id] = exact.get(id, 0.0) + n
			want[g] = 0.0
			for i in p.get("in", {}):
				want[i] = want.get(i, 0.0) + n * 60.0 / p["cycle"] * p["in"][i]
				todo.append(i)
		for id in exact:
			make[id] = ceili(exact[id] - 0.001)
		var jobs := {}
		var staffed: Array = make.keys() + (["lumberjack"] if region == "west" else [])  # town() adds a lumberjack
		for id in staffed:
			var wk: Dictionary = w.types[id].get("workers", {})
			if not wk.is_empty():
				var wt := int(wk["tier"]) if region == "west" else int(wk.get("tier_east", wk["tier"])) + 10
				jobs[wt] = jobs.get(wt, 0) + int(wk["count"]) * (1 if id == "lumberjack" else make[id])
		var changed := false
		for wt in jobs:
			var need := ceili(jobs[wt] / e.max_residents(wt, false) - 0.001)
			if need > houses.get(wt, 0):
				houses[wt] = need
				changed = true
		if not changed:
			break
	return [houses, make]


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
	print("tier 1 full town: net %+.1f gold/min on %.0f upkeep, %d people" % full.slice(0, 3))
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

	# tier 2: 24 villas, sized from the rules sheet (see `sized`): producers for every need, tier-1 houses to staff them
	var plan2 := sized(2, 24)
	var t2: Dictionary = plan2[0]
	var chains: Dictionary = plan2[1]
	print("tier 2 town: houses %s, buildings %s" % [t2, chains])
	var full2 := town(t2, chains)
	print("tier 2 full town: net %+.1f gold/min on %.0f upkeep, %d people" % full2.slice(0, 3))
	check(full2[0] > 0.0, "a well-supplied tier-2 town makes money")
	var want2: float = full2[3]
	check(absf(full2[2] - want2) < want2 * 0.02, "every house of the tier-2 town full: %d people of %d" % [full2[2], want2])
	var less := chains.duplicate()
	for id in ["farm", "mill", "bakery"]:
		less.erase(id)
	var under2 := town(t2, less)
	print("tier 2 without bread: net %+.1f gold/min" % under2[0])
	check(under2[0] < full2[0], "too little bread leaves gold on the table")
	var more := chains.duplicate()
	for id in ["flax", "weaver", "tailor"]:
		more[id] = more.get(id, 0) + 1
	var over2 := town(t2, more)
	print("tier 2 with a chiton chain too many: net %+.1f gold/min" % over2[0])
	check(over2[0] < full2[0], "an extra chiton chain costs more than it brings")

	# tier 3: 24 citizens' houses, sized the same way (villas and tier-1 houses staff the workshops)
	var plan3 := sized(3, 24)
	var t3: Dictionary = plan3[0]
	var chains3: Dictionary = plan3[1]
	print("tier 3 town: houses %s, buildings %s" % [t3, chains3])
	var full3 := town(t3, chains3)
	print("tier 3 full town: net %+.1f gold/min on %.0f upkeep, %d people" % full3.slice(0, 3))
	check(full3[0] > 0.0, "a well-supplied tier-3 town makes money")
	var want3: float = full3[3]
	check(absf(full3[2] - want3) < want3 * 0.02, "every house of the tier-3 town full: %d people of %d" % [full3[2], want3])
	var dry := chains3.duplicate()
	for id in ["vineyard", "winepress"]:  # one wine chain fewer
		dry[id] = dry.get(id, 0) - 1
		if dry[id] <= 0:
			dry.erase(id)
	var under3 := town(t3, dry)
	print("tier 3 with a wine chain fewer: net %+.1f gold/min" % under3[0])
	check(under3[0] < full3[0], "too little wine leaves gold on the table")

	# the Jade isles: the town that lives off rice, salt and incense, then artisans, then nobles
	var j1 := {11: 34}
	var j1_make := {"paddy": 3, "saltworks": 2, "incensegarden": 1, "incensemaker": 1, "bamboo": 1, "bambooworks": 1}
	var jade1 := town(j1, j1_make, false, true)
	print("Jade isles, tier 1 full town: net %+.1f gold/min on %.0f upkeep, %d people" % jade1.slice(0, 3))
	check(jade1[0] > 0.0, "a well-supplied town of rice farmers makes money")
	check(absf(jade1[2] - 306.0) < 5.0, "34 full houses hold about 306 rice farmers (%d)" % jade1[2])
	var no_salt := j1_make.duplicate()
	no_salt.erase("saltworks")
	var saltless := town(j1, no_salt, false, true)
	print("Jade isles, tier 1 without salt: net %+.1f gold/min" % saltless[0])
	check(saltless[0] < jade1[0], "too little salt leaves gold on the table")
	var spare := j1_make.duplicate()
	spare["paddy"] += 2
	var ricey := town(j1, spare, false, true)
	print("Jade isles, tier 1 with 2 paddies too many: net %+.1f gold/min" % ricey[0])
	check(ricey[0] < jade1[0], "paddies beyond the need cost more than they bring")
	for top: int in [12, 13]:
		var plan := sized(top, 24)
		print("Jade isles, tier %d town: houses %s, buildings %s" % [top - 10, plan[0], plan[1]])
		var rich := town(plan[0], plan[1], false, true)
		print("Jade isles, tier %d full town: net %+.1f gold/min on %.0f upkeep, %d people" % ([top - 10] + rich.slice(0, 3)))
		check(rich[0] > 0.0, "a well-supplied eastern tier-%d town makes money" % (top - 10))
		check(absf(rich[2] - rich[3]) < rich[3] * 0.02, "every house of it full: %d people of %d" % [rich[2], rich[3]])
		var short: Dictionary = plan[1].duplicate()
		for id in ["silkworms", "silkweaver"] if top == 12 else ["lacquerworks"]:
			short.erase(id)
		var poorer := town(plan[0], short, false, true)
		print("Jade isles, tier %d without %s: net %+.1f gold/min" % [top - 10, "silk" if top == 12 else "lacquerware", poorer[0]])
		check(poorer[0] < rich[0], "a missing good leaves gold on the table")

	# References recorded with the rules sheet whose hash is RULES_HASH (2026-12-22, after the rest of a round
	# began to carry over in Economy._produce, and the stone road went to 10 gold; the Jade isles' new numbers changed nothing here).
	# After an edit to the sheet gold and state are only printed: run once and record the new numbers here.
	_golden("res://tests/fixtures/town_838.json", 627035.154756, 1135.0, 3780391375, 3275407579, 30.0)
	_golden("res://tests/fixtures/town_stress.json", 618683.493089, 3289.0, 834547287, 1802480465, 0.0)

	print("tests: %d failure(s)" % failures)
	quit(failures)


## Sixty economy ticks of a fixed town, compared with the numbers recorded before the lookup caches.
const RULES_HASH := 638933237


func _golden(path: String, gold: float, residents: float, state_hash: int, building_hash: int, tick_limit_ms: float) -> void:
	var same_rules := hash(FileAccess.get_file_as_string("res://data/gamerules.cfg")) == RULES_HASH
	var d := SaveGame.read(path)
	check(not d.is_empty(), "read " + path)
	if d.is_empty():
		return
	var w := World.new()
	w.load_types()
	var e := Economy.new(w)
	SaveGame.restore(d, w, e)
	var began := Time.get_ticks_msec()
	SaveGame.restore(d, w, e)  # once more on the map that is already there, as in the game
	var took := Time.get_ticks_msec() - began
	print("%s: put back in %d ms" % [path, took])
	check(took < 1500, "%s loads quickly (%d ms)" % [path, took])  # it took seconds when every field looked for its farm
	var times := PackedFloat32Array()
	for k in 60:
		var t := Time.get_ticks_usec()
		e.tick(1.0)
		times.append((Time.get_ticks_usec() - t) / 1000.0)
	var sum := 0.0
	var worst := 0.0
	for x in times:
		sum += x
		worst = maxf(worst, x)
	var mean := sum / times.size()
	var people := 0.0
	for b in w.buildings:
		people += b.get("residents", 0.0)
	var state := _state(w, e)
	print("%s: %d buildings, tick mean %.2f ms, worst %.2f ms, gold %.6f, residents %.6f" % [path, w.buildings.size(), mean, worst, e.gold, people])
	if same_rules:
		check(is_equal_approx(e.gold, gold) and ("%.6f" % e.gold) == ("%.6f" % gold), "%s gold %.6f" % [path, e.gold])
		check(("%.6f" % people) == ("%.6f" % residents), "%s residents %.6f" % [path, people])
		check(hash(state) == state_hash, "%s state hash %s" % [path, hash(state)])
		check(int(state.get_slice(" | ", 2)) == building_hash, "%s building hash %s" % [path, state.get_slice(" | ", 2)])
	else:
		print("%s: NOT COMPARED with its reference, the rules sheet changed (hash %d). Record: gold %.6f, residents %.6f, state %d, buildings %d"
			% [path, hash(FileAccess.get_file_as_string("res://data/gamerules.cfg")), e.gold, people, hash(state), int(state.get_slice(" | ", 2))])
	if tick_limit_ms > 0.0:
		check(mean <= tick_limit_ms, "%s tick stays under %.0f ms (mean %.2f)" % [path, tick_limit_ms, mean])  # not the worst one: suites run side by side
		var spot := Vector2i.ZERO
		var found := false
		for h in w.terrain:
			if w.island.get(h, -1) == 0 and w.terrain[h] == World.T.GRASS and not w.occupant.has(h) and w.check("house", h, 0) == "":
				spot = h
				found = true
				break
		check(found, "a free tile for the after-build tick")
		if found:
			w.place("house", spot, 0)
			var t1 := Time.get_ticks_usec()
			e.tick(1.0)
			var after := (Time.get_ticks_usec() - t1) / 1000.0
			print("%s: first tick after a build %.2f ms" % [path, after])


func _state(w: World, e: Economy) -> String:
	var parts := PackedStringArray()
	for b in w.buildings:
		parts.append("%s:%.6f:%.6f:%s" % [b["type"], b.get("residents", 0.0), b.get("progress", 0.0), b.get("status", "")])
	var stocks := PackedStringArray()
	var keys: Array = e.isles.keys()
	keys.sort()
	for i in keys:
		var stock: Dictionary = e.isles[i].stock
		var goods: Array = stock.keys()
		goods.sort()
		var bits := PackedStringArray()
		for g in goods:
			bits.append("%s:%.6f" % [g, stock[g]])
		stocks.append("%s={%s}" % [str(i), ",".join(bits)])
	return "gold %.6f residents %.6f | %s | %s" % [e.gold, _residents_of(w), " ".join(stocks), str(hash("".join(parts)))]


func _residents_of(w: World) -> float:
	var res := 0.0
	for b in w.buildings:
		res += b.get("residents", 0.0)
	return res
