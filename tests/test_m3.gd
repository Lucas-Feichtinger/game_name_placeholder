extends SceneTree
## Run: godot --headless --script res://tests/test_m3.gd   (exit code = number of failures)

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func spill(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


## Saving over an old save never costs it, and a file that is cut off or damaged is turned away by read().
func _broken_saves(w: World, e: Economy) -> void:
	var path := SaveGame.DIR.path_join("test_m3.json")
	e.gold = 1.0
	check(SaveGame.write(w, e, [], path) == "", "saved")
	e.gold = 2.0
	check(SaveGame.write(w, e, [], path) == "" and float(SaveGame.read(path)["gold"]) == 2.0, "saved again over the old one")
	check(Array(DirAccess.get_files_at(SaveGame.DIR)) == ["test_m3.json"], "nothing else is left beside it: %s" % [DirAccess.get_files_at(SaveGame.DIR)])

	DirAccess.make_dir_absolute(path + ".tmp")  # the new file can't be written
	e.gold = 3.0
	check(SaveGame.write(w, e, [], path).begins_with("Could not save"), "a save that fails says so")
	check(float(SaveGame.read(path)["gold"]) == 2.0, "and the old one is still there")
	DirAccess.remove_absolute(path + ".tmp")
	spill(path + ".tmp", "half a sa".to_utf8_buffer())
	check(SaveGame.all().filter(func(p: String) -> bool: return p.begins_with(SaveGame.DIR)) == [path], "an unfinished file is not in the list of saves")
	DirAccess.remove_absolute(path + ".tmp")
	DirAccess.rename_absolute(path, path + SaveGame.ASIDE)  # the game stopped while the new save took the old one's place
	check(path in SaveGame.all() and float(SaveGame.read(path)["gold"]) == 2.0, "a save that had stepped aside comes back")

	var whole := FileAccess.get_file_as_bytes(path)
	check(SaveGame.head(path)["ok"], "the whole file is fine")
	for share in [0.02, 0.5, 0.999]:
		spill(path, whole.slice(0, int(whole.size() * share)))
		check(not SaveGame.head(path)["ok"] and SaveGame.read(path).is_empty(), "cut off at %.1f%% it is no save" % (share * 100))
	var d: Dictionary = JSON.parse_string(whole.get_string_from_utf8().get_slice("\n", 1))
	var raw := Marshalls.base64_to_raw(d["terrain"]).decompress(w.terrain.size(), FileAccess.COMPRESSION_ZSTD)
	for bad in ["", "AAAA", d["terrain"].left(400), Marshalls.raw_to_base64(raw.slice(9).compress(FileAccess.COMPRESSION_ZSTD))]:
		d["terrain"] = bad
		spill(path, JSON.stringify(d).to_utf8_buffer())
		check(SaveGame.read(path).is_empty(), "damaged terrain of %d letters is refused" % bad.length())
	DirAccess.remove_absolute(path)


## A loaded game shows its own people at once, and none of the last game's money, though it may still be paused.
func _figures(w: World) -> void:
	var e := Economy.new(w)
	var spots := w.island.keys().filter(func(h: Vector2i) -> bool: return w.island[h] == 1 and w.check("house", h, 0) == "")
	w.place("house", spots[0], 0)["residents"] = 5.0
	w.place("mill", spots[-1], 0)
	var d := SaveGame.pack(w, e, [])
	e.income = 99.0
	e.army_upkeep = 12.0
	e.fleet_upkeep = 25.0
	e.drafted = {0: {1: 4}}
	SaveGame.restore(d, w, e)
	check(e.income == 0.0 and e.army_upkeep == 0.0 and e.fleet_upkeep == 0.0, "the last game's income is gone")
	check(e.isle(1).have == {1: 5} and e.isle(1).need.size() == 1, "people and jobs are counted: %s, %s" % [e.isle(1).have, e.isle(1).need])


func _init() -> void:
	Ship.SLOT = 20  # its own number, whatever the rules sheet says
	# --- generated map: three islands with different fertility, joined by sea ---
	var w := World.new()
	w.load_types()
	w.generate(42, 277, 135)
	var land := [0, 0, 0, 0, 0, 0, 0, 0]
	for h in w.island:
		land[w.island[h]] += 1
	check(land[0] > 1200 and land[1] > 600 and land[2] > 80, "all three islands have land: %s" % [land])
	var naxos_hex: Vector2i = w.island.keys().filter(func(h): return w.island[h] == 1 and w.terrain[h] == World.T.GRASS)[0]
	check(w.check("farm", naxos_hex, 0).ends_with("has no grain"), "no grain farms on Naxos")

	var sea := Sea.new(w)
	var west := Tile.from_plane(Vector2(10, w.plane_size().y - 10))
	var east := Tile.from_plane(Vector2(w.plane_size().x - 10, 10))
	check(sea.path(west, east).size() > 100, "ships can sail across the whole map")

	# an island with a one-hex lake in the middle: the lake is not part of the sea
	var lw := World.new()
	lw.fill(9, 9, World.T.DEEP)
	for h: Vector2i in lw.terrain:
		var c := h.x
		if c in range(2, 7) and h.y in range(2, 7):
			lw.terrain[h] = World.T.GRASS
	var lake := Vector2i(4, 4)
	lw.terrain[lake] = World.T.SHALLOW
	var lsea := Sea.new(lw)
	check(not lsea.has(lake), "inland lake is not sea")
	check(lsea.has(Vector2i.ZERO), "open water is sea")

	# --- trade between two islands ---
	var t := World.new()
	t.load_types()
	t.fill(12, 6, World.T.GRASS)
	t.islands.append({"name": "Other", "fertility": []})
	for h in t.island:
		if h.x >= 6:
			t.island[h] = 1
	var a := t.add("warehouse", [Vector2i(0, 0)] as Array[Vector2i])
	var b := t.add("warehouse", [Vector2i(8, 0)] as Array[Vector2i])
	check(a["island"] == 0 and b["island"] == 1, "warehouses on different islands")
	var e := Economy.new(t)
	e.isle(0).stock["fish"] = 30.0
	e.isle(0).stock["wood"] = 100.0
	var ship := Ship.new()
	ship.stops = [a, b]
	ship.set_aboard(0, "fish", 40)
	ship.set_aboard(0, "wood", 40)
	e.trade(ship, 0)
	check(ship.cargo["fish"] == 30.0 and ship.cargo["wood"] == 20.0, "30 fish fill two slots, wood the third: %s" % ship.cargo)
	check(ship.used_slots() == ship.slots() and ship.room("wood") == 0.0 and ship.room("fish") == 10.0, "the hold is full, the fish slot has room")
	check(e.isle(0).stock["fish"] == 0.0, "fish left island A")
	e.trade(ship, 1)
	check(e.isle(1).stock.get("fish", 0.0) == 30.0 and e.isle(1).stock.get("wood", 0.0) == 20.0, "fish and wood arrived on island B")
	check(ship.carried() == 0.0, "ship unloaded everything")

	ship.cargo = {"fish": 10.0}
	e.isle(1).stock["fish"] = e.capacity(1) + 20.0
	e.trade(ship, 1)
	check(ship.cargo["fish"] == 10.0 and e.isle(1).stock["fish"] == e.capacity(1) + 20.0, "an overfull harbour takes nothing and gives nothing back")
	ship.cargo = {}
	e.isle(1).stock["fish"] = 30.0

	# --- a 3-stop route: fish loaded at stop 1 stays aboard at stop 2 and is unloaded at stop 3 ---
	var c := t.add("warehouse", [Vector2i(4, 2)] as Array[Vector2i])
	ship.add_stop()
	ship.stops[2] = c
	ship.plans = [Ship.new_plan(), Ship.new_plan(), Ship.new_plan()]
	ship.set_aboard(0, "fish", 20)
	ship.set_ashore(2, "fish", Ship.ALL)
	e.isle(0).stock["fish"] = 10.0
	e.trade(ship, 0)
	e.trade(ship, 1)
	check(ship.cargo.get("fish", 0.0) == 10.0, "fish stays aboard at stop 2")
	e.trade(ship, 2)
	check(ship.carried() == 0.0, "fish unloaded at stop 3")
	ship.remove_stop()
	check(ship.stops.size() == 2 and ship.plans.size() == 2 and not ship.lands("fish"), "removing stop 3 drops its plan")
	ship.stops[1] = b
	ship.set_ashore(1, "fish", Ship.ALL)

	# --- save and load round trip ---
	e.gold = 1234.0
	e.isle(1).stock["wool"] = 7.0
	e.isle(0).stock["fish"] = 5.0
	e.isle(0).supply = {1: {"fish": 0.75}}
	var path := "user://test_save.json"
	check(SaveGame.write(w, e, [ship], path) == "", "save written")
	w.add("house", [w.island.keys()[0]] as Array[Vector2i])
	check(SaveGame.write(w, e, [], path) == "", "save with a building written")
	var d := SaveGame.read(path)
	check(not d.is_empty(), "save can be read back")
	var w2 := World.new()
	w2.load_types()
	var e2 := Economy.new(w2)
	SaveGame.restore(d, w2, e2)
	check(w2.buildings.size() == 1 and w2.buildings[0]["type"] == "house", "building restored")
	check(e2.gold == 1234.0 and e2.isle(1).stock.get("wool") == 7.0, "gold and stock restored")
	var home := {"tier": 1, "island": 0}
	check(is_equal_approx(e2.need_met(home, "fish"), 0.75), "the houses are as well supplied as before: %s" % e2.need_met(home, "fish"))
	d.erase("supply")
	SaveGame.restore(d, w2, e2)
	check(e2.need_met(home, "fish") == 1.0 and e2.need_met(home, "olives") == 0.0, "an older save: what is in storage counts as met")
	check(w2.terrain == w.terrain, "terrain restored")
	check(str(d["terrain"]).length() < w.terrain.size(), "terrain is packed")
	var old := d.duplicate(true)
	old["version"] = 5
	var chars := PackedStringArray()
	for h in w.terrain:
		chars.append(str(w.terrain[h]))
	old["terrain"] = "".join(chars)
	var old_path := "user://test_save_v5.json"
	var of := FileAccess.open(old_path, FileAccess.WRITE)
	of.store_string(JSON.stringify(old))
	of.close()
	var d5 := SaveGame.read(old_path)
	check(not d5.is_empty(), "a version-5 save still loads")
	var w5 := World.new()
	w5.load_types()
	SaveGame.restore(d5, w5, Economy.new(w5))
	check(w5.terrain == w.terrain, "a version-5 string save restores terrain")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old_path))
	check(SaveGame.read("user://does_not_exist.json").is_empty(), "missing save is reported as empty")

	_broken_saves(w, e)
	_figures(w)

	# field owners: each field keeps the index of its own farm, then the same farms after a load
	var ow := World.new()
	ow.load_types()
	ow.fill(16, 8, World.T.GRASS)
	var farm_a := ow.add("farm", ow.footprint("farm", Vector2i(0, 0), 0))
	var farm_b := ow.add("farm", ow.footprint("farm", Vector2i(8, 0), 0))
	ow.add("house", ow.footprint("house", Vector2i(4, 4), 0))
	var field_a := ow.add("wheatfield", [Vector2i(0, 3)] as Array[Vector2i])
	var field_b := ow.add("wheatfield", [Vector2i(8, 3)] as Array[Vector2i])
	field_a["owner"] = farm_a
	field_b["owner"] = farm_b
	var eo := Economy.new(ow)
	eo.gold = 50.0
	var packed_o := SaveGame.pack(ow, eo, [])
	check(int(packed_o["buildings"][ow.buildings.find(field_a)].get("owner", -1)) == ow.buildings.find(farm_a), "a field is packed as its farm's index")
	check(int(packed_o["buildings"][ow.buildings.find(field_b)].get("owner", -1)) == ow.buildings.find(farm_b), "the other field keeps the other farm")
	var owner_path := "user://test_save_owners.json"
	check(SaveGame.write(ow, eo, [], owner_path) == "", "owner save written")
	var ow2 := World.new()
	ow2.load_types()
	var eo2 := Economy.new(ow2)
	SaveGame.restore(SaveGame.read(owner_path), ow2, eo2)
	check(eo2.gold == 50.0, "gold restored with the fields")
	for k in ow2.buildings.size():
		if ow2.buildings[k]["type"] == "wheatfield":
			var want: int = int(packed_o["buildings"][k]["owner"])
			check(ow2.buildings[k].has("owner") and is_same(ow2.buildings[k]["owner"], ow2.buildings[want]), "field %d belongs to farm %d after the load" % [k, want])
	SaveGame.write_soon(ow, eo, [], "user://test_save_soon.json")
	check(float(SaveGame.read("user://test_save_soon.json").get("gold", 0.0)) == 50.0, "a save written on a worker can be read once it is done")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(owner_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_save_soon.json"))

	ship.free()
	print("tests: %d failure(s)" % failures)
	quit(failures)
