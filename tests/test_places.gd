extends SceneTree
## Run: python tests/run.py places   (exit code = number of failures)
## Lighthouses and shipwrecks (scripts/places.gd) and the rocks the map maker puts into the sea for them (World.SITES).

const Archipelago := preload("res://scripts/archipelago.gd")
const Places := preload("res://scripts/places.gd")
const MAP := {"seed": 11, "size": 1, "island_size": 1, "fertile": 1, "variety": 1, "shape": 0}
const BEFORE := 2595967243  # this map from maker 5, worked out by the game as it was before there were sites (_print_of)

var failures := 0
var g: Node


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _made(map: Dictionary) -> World:
	var w := World.new()
	w.load_types()
	w.make_map(map)
	return w


static func _print_of(w: World) -> int:
	return hash([w.terrain, w.level, w.island, w.outposts, w.fields, w.islands.map(func(i: Dictionary) -> Array: return [i["name"], i["center"], i["fertility"]])])


func _run() -> void:
	_maps()
	await _play()
	print("tests: %d failure(s)" % failures)
	quit(failures)


func _with(more: Dictionary) -> Dictionary:
	var out := MAP.duplicate()
	out.merge(more, true)
	return out


func _maps() -> void:
	var old := _made(_with({"maker": 5}))
	check(old.posts.size() == 1 and old.sites.is_empty(), "an older map has no sites")
	check(_print_of(old) == BEFORE, "and is as it was: %d" % _print_of(old))
	for size in 3:
		var w := _made(_with({"size": size}))
		var name := "map size %d" % size
		var lights := w.posts.filter(func(o: Dictionary) -> bool: return o.get("kind") == "lighthouse")
		check(lights.size() == [1, 1, 2][size] and w.posts.filter(func(o: Dictionary) -> bool: return o.get("kind") == "lair").size() == 1, "%s: its sites: %s" % [name, w.posts.map(func(o: Dictionary) -> String: return o["name"])])
		if size == 1:
			var twin := _made(_with({"size": size}))
			check(_print_of(twin) == _print_of(w) and twin.sites == w.sites and str(twin.posts) == str(w.posts), "the same choices give the same sites")
			check(old.island == w.island and old.level == w.level, "the islands lie where the maker before put them")
		var sea := Sea.new(w)
		var from := Vector2.INF
		for h: Vector2i in Tile.within(Tile.from_plane(w.harbours[0]), 20):
			if from == Vector2.INF and sea.is_free(Tile.to_plane(h)):
				from = Tile.to_plane(h)
		var army := Army.new(w, Economy.new(w), sea, [])
		for o: Dictionary in w.posts:
			if not o.has("kind"):
				continue
			var mid: Vector2 = o["center"]
			var open := w.sites.keys().filter(func(h: Vector2i) -> bool: return w.sites[h] == World.SITE_LAND + w.posts.find(o))
			check(open.size() > 40, "%s: room to stand on %s: %d" % [name, o["name"], open.size()])
			check(w.outpost_at(mid) == o and open.all(func(h: Vector2i) -> bool: return not w.island.has(h) and not sea.has(h) and w.terrain[h] == World.T.ROCK), "%s belongs to no island" % o["name"])
			check(["house", "warehouse", "path", "watchtower"].all(func(id: String) -> bool: return open.all(func(h: Vector2i) -> bool: return w.check(id, h, 0) != "")), "nothing can be built on %s" % o["name"])
			if World.post_model(o).has("LOOT"):
				var loot: Vector3 = World.post_model(o)["LOOT"]
				check(w.sites.has(Tile.from_plane(mid + Vector2(loot.x, loot.z))), "one can walk to the goods of %s" % o["name"])
				for court: Vector2 in [Vector2(loot.x, loot.z), Vector2(0.0, -0.1)]:  # before the forge
					var way := PackedVector2Array([mid + Vector2(-3.0, 4.5)])
					way.append_array(w.march_route(way[0], mid + court))
					check(way.size() > 1 and way[-1].distance_to(mid + court) < 0.1, "%s: from the beach to %s of %s" % [name, court, o["name"]])
					for k in range(1, way.size()):  # through the gap in the wreck and the rampart
						var a := way[k - 1] - mid
						var b := way[k] - mid
						if a.y > 1.0 and b.y <= 1.0:
							var x := lerpf(a.x, b.x, (a.y - 1.0) / (a.y - b.y))
							check(x > 0.2 and x < 3.0, "%s: in by the gap: %.1f" % [name, x])
			for box: Rect2 in World.built_on(o):
				check(not w.sites.has(Tile.from_plane(mid + box.get_center())), "nobody walks through what stands on %s" % o["name"])
			for i in w.islands.size():
				var isle: Dictionary = w.islands[i]
				check(isle["center"].distance_to(mid) > isle["radius"] * IslandMaker.COAST + 20.0, "%s: %s is not on %s" % [name, o["name"], isle["name"]])
				if World.can_start(isle):
					var near: float = open.map(func(h: Vector2i) -> float: return Tile.to_plane(h).distance_to(w.harbours[i])).min()
					check(near > 40.0, "%s: %s lies off %s's harbour bay: %.0f" % [name, o["name"], isle["name"], near])
			check(mid.x < w.islands.filter(func(i: Dictionary) -> bool: return i["region"] == "east").map(func(i: Dictionary) -> float: return i["center"].x).min(), "%s: on the Greek side or between" % o["name"])
			# a ship comes to the beach, soldiers go ashore, walk about and go aboard again
			var ship := Ship.new()
			var off := sea.free_spot(mid + Vector2(0, o["half"].y + 3.0))
			check(not sea.route(from, off).is_empty(), "%s: a ship gets to %s" % [name, o["name"]])
			ship.position = Vector3(off.x, 0, off.y)
			var h := army.shore(ship)
			check(w.sites.has(h), "soldiers can be landed on %s" % o["name"])
			var far: Vector2i = open.reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return b if b.y < a.y else a)
			check(not w.march_route(Tile.to_plane(h), Tile.to_plane(far)).is_empty() and not w.march_route(Tile.to_plane(far), Tile.to_plane(h)).is_empty(), "they walk all over %s" % o["name"])
			check(w.march_route(Tile.to_plane(h), w.harbours[0]).is_empty() and w.march_route(Tile.to_plane(h), off).is_empty(), "and not off it")
			ship.free()


## So many seconds pass for the lighthouses and wrecks.
func _secs(n: int) -> void:
	for k in n:
		g.places.tick(1.0)


func _gone(s: Squad) -> void:
	g.army._drop(s)


func _play() -> void:
	World.next = {"map": MAP, "sandbox": true}
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	while not g.is_processing():
		await process_frame
	g.set_process(false)
	var w: World = g.world
	var p: Places = g.places
	var o: Dictionary = p.sites("lighthouse")[0]
	var st := p.state(o)
	var node: Node3D = p._shown[o["name"]]
	var flame: Node3D = node.get_node("Flame")
	check(not flame.visible and node.get_child(0).mesh != null, "an unlit lighthouse stands there")
	var forge: Node3D = p._shown[p.sites("lair")[0]["name"]]
	check(forge.get_child(0).mesh != null and not forge.get_node("Flame").visible and not forge.get_node("Gate").visible, "and the lair, cold")

	# by ship to the lighthouse, ashore, taken, aboard again
	var dock: Vector2 = g.sea.free_spot(w.harbours[0])
	var ship: Ship = g.fleet._spawn_ship(Tile.from_plane(dock))
	var other: Ship = g.fleet._spawn_ship(Tile.from_plane(dock))
	other.set_kind("warship")
	var men: Squad = g._make_squad("hoplites", dock, "player")
	check(g.army.embark(ship, [men]) == 1, "soldiers go aboard")
	g.fleet.selected_ship = ship
	g.fleet.order_ship(ship, Vector3(o["center"].x, 0, o["center"].y))
	check(g.message == "" and not ship.path.is_empty(), "a click on the rock sends a ship there: %s" % g.message)
	for k in 4000:
		if ship.path.is_empty():
			break
		ship._process(0.25)
	check(ship.path.is_empty() and g.army.land(ship) == 1, "it gets there, and they land")
	check(w.sites.has(Tile.from_plane(men.plane_pos())), "on the rock")
	g.selected_squads.assign([men])
	g.order_squads(Vector3(o["center"].x, 0, o["center"].y + 3.0))
	check(not men.path.is_empty() or men.plane_pos().distance_to(o["center"]) < 5.0, "they march to the tower: %s" % g.message)
	for k in 200:
		men._process(0.1)
	check(men.plane_pos().distance_to(o["center"]) < 8.0, "and are there: %.1f" % men.plane_pos().distance_to(o["center"]))
	_secs(30)
	check(st["owner"] == "" and absf(st["bar"] - 0.5) < 0.02 and st["by"] == "player", "half way after half a minute: %s" % st)
	g.fleet._draw_ship_marks()
	check(p.about(o)[1].contains("50%"), "the card tells how far: %s" % [p.about(o)])
	var raiders: Squad = g._make_squad("raiders", o["center"] + Vector2(3, 4), "pirates")
	_secs(10)
	check(absf(st["bar"] - 0.5) < 0.02, "with others there it stands still")
	_gone(raiders)
	_secs(31)
	check(st["owner"] == "player" and g.message.contains(o["name"]), "alone for a minute, it is theirs: %s, %s" % [st, g.message])
	check(flame.visible, "its fire burns")
	g.selected_squads.assign([men])
	men.position = Vector3(o["center"].x, 0.7, o["center"].y + 6.0)
	check(g.army.embark(ship, [men]) == 1, "and they go aboard again")
	for one: Ship in [ship, other]:
		one.speed_mult = 0.0
	g._second = 3
	g._second_part()
	var mood: float = g.economy.mult("sea")
	check(absf(ship.speed_mult - mood * 1.15) < 0.001 and absf(other.speed_mult - mood * 1.15) < 0.001, "all ships sail faster: %.2f" % ship.speed_mult)
	w.posts.append({"name": "Zwei", "kind": "lighthouse", "model": "lighthouse", "about": "", "center": Vector2(-90, -90), "half": World.SITE_HALF, "high": 0.7})
	p.state(w.posts[-1])["owner"] = "player"
	check(absf(p.sail() - 1.15) < 0.001, "two lighthouses don't add up")
	w.places["sites"].erase("Zwei")
	w.posts.pop_back()
	_secs(70)
	check(st["owner"] == "player", "it stays theirs without a guard")

	# another player: only in war, and only with nobody there
	var foe: Squad = g._make_squad("hoplites", o["center"] + Vector2(0, 4), "rival")
	foe.remote = true
	_secs(70)
	check(st["owner"] == "player" and st["bar"] == 0.0, "in peace nobody takes it")
	w.war = true
	g.conquest.struck = func(_h: Vector2i, _d: float) -> void: pass
	check(g.army.land(ship) == 1, "a guard goes ashore")
	men.position = Vector3(o["center"].x + 3.0, 0.7, o["center"].y + 4.0)
	_secs(70)
	check(st["owner"] == "player" and st["bar"] == 0.0, "nor while a defender stands there")
	_gone(men)
	_secs(20)
	check(st["by"] == "rival" and st["bar"] > 0.3 and p.about(o)[1].contains("%"), "in war they take it: %s" % st)
	_gone(foe)
	_secs(25)
	check(st["bar"] == 0.0 and st["owner"] == "player", "gone, it is safe again")
	foe = g._make_squad("hoplites", o["center"] + Vector2(0, 4), "rival")
	foe.remote = true
	_secs(61)
	check(st["owner"] == "rival" and p.sail() == 1.0 and flame.visible, "theirs now, and our ships are slower: %s" % st)
	_gone(foe)
	w.war = false
	g.conquest.struck = Callable()

	# the guest hears the same from the other side
	p.hear({o["name"]: {"owner": "rival", "by": "", "bar": 0.0}}, [])
	check(st["owner"] == "player", "the host's rival is the guest himself")

	# shipwrecks
	seed(5)
	w.places["wrecks"] = []
	w.places["clock"] = 3.0
	var ships: Array = g.fleet.ships.duplicate()
	g.fleet.ships.clear()
	_secs(10)
	check(p.wrecks().is_empty() and w.places["clock"] == 3.0, "no wreck while nobody has a ship")
	g.fleet.ships.assign(ships)
	_secs(4)
	check(p.wrecks().size() == 1 and g.message.contains("shipwreck"), "one drifts: %s" % g.message)
	check(w.places["clock"] > 600.0 and w.places["clock"] < 1200.0, "the next one in about a quarter of an hour: %.0f" % w.places["clock"])
	for k in 20:
		var one := p.strand()
		check(not one.is_empty() and w.field_at("coast", Places.place_of(one)) < -10.0 and one["n"] >= 10 and one["n"] <= 20 and g.sea.is_free(Places.place_of(one)), "in open sea: %s" % one)
		check(not g.sea.route(dock, Places.place_of(one)).is_empty(), "where a ship gets to")
		p.wrecks().pop_back()
	p.strand()
	w.places["clock"] = 1.0
	_secs(2)
	check(p.wrecks().size() == 2, "never more than two")
	var wished := {}
	g.economy.isle(0).stock["fish"] = 900.0
	g.economy.isle(0).stock["olives"] = 0.0
	for k in 300:
		var good := p.wish()
		wished[good] = wished.get(good, 0) + 1
	check(wished.get("olives", 0) > wished.get("fish", 0) * 5 and not wished.has("wine") and not wished.has("temple"), "sooner what is short, and only what they use: %s" % wished)
	var wreck: Dictionary = p.wrecks()[0]
	wreck.merge({"good": "olives", "n": 15.0}, true)
	ship.cargo = {"wine": 80.0, "olives": 33.0}  # room for 7
	ship.goto = Places.place_of(wreck)
	ship.path = g.sea.route(ship.plane_pos(), ship.goto)
	for k in 8000:
		if ship.path.is_empty():
			break
		ship._process(0.25)
	_secs(1)
	check(ship.cargo["olives"] == 40.0 and wreck["n"] == 8.0 and wreck in p.wrecks(), "what fits goes aboard, the rest stays: %s, %s" % [ship.cargo, wreck])
	ship.cargo.erase("wine")
	_secs(1)
	check(ship.cargo["olives"] == 48.0 and p.wrecks().size() == 1 and g.message.contains(ship.title), "then the rest, and the wreck is gone: %s" % g.message)
	check(not p._shown.has(wreck["id"]) and p._shown.has(p.wrecks()[0]["id"]), "out of the picture too")

	# the small map
	var map: Control = g.hud.map
	map._process(0.0)
	wreck = p.wrecks()[0]
	check(map._pins().size() == 3, "it has a sign for the lighthouse, the lair and the wreck: %d" % map._pins().size())
	var pin: Array = map._pin_at(map.to_map(Places.place_of(wreck)) + Vector2(3, 2))
	check(pin and is_same(pin[3], wreck), "the wreck is found on it")
	check(map._pin_at(map.to_map(o["center"]))[2] == g.colour_of("player"), "the lighthouse in its holder's colour")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = map.to_map(Places.place_of(wreck)) + map.marks.position + Vector2(3, 2)
	map._gui_input(click)
	check(Vector2(g.rig.position.x, g.rig.position.z).distance_to(Places.place_of(wreck)) < 3.0, "a click goes there")

	var was: Array = [wreck["x"], wreck["z"]]
	wreck["x"] = 0.0
	wreck["z"] = 0.0
	check(map._pins().all(func(m: Array) -> bool: return Rect2(Vector2.ZERO, map.marks.custom_minimum_size).encloses(Rect2(m[0], Vector2.ZERO).grow(map.PIN * 0.5))), "a sign at the edge is not cut off")
	wreck["x"] = was[0]
	wreck["z"] = was[1]

	# the card of the place under the camera
	g.rig.set_view(o["center"], 40.0)
	g.hud.update_stats()
	check(g.hud.island_title.text == o["name"] and g.hud.card.island(0)["says"].contains("yours"), "the bar and its card tell: %s" % g.hud.card.island(0))

	# saves
	p.state(o).merge({"by": "", "bar": 0.0}, true)
	wreck = p.wrecks()[0]
	var path := "user://places.json"
	check(g.save_game(path) == "", "saved")
	SaveGame.wait_write()
	st = p.state(o)
	st["owner"] = ""
	w.places["wrecks"] = []
	g.load_game(path)
	check(p.state(o)["owner"] == "player" and p.sail() > 1.0, "the lighthouse is theirs after loading")
	check(p.wrecks().size() == 1 and p.wrecks()[0]["id"] == wreck["id"] and Places.place_of(p.wrecks()[0]).distance_to(Places.place_of(wreck)) < 0.01 and p.wrecks()[0]["good"] == wreck["good"] and p._shown.has(wreck["id"]), "and the wreck lies there: %s" % [p.wrecks()])
	p.wrecks()[0]["left"] = 2.0
	_secs(3)
	check(p.wrecks().is_empty() and g.message.contains("gone under"), "at last it goes under")
	var d := SaveGame.read(path)
	d.erase("places")
	g._take_up(d)
	check(p.state(o)["owner"] == "" and p.wrecks().is_empty() and p.sail() == 1.0 and not (p._shown[o["name"]].get_node("Flame") as Node3D).visible, "a save from before has neither")
	_secs(2)
	d = SaveGame.read(path)
	d["map"] = _with({"maker": 5})
	check(SaveGame.way_to(path, d).get("map", {}) == World.map_of(_with({"maker": 5})), "one on an older map loads on that map")
	g.new_game(true)
	check(p.state(o)["owner"] == "" and p.wrecks().is_empty(), "a new game starts without")
