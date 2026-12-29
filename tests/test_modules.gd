extends SceneTree
## Run: godot --headless --script res://tests/test_modules.gd   (exit code = number of failures)
## Fields, orchards, pastures and forest around producers.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


## Whatever the sheet says, the farms here work 6 fields within 6 tiles.
func small_farms(w: World) -> void:
	w.types["farm"]["area"].merge({"tiles": 6, "radius": 6}, true)


func _init() -> void:
	var w := World.new()
	w.load_types()
	small_farms(w)
	w.fill(40, 40, World.T.GRASS)
	var e := Economy.new(w)
	var s := e.isle(0)
	s.have[1] = 99

	# a farm without fields does nothing
	var farm := w.place("farm", Vector2i(10, 10), 0)
	check(w.area_tiles(farm) == Vector2i(0, 6), "new farm has 0 of 6 fields")
	e._produce(farm, s, 10.0)
	check(farm["progress"] == 0.0 and farm["status"] == "Needs more fields (0/6)", "no fields, no grain: %s" % farm["status"])

	# fields must be close to a farm
	check(w.check("wheatfield", Vector2i(5, 35), 0).begins_with("Must be within 6 tiles"), "field far from a farm is refused")
	var placed := 0
	for h in Tile.within(w.hub(farm), 3):
		if placed < 3 and w.check("wheatfield", h, 0) == "":
			w.place("wheatfield", h, 0)
			placed += 1
	check(w.area_tiles(farm).x == 3, "3 fields counted")
	e._produce(farm, s, 15.0)
	var cycle: float = w.types["farm"]["produce"]["cycle"]  # from gamerules.cfg
	check(is_equal_approx(farm["progress"], 15.0 / cycle * 0.5), "half the fields: half speed (15 s of a %d s cycle at 50%%), got %s" % [cycle, farm["progress"]])

	# orchards use 2-hex patches
	var grove := w.place("olivegrove", Vector2i(25, 10), 0)
	for h in Tile.within(w.hub(grove), 4):
		if w.check("olivepatch", h, 0) == "":
			w.place("olivepatch", h, 0)
	check(w.area_tiles(grove).x >= 8, "olive grove filled with patches: %s" % w.area_tiles(grove))

	# lumberjacks count natural forest as well as planted trees
	var lj := w.place("lumberjack", Vector2i(10, 25), 0)
	check(w.area_tiles(lj).x == 0, "no forest yet")
	for h in Tile.within(w.hub(lj), 4):
		if not w.occupant.has(h):
			w.terrain[h] = World.T.FOREST
	w.gen += 1  # terrain painted by hand: claims stay cached until gen moves
	check(w.area_tiles(lj).x >= 12, "natural forest counts: %s" % w.area_tiles(lj))
	w.place("trees", Tile.within(w.hub(lj), 6).filter(func(h): return not w.occupant.has(h) and w.terrain[h] == World.T.GRASS)[0], 0)
	check(w.area_tiles(lj).x >= 13, "planted trees count too")

	# a patch of forest serves one lumberjack: a second one beside it gets only what is left
	check(w.area_tiles(lj).x == 24, "lumberjack works 24 forest hexes: %s" % w.area_tiles(lj))
	var lj2 := w.place("lumberjack", w.hub(lj) + Vector2i(5, 0), 0)
	var mine := w.claim(lj)
	var theirs := w.claim(lj2)
	check(mine.size() == 24, "the older lumberjack keeps its patch")
	check(theirs.all(func(h): return not mine.has(h)), "no hex worked by both")
	w.remove_at(lj["tiles"][0])
	check(w.claim(lj2).size() > theirs.size() or theirs.size() == 24, "the patch frees up when the older one is gone")

	# fields belong to the farm they were placed for: a new farm right beside an old one keeps its own
	var fw := World.new()
	fw.load_types()
	small_farms(fw)
	fw.fill(40, 40, World.T.GRASS)
	var old := fw.place("farm", Vector2i(10, 10), 0)
	for h in Tile.within(fw.hub(old), 6):
		if fw.owned(old) < 6 and h.x < 10 and fw.check("wheatfield", h, 0) == "":
			fw.place("wheatfield", h, 0)
	var nu := fw.place("farm", Vector2i(13, 10), 0)
	var ours: Array[Vector2i] = []
	for h in Tile.within(fw.hub(old), 4):  # the fields nearest the OLD farm, between the two
		if ours.size() < 6 and h.x >= 12 and fw.check("wheatfield", h, 0) == "":
			fw.place("wheatfield", h, 0)
			ours.append(h)
	check(fw.area_tiles(old) == Vector2i(6, 6) and fw.area_tiles(nu) == Vector2i(6, 6), "each farm works its own 6 fields: %s %s" % [fw.area_tiles(old), fw.area_tiles(nu)])
	check(fw.claim(nu).all(func(h): return ours.has(h)), "the new farm's fields stay with it although the old farm is nearer")
	fw.remove_at(nu["tiles"][0])
	check(fw.claim(old).size() == 6, "fields of a torn-down farm are free again, the old one stays at 6")

	# a farm moved off its fields still owns them, so a younger neighbour keeps the unowned tiles
	var mw := World.new()
	mw.load_types()
	small_farms(mw)
	mw.fill(40, 40, World.T.GRASS)
	var older := mw.place("farm", Vector2i(10, 10), 0)
	for h in Tile.within(mw.hub(older), 3):
		if mw.owned(older) < 6 and mw.check("wheatfield", h, 0) == "":
			mw.place("wheatfield", h, 0)
	var younger := mw.place("farm", Vector2i(16, 10), 0)
	var loose: Array[Vector2i] = []
	for h in Tile.within(mw.hub(younger), 3):
		if loose.size() < 4 and mw.check("wheatfield", h, 0) == "":
			var f := mw.place("wheatfield", h, 0)
			f.erase("owner")
			loose.append(h)
	mw.gen += 1
	var younger_before := mw.claim(younger).size()
	check(younger_before > 0, "the younger farm works the unowned fields: %d" % younger_before)
	var far := Vector2i(30, 30)
	check(mw.check_move(older, far, 0) == "", "the older farm can move away")
	mw.move(older, far, 0)
	check(mw.owned(older) == 6, "moved farm still owns its fields")
	check(mw.claim(younger).size() == younger_before, "younger farm keeps the unowned fields after the older one moves: %d" % mw.claim(younger).size())

	# a field moved over to another farm works for that one, and its old farm wants a new one
	var vw := World.new()
	vw.load_types()
	small_farms(vw)
	vw.fill(40, 40, World.T.GRASS)
	var from := vw.place("farm", Vector2i(5, 5), 0)
	var laid := {}
	for h in Tile.within(vw.hub(from), 3):
		if vw.owned(from) < 6 and vw.check("wheatfield", h, 0) == "":
			laid = vw.place("wheatfield", h, 0)
	var to := vw.place("farm", Vector2i(30, 30), 0)
	var goal: Vector2i = Tile.within(vw.hub(to), 3).filter(func(h: Vector2i) -> bool: return vw.check_move(laid, h, 0) == "")[0]
	vw.move(laid, goal, 0)
	check(is_same(laid.get("owner"), to), "the field belongs to the farm it was moved to")
	check(vw.area_tiles(to) == Vector2i(1, 6) and vw.area_tiles(from) == Vector2i(5, 6), "and works for it: %s, the old farm %s" % [vw.area_tiles(to), vw.area_tiles(from)])

	# plateaus: a cliff blocks buildings and roads across it, and quarries fit at its foot
	var g := World.new()
	g.load_types()
	g.fill(30, 30, World.T.GRASS)
	for h: Vector2i in g.terrain:
		g.level[h] = 3 if h.x >= 15 else 0  # a plateau on the east half
		g.shelf[h] = g.level[h]
	var foot := Vector2i(13, 10)
	check(g.cliff(foot + Vector2i(1, 0), foot + Vector2i(2, 0)), "a 3-level step is a cliff")
	check(g.check("house", foot, 0) == "", "a house fits below the cliff")
	check(g.check("lumberjack", foot + Vector2i(1, 0), 0) == "Too steep: a cliff runs through here", "no building across a cliff")
	check(g.road_path(foot, foot + Vector2i(4, 0)).is_empty(), "no road up a sheer cliff")
	check(g.check("stonequarry", foot, 0) == "", "a quarry fits at the foot of an inland cliff")
	check(g.check("stonequarry", foot - Vector2i(6, 0), 0).begins_with("Must be built next to rock"), "but not out on the flat")
	var snap := g.snap("stonequarry", foot - Vector2i(1, 0), false)
	check(snap.size() == 2, "a quarry snaps to the cliff")
	if snap:
		var face := Basis(Vector3.UP, -(snap[1] % 6) * PI / 3.0) * Vector3(1, 0, -0.35)
		check(face.x > 0.7, "its cut face turns to the cliff (east): %s" % face)
		check(g.footprint("stonequarry", snap[0], snap[1]).any(g.by_rock), "and it stands against it")
	var adit := g.snap("tinmine", foot - Vector2i(1, 0), false)
	check(adit.size() == 2 and (Basis(Vector3.UP, -(adit[1] % 6) * PI / 3.0) * Vector3(1, 0, -0.35)).x > 0.7, "a mine snaps to the cliff too")
	g.shelf[foot + Vector2i(2, 0)] = 1
	check(not g.cliff(foot + Vector2i(1, 0), foot + Vector2i(2, 0)), "a gentle plateau side is a slope, not a cliff")

	# trees are no field (user, 2026-12-25): building on them removes them, planting makes the tile forest again
	var t := World.new()
	t.load_types()
	t.fill(30, 30, World.T.GRASS)
	var camp := t.place("lumberjack", Vector2i(8, 8), 0)
	var many := t.buildings.size()
	var spot := Vector2i(12, 8)
	t.place("trees", spot, 0)
	check(t.terrain[spot] == World.T.FOREST and not t.occupant.has(spot) and t.buildings.size() == many, "planting gives forest, not a field")
	check(t.area_tiles(camp).x == 1 and t.check("trees", spot, 0) == "Trees grow here already", "the camp counts it, and it can't be planted twice")
	check(t.check("house", spot, 0) == "", "a house may stand on planted trees")
	t.place("house", spot, 0)
	check(t.terrain[spot] == World.T.GRASS and t.area_tiles(camp).x == 0, "and they are gone")
	t.remove_at(spot)
	check(t.terrain[spot] == World.T.GRASS and t.woods[spot] == false, "for good, also when the house is pulled down")
	t.place("trees", spot, 0)
	check(t.terrain[spot] == World.T.FOREST and t.woods[spot], "until somebody plants there again")
	t.add("trees", [Vector2i(13, 13)] as Array[Vector2i])  # a field of trees from an older save
	check(preload("res://scripts/save_game.gd").root_trees(t).size() == 1 and t.terrain[Vector2i(13, 13)] == World.T.FOREST and t.buildings.size() == many, "planted trees of older saves become forest")

	print("tests: %d failure(s)" % failures)
	quit(failures)
