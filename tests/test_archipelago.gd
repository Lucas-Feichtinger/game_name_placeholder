extends SceneTree
## The maps New game makes (Archipelago): the right number of islands in the right sizes, each good to play on, open sea
## between them, everything growing somewhere; the same choices give the same map; and the game starts, saves and loads
## on one.
## python tests/run.py archipelago

const CROPS := ["grain", "olives", "flax", "grapes", "wool", "murex", "copper", "tin", "marble", "clay"]

const FOURTH := 1860729162  # ... and one of maker 4, with what grows there
const OLD_MAP := 1042689915  # hash of a map of maker 3: saves of that time stand on it

var fails := 0
var _lock := Mutex.new()
var types := {}
var rules: ConfigFile


func check(ok: bool, what: String) -> void:  # the maps are looked at side by side
	if not ok:
		_lock.lock()
		fails += 1
		print("FAIL: ", what)
		_lock.unlock()


func _init() -> void:
	if not OS.has_environment("GAME_TEST"):  # it writes the player's files: only in the runner's own folder
		print("Run this with: python tests/run.py archipelago")
		quit(1)
		return
	_run.call_deferred()


func _run() -> void:
	rules = World.rules()
	var first := World.new()
	first.load_types()
	types = first.types
	var side: Array[Thread] = []
	for m: Array in [[1, 1, 1, 1, 1, 0], [2, 1, 1, 1, 1, 1], [3, 1, 1, 1, 2, 2], [4, 0, 0, 0, 0, 3], [5, 2, 2, 2, 2, 4], [6, 1, 1, 1, 1, 5]]:
		var t := Thread.new()
		t.start(_map.bind({"seed": m[0], "size": m[1], "island_size": m[2], "fertile": m[3], "variety": m[4], "shape": m[5]}))
		side.append(t)
	for t in side:
		t.wait_to_finish()
	await _in_the_game()
	print("tests: %d failure(s)" % fails)
	quit(fails)


func _made(map: Dictionary) -> World:
	var w := World.new()
	w.types = types
	w.make_map(map)
	return w


func _map(map: Dictionary) -> void:
	var w := _made(map)
	var name := "map %s" % [map.values()]
	for i in w.islands.size():
		for id: String in ["coppermine", "tinmine", "jademine"]:
			if w.types[id]["fertility"] in w.islands[i]["fertility"]:
				check(not w.spots_for(id, i).is_empty(), "%s: %s has a spot for a %s" % [name, w.islands[i]["name"], id])
	var sea := Sea.new(w)
	var home := IslandMaker.dock_at_bay(w, 0, sea)
	var size: int = map["size"]
	var count := [0, 0, 0]
	for c in 3:
		count[c] = int(rules.get_value("islands", ["large", "medium", "small"][c])[size])
	var jade := [0, 0, 0]
	for c in 3:
		jade[c] = int(rules.get_value("islands", ["jade_large", "jade_medium", "jade_small"][c])[size])
	check(w.islands.size() == 1 + count[0] + count[1] + count[2] + 2 + jade[0] + jade[1] + jade[2] and w.harbours.size() == w.islands.size(), "%s has all its islands: %d" % [name, w.islands.size()])
	check(w.cols == w.rows, "%s is square: %d x %d" % [name, w.cols, w.rows])
	var open := {}
	for h: Vector2i in w.island:
		if h.x < 6 or h.y < 6 or h.x >= w.cols - 6 or h.y >= w.rows - 6:
			check(false, "%s: land by the edge at %s" % [name, h])
			break
		if w.terrain[h] in World.BUILDABLE:
			open[w.island[h]] = open.get(w.island[h], 0) + 1
	check(open[0] == 7595, "%s: Thera is as it always was: %d" % [name, open[0]])
	var names := {}
	var all := {}
	var at := 1
	for c in 3:
		var of: Array = rules.get_value("islands", ["large_tiles", "medium_tiles", "small_tiles"][c])
		var factor: float = rules.get_value("islands", "size_factor")[int(map["island_size"])]
		for k in count[c]:
			check(open[at] >= of[0] * factor * 0.88 and open[at] <= of[1] * factor * 1.12, "%s: %s has %d tiles, for %s x %.2f" % [name, w.islands[at]["name"], open[at], of, factor])
			var town: float = rules.get_value("islands", "town_room") if c == 0 and factor >= 1.0 else 0.0
			var wrong := IslandMaker.problems(w, at, sea, c < 2, town)
			check(wrong.is_empty(), "%s: %s" % [name, wrong])
			if c == 0:
				check(not w.islands[at]["fertility"].any(func(f: String) -> bool: return f in ["copper", "tin", "marble"]), "%s: no ores on a large island" % name)
			at += 1
	check(w.islands[at]["name"] == "Lianhua" and w.islands[at + 1]["name"] == "Yushan", "%s: Lianhua and Yushan are there" % name)
	at += 2
	var kinds := {}
	for c in 3:  # the Jade isles that differ from game to game
		var of: Array = rules.get_value("islands", ["large_tiles", "medium_tiles", "small_tiles"][c])
		var factor: float = rules.get_value("islands", "size_factor")[int(map["island_size"])]
		for k in jade[c]:
			var isle: Dictionary = w.islands[at]
			check(isle["region"] == "east" and isle["name"] in World.Archipelago.NAMES_EAST, "%s: %s is a Jade isle" % [name, isle["name"]])
			check(open[at] >= of[0] * factor * 0.88 and open[at] <= of[1] * factor * 1.12, "%s: %s has %d tiles, for %s x %.2f" % [name, isle["name"], open[at], of, factor])
			var wrong := IslandMaker.problems(w, at, sea, c < 2, rules.get_value("islands", "town_room") if c == 0 and factor >= 1.0 else 0.0)
			check(wrong.is_empty(), "%s: %s (%s): %s" % [name, isle["name"], isle["plan"].get("kind"), wrong])
			check(not isle["fertility"].is_empty() and isle["fertility"].all(func(f: String) -> bool: return f in World.Archipelago.CROPS_EAST + World.Archipelago.ORES_EAST), "%s: %s grows what the east grows: %s" % [name, isle["name"], isle["fertility"]])
			if c == 0:
				check(not isle["fertility"].any(func(f: String) -> bool: return f in ["jade", "tin"]), "%s: no ores on a large Jade isle" % name)
			check(not kinds.has([c, isle["plan"].get("kind")]) or k >= World.Archipelago.KINDS_EAST[c].size(), "%s: no two alike: %s" % [name, isle["plan"].get("kind")])
			kinds[[c, isle["plan"].get("kind")]] = true
			at += 1
	var wests := 0.0  # the Jade isles have the east of the map to themselves
	var easts := INF
	for h: Vector2i in w.island:
		if w.region(w.island[h]) == "west":
			wests = maxf(wests, h.x)
		else:
			easts = minf(easts, h.x)
	check(easts > wests + 12, "%s: the Jade isles lie east of all the others: %s, %s" % [name, wests, easts])
	for i in w.islands.size():
		names[w.islands[i]["name"]] = true
		if w.region(i) == "west":
			for f: String in w.islands[i]["fertility"]:
				all[f] = true
		var dock := IslandMaker.dock_at_bay(w, i, sea)
		check(dock != Vector2i.MAX and (i == 0 or not sea.path(home, dock).is_empty()), "%s: ships reach %s" % [name, w.islands[i]["name"]])
	check(names.size() == w.islands.size(), "%s: no name twice" % name)
	check(all.has_all(CROPS), "%s: everything grows somewhere: %s" % [name, all.keys()])
	_for_two(w.islands, name)
	check(w.posts.filter(func(o: Dictionary) -> bool: return not o.has("kind")).size() == 1 and w.outposts.has(Tile.from_plane(w.posts[0]["center"])), "%s: the fort stands on its rock" % name)
	# open sea between any two coasts
	var gap := int(rules.get_value("islands", "gap"))
	var shore := w.island.keys().filter(func(h: Vector2i) -> bool: return not w.stacks.has(h) and Tile.neighbors(h).any(func(n: Vector2i) -> bool: return not w.island.has(n)))
	var cells := {}  # so only coasts near each other are compared
	for h: Vector2i in shore:
		cells.get_or_add(h / gap, []).append(h)
	var close := INF
	for h: Vector2i in shore:
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for o: Vector2i in cells.get(h / gap + Vector2i(dx, dy), []) if (h.x + h.y) % 3 == 0 else []:
					if w.island[o] != w.island[h]:
						close = minf(close, Vector2(o - h).length())
	check(close >= gap * 0.75, "%s: the islands keep apart: %.0f tiles" % [name, close])


## Two players can share the islands out so that each has everything on his own: tried out good by good.
func _for_two(islands: Array, name: String) -> void:
	for region: String in ["west", "east"]:
		var goods: Array = CROPS.duplicate() if region == "west" else World.Archipelago.CROPS_EAST + World.Archipelago.ORES_EAST
		var on := {}
		for g: String in goods:
			on[g] = range(islands.size()).filter(func(i: int) -> bool: return islands[i]["region"] == region and g in islands[i]["fertility"])
			check(on[g].size() >= 2, "%s: %s on two islands at least: %d" % [name, g, on[g].size()])
		goods.sort_custom(func(a: String, b: String) -> bool: return on[a].size() < on[b].size())
		check(_share(goods, on, 0, {}), "%s: two can share the %s out: %s" % [name, region, on])


func _share(goods: Array, on: Dictionary, k: int, whose: Dictionary) -> bool:
	if k == goods.size():
		return true
	for a: int in on[goods[k]]:
		for b: int in on[goods[k]]:
			if a != b and whose.get(a, 0) == 0 and whose.get(b, 1) == 1:
				var next := whose.duplicate()
				next[a] = 0
				next[b] = 1
				if _share(goods, on, k + 1, next):
					return true
	return false


## What grows where on many more maps, without making their land: how the islands lie is roughly right.
func _many() -> void:
	var A := World.Archipelago
	var most := 0
	var clay := 0
	for n in 60:
		var map := World.map_of({"seed": 1000 + n, "size": n % 3, "island_size": 1, "fertile": n / 3 % 3, "variety": n / 9 % 3, "shape": n % 6})
		var jobs: Array[Dictionary] = A._jobs(map, RandomNumberGenerator.new())
		var chart: Dictionary = A.sketch(map)
		var k := 0
		for j in jobs:
			j["r"] = 100.0
			if not j.has("post"):
				j["isle"]["center"] = chart["isles"][k]["at"]
				k += 1
		A._fertile(null, jobs, map["seed"], map, rules)
		var isles := jobs.filter(func(j: Dictionary) -> bool: return not j.has("post")).map(func(j: Dictionary) -> Dictionary: return j["isle"])
		_for_two(isles, "map %s" % [map.values()])
		clay = maxi(clay, isles.filter(func(i: Dictionary) -> bool: return "clay" in i["fertility"]).size())
		for i: Dictionary in isles:
			var has: Array = i["fertility"]
			most = maxi(most, has.size())
			check(range(has.size()).all(func(x: int) -> bool: return has.find(has[x]) == x), "nothing twice on %s: %s" % [i["name"], has])
			if i.get("class", 1) == 0:
				check(not has.any(func(f: String) -> bool: return f in ["copper", "tin", "marble", "clay", "murex", "jade"]), "large islands have crops only: %s" % [has])
	check(most <= 5, "no island has too much: %d" % most)
	check(clay <= 8, "clay is not on every island: %d" % clay)
	print("60 maps: at most %d goods on an island, %d islands with clay" % [most, clay])


func _game() -> Node:
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 900:
		if g.is_processing():
			break
		await process_frame
	g.set_process(false)
	return g


func _in_the_game() -> void:
	_many()
	var fourth := _made({"seed": 7, "size": 0, "island_size": 1, "fertile": 0, "variety": 1, "shape": 1, "maker": 4})
	check(hash([fourth.terrain, fourth.level, fourth.islands.map(func(i: Dictionary) -> Array: return [i["name"], i["fertility"]])]) == FOURTH, "a map from before every good was there twice comes out as it was")
	var old := _made({"seed": 7, "size": 0, "island_size": 1, "fertile": 1, "variety": 1, "shape": 1, "maker": 3})
	check(old.islands.size() == 18 and hash([old.terrain, old.level]) == OLD_MAP, "a map from before the new Jade isles comes out as it was: %d, %d" % [old.islands.size(), hash([old.terrain, old.level])])
	var map := World.map_of({"seed": 7, "size": 0, "island_size": 1, "fertile": 1, "variety": 1, "shape": 1})
	World.next = {"map": map, "sandbox": true}
	var g: Node = await _game()
	check(g.world.map == map and g.economy.sandbox and World.next.is_empty(), "the game starts on the chosen map, in sandbox")
	check(g.world.islands[0]["name"] == "Thera" and g.world.is_mine(0) and g.army.squads.is_empty(), "on Thera, with no pirates about")
	var twin := _made(map)
	var what := func(w: World) -> Array: return w.islands.map(func(i: Dictionary) -> Array: return [i["name"], i["center"], i["fertility"]])
	check(twin.terrain == g.world.terrain and twin.level == g.world.level and what.call(twin) == what.call(g.world), "the same choices make the same map")
	var h: Vector2i = g.world.island.keys().filter(func(t: Vector2i) -> bool: return g.world.check("house", t, 0) == "")[0]
	g._add_view(g.world.place("house", h, 0))
	check(g.save_game() == "", "it is saved")
	SaveGame.wait_write()
	g.world.remove_at(h)
	g.load_game()
	check(World.next.is_empty() and g.world.buildings.size() == 1, "and loaded on the same map without making it again")
	g.new_game(false)
	check(World.next.is_empty() and g.world.buildings.is_empty() and g.world.map == map, "a new game as now keeps the islands")
	g.new_game(false, {})
	check(World.next == {"map": {}, "sandbox": false, "gold": -1, "telchines": -1, "home": 0}, "another map makes the game again")
	g.queue_free()
	await process_frame

	g = await _game()
	check(g.world.map.is_empty() and g.world.islands.size() == World.ISLANDS.size(), "the first eight islands")
	g.load_game()
	check(World.next.get("map") == map and World.next.has("load"), "a save from the other map brings its map: %s" % World.next)
	g.queue_free()
	await process_frame
	g = await _game()
	check(g.world.map == map and g.world.buildings.size() == 1 and g.world.buildings[0]["tiles"][0] == h, "with what was built there")
	g.hud.menu.open("new")
	await process_frame
	check(g.hud.menu._body.get_combined_minimum_size().y <= g.hud.menu._body.size.y + 0.5, "the New game page fits: %s in %s" % [g.hud.menu._body.get_combined_minimum_size(), g.hud.menu._body.size])
	g.queue_free()
	await process_frame
