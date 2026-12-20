extends SceneTree
## The tree models: every kind in its forms and three versions, within their limits.
## Run: godot --headless --path . --script res://tests/test_trees.gd   (exit code = number of failures)

const Trees := preload("res://scripts/trees.gd")
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	check(Trees.forms().keys().size() == 9 and Trees.KINDS.keys().all(func(k: String) -> bool: return Trees.forms().has(k)), "nine kinds, all with forms")
	for kind: String in Trees.KINDS:
		check(Trees.count(kind) >= 3, "%s has three forms or more" % kind)
		for form in Trees.count(kind):
			var tops := []
			for far in 3:
				var m := Trees.mesh(kind, form, far)
				var n := m.surface_get_array_len(0) / 3
				check(n > 0 and n <= Trees.MOST[far], "%s %d version %d has %d triangles" % [kind, form, far, n])
				for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					if not v.is_finite():
						check(false, "%s %d version %d has a broken corner" % [kind, form, far])
						break
				tops.append(m.get_aabb().end.y)
			check(absf(tops[0] - tops[1]) < 0.35 and absf(tops[0] - tops[2]) < 0.6, "%s %d keeps its height in the distance: %s" % [kind, form, tops])
			if form == Trees.count(kind) - 1:
				check(tops[0] <= 1.2, "the young %s is low: %.2f" % [kind, tops[0]])
			else:
				check(tops[0] >= 1.2 and tops[0] <= 3.2, "%s %d is as tall as a tree: %.2f" % [kind, form, tops[0]])
	await _on_the_land()
	print("tests: %d failure(s)" % failures)
	quit(failures)


## How many trees of a block there are, tall ones or young ones.
func many(chunk: TerrainChunk, young: bool) -> int:
	var found := 0
	for name: String in chunk._things:
		if name.begins_with("tree:") and chunk._is_young(name) == young:
			found += chunk._things[name][0].multimesh.instance_count
	return found


func _on_the_land() -> void:
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	while not g.is_processing():
		await process_frame
	g.set_process(false)
	var w: World = g.world
	var kinds := {}
	for chunk: TerrainChunk in g.chunks.values():
		for name: String in chunk._things:
			check(not name in ["plant:pine", "plant:oak", "plant:cypress", "plant:olive"], "no old trees left")
			if name.begins_with("tree:"):
				kinds[name.get_slice(":", 1).rstrip("0123456789")] = true
				check(chunk._things[name].size() == 3, "%s has its three versions" % name)
	check(kinds.size() == 9, "all nine kinds grow on the islands: %s" % [kinds.keys()])
	# a house in the middle of a wood
	for chunk: TerrainChunk in g.chunks.values():
		for h in chunk.tiles:
			if Tile.within(h, 2).all(func(o: Vector2i) -> bool: return o in chunk.tiles and w.terrain.get(o) == World.T.FOREST) and w.check("house", h, 0).is_empty():
				var tall := many(chunk, false)
				var young := many(chunk, true)
				var b := w.place("house", h, 0)
				chunk.rebuild()
				check(chunk._beside(h + Vector2i(-2, 0)) and not chunk._beside(h + Vector2i(-3, 0)), "two tiles round a house are kept low")
				check(many(chunk, false) < tall - 5 and many(chunk, true) > young, "low trees stand round a house: %d tall of %d, %d young of %d" % [many(chunk, false), tall, many(chunk, true), young])
				var low := many(chunk, false)
				w.remove_at(h)
				chunk.rebuild()
				check(many(chunk, false) > low, "the tall trees round it are back when it is gone (those felled for it are not)")
				return
	check(false, "there is a wood to build in")
