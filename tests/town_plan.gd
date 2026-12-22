extends RefCounted
## How many houses and workshops a town needs, for the tests that build one.
## Use it with `const TownPlan := preload("res://tests/town_plan.gd")`.


## A town sized from the rules sheet, so edits to the sheet don't break the test: `top_houses` houses of tier `top`,
## enough producers (and their suppliers) for every good the houses need, its services, and enough lower-tier houses
## to staff every workplace. Optional needs (pottery, agora, statues) are left out.
## `shipped`: goods that come by ship and are not made here; `export`: good -> how much of it a minute is made for others.
## Returns [houses, make, what it needs of the shipped goods a minute].
static func sized(top: int, top_houses: int, shipped := [], export := {}) -> Array:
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
	var short := {}
	for round in 8:
		var want: Dictionary = export.duplicate()  # good -> units a minute
		short = {}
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
			if g in shipped:
				short[g] = short.get(g, 0.0) + want[g]
				want[g] = 0.0
				continue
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
	return [houses, make, short]
