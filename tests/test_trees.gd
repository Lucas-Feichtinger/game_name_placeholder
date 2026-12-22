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
	check(Trees.forms().keys().size() == 22 and Trees.KINDS.keys().all(func(k: String) -> bool: return Trees.forms().has(k)), "thirteen kinds for the Greek islands and nine for the Jade isles, all with forms")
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


## A signature of sown batches: names, tiles and floats, so a cached resow can be matched to a full sow.
func _sig(all: Dictionary) -> String:
	var names: Array = all.keys()
	names.sort()
	var parts: PackedStringArray = []
	for name: String in names:
		var batch: Wild.Batch = all[name]
		parts.append("%s %s %s" % [name, batch.on, batch.floats])
	return "\n".join(parts)


func _gate_at(all: Dictionary) -> String:
	if not all.has("plant:gate"):
		return ""
	var batch: Wild.Batch = all["plant:gate"]
	return "%s %s" % [batch.on, batch.floats]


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
	check(kinds.size() == 22, "all twenty-two kinds grow on the islands: %s" % [kinds.keys()])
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
				_beside_a_plot(g, w)
				_one_gate(g, w)
				_crops_again(g, w)
				return
	check(false, "there is a wood to build in")
	_crops_again(g, w)


## Where the bushes and rocks of a block stand: "name x z" -> how far over the ground (none of the cliffs').
func _over_ground(chunk: TerrainChunk, w: World) -> Dictionary:
	var out := {}
	for name: String in chunk._things:
		if name.begins_with("rock:cliff") or name.begins_with("rock:spire") or not (name.begins_with("rock:") or name.begins_with("plant:")):
			continue
		var them: MultiMesh = chunk._things[name][0].multimesh
		var f := them.buffer
		for k in range(0, them.instance_count * Wild.FLOATS, Wild.FLOATS):
			out["%s %.3f %.3f" % [name, f[k + 3], f[k + 11]]] = f[k + 7] - w.land.height_at(Vector2(f[k + 3], f[k + 11]))
	return out


## What grows wild beside a house goes up and down with the ground that is drawn to its plot.
func _beside_a_plot(g: Node, w: World) -> void:
	var tried := 0
	var moved := 0
	for chunk: TerrainChunk in g.chunks.values():
		for h in chunk.tiles:
			if tried >= 6 or (h.x + h.y) % 5 or w.level.get(h, 0) < 2 or w.land.rise_at(Tile.to_plane(h) + Vector2(0.8, 0.8), 1.2).length() < 0.3 \
					or not w.check("house", h, 0).is_empty() or not Tile.within(h, 4).all(func(o: Vector2i) -> bool: return o in chunk.tiles):
				continue
			tried += 1
			chunk.rebuild()
			var before := _over_ground(chunk, w)
			var old := w.land.heights.duplicate()
			var b := w.place("house", h, 0)
			w.land.resettle(b["tiles"])
			chunk.rebuild(b["tiles"])
			var after := _over_ground(chunk, w)
			var off := 0
			for key: String in after:
				if before.has(key) and absf(after[key] - before[key]) > 0.01:
					off += 1
			check(off == 0, "bushes and rocks beside a house stand on the ground as before: %d do not" % off)
			moved += 1 if w.land.heights != old else 0
			w.remove_at(h)
			w.land.resettle(b["tiles"])
			chunk.rebuild(b["tiles"])
			check(_over_ground(chunk, w).hash() == before.hash(), "... and go back when it is pulled down")
	check(tried >= 3 and moved == tried, "houses were tried on slopes: %d, %d moved the ground" % [tried, moved])


## A grove over the edge of a block has one gate, whatever is built, moved or pulled down, and in both blocks the same.
func _one_gate(g: Node, w: World) -> void:
	var at := Vector2i.MAX
	var open := func(h: Vector2i) -> bool: return w.terrain.get(h) == World.T.GRASS and not w.occupant.has(h)
	for chunk: TerrainChunk in g.chunks.values():
		for h in chunk.tiles:
			if at == Vector2i.MAX and posmod(h.x, TerrainChunk.SPAN) == 30 and w.island.has(h):
				var all := true
				for x in range(-7, 12):
					for y in range(-1, 5):
						all = all and open.call(h + Vector2i(x, y)) and w.island.get(h + Vector2i(x, y)) == w.island[h]
				if all and w.check("olivegrove", h + Vector2i(-6, 0), 0).is_empty() and w.check("olivegrove", h + Vector2i(8, 0), 0).is_empty():
					at = h
	check(at != Vector2i.MAX, "there is room for a grove over the edge of two blocks")
	if at == Vector2i.MAX:
		return
	var grove: Array[Vector2i] = []
	for x in 5:
		for y in 3:
			grove.append(at + Vector2i(x, y))
			w.add("olivepatch", [at + Vector2i(x, y)] as Array[Vector2i])
	var blocks := {}
	for h in grove:
		blocks[g._chunk_key(h)] = true
	check(blocks.size() == 2, "the grove lies in two blocks: %s" % [blocks.keys()])
	var seen := {}
	var step := func(what: String, changed: Array) -> void:
		# as main.gd does: the blocks round what changed, and those of the groves whose gate moved
		var dirty := {}
		for h: Vector2i in changed + Crops.regated(w, changed):
			for key: Vector2i in blocks:
				if g._chunk_key(h) == key:
					dirty[key] = dirty.get(key, []) + [h]
		for key: Vector2i in dirty:
			g.chunks[key].rebuild(dirty[key])
		var gates := []
		for key: Vector2i in blocks:
			var things: Dictionary = g.chunks[key]._things
			if things.has("plant:gate"):
				var them: MultiMesh = things["plant:gate"][0].multimesh
				var f := them.buffer
				for k in range(0, them.instance_count * Wild.FLOATS, Wild.FLOATS):
					var p := Vector2(f[k + 3], f[k + 11])
					if grove.any(func(h: Vector2i) -> bool: return Tile.to_plane(h).distance_to(p) < 1.6):
						gates.append(p)
						seen[p] = true
		check(gates.size() == 1, "the grove has one gate after %s: %s" % [what, gates])
	step.call("planting it", grove)
	var left := w.place("olivegrove", at + Vector2i(-6, 0), 0)
	step.call("building a farm on its left", left["tiles"])
	var right := w.place("olivegrove", at + Vector2i(8, 0), 0)
	step.call("building one on its right", right["tiles"])
	w.remove_at(left["tiles"][0])
	step.call("pulling down the left one", left["tiles"])
	left = w.place("olivegrove", at + Vector2i(-6, 0), 0)
	w.remove_at(right["tiles"][0])
	step.call("moving it back", left["tiles"] + right["tiles"])
	check(seen.size() >= 2, "the gate goes to the side of the farm: %s" % [seen.keys()])
	w.remove_at(left["tiles"][0])
	for h in grove:
		w.remove_at(h)
	for key: Vector2i in blocks:
		g.chunks[key].rebuild()


## Cached sowing after a field or a grove tile changes must match a full sow, including the grove gate.
func _crops_again(g: Node, w: World) -> void:
	var chunk: TerrainChunk = null
	var spot := Vector2i.MAX
	for ch: TerrainChunk in g.chunks.values():
		for h in ch.tiles:
			if spot != Vector2i.MAX:
				break
			if w.terrain.get(h) != World.T.GRASS or w.occupant.has(h):
				continue
			if Tile.within(h, 4).all(func(o: Vector2i) -> bool: return o in ch.tiles and w.terrain.get(o) == World.T.GRASS and not w.occupant.has(o)):
				chunk = ch
				spot = h
	check(chunk != null, "there is open ground to sow")
	if chunk == null:
		return
	var fields: Array[Vector2i] = []
	for h in chunk.tiles:
		if w.terrain.get(h) == World.T.GRASS and not w.occupant.has(h):
			w.add("wheatfield", [h] as Array[Vector2i])
			fields.append(h)
	check(fields.size() > 20, "the chunk has a field to sow: %d" % fields.size())
	chunk.rebuild()
	var t0 := Time.get_ticks_usec()
	var whole_sow := Crops.sow(w, chunk.tiles)
	var sow_us := Time.get_ticks_usec() - t0
	t0 = Time.get_ticks_usec()
	chunk.rebuild()
	var full_us := Time.get_ticks_usec() - t0
	var extra: Vector2i = fields[0]
	w.remove_at(extra)
	w.add("wheatfield", [extra] as Array[Vector2i])
	t0 = Time.get_ticks_usec()
	var cached := Crops.sow(w, chunk.tiles, [extra], chunk._sown)
	var cached_us := Time.get_ticks_usec() - t0
	t0 = Time.get_ticks_usec()
	chunk.rebuild([extra])
	var part_us := Time.get_ticks_usec() - t0
	print("full sow %.2f ms, cached sow %.2f ms, rebuild full %.2f ms, after a small change %.2f ms" % [sow_us / 1000.0, cached_us / 1000.0, full_us / 1000.0, part_us / 1000.0])
	check(cached_us < sow_us and part_us < sow_us, "a rebuild after a small change is cheaper than a full sow: %.2f ms vs %.2f ms" % [part_us / 1000.0, sow_us / 1000.0])
	var fresh := {}
	var whole := Crops.sow(w, chunk.tiles, [], fresh)
	check(_sig(cached) == _sig(whole) and _sig(whole_sow) != "", "a cached resow matches a full sow after a field tile changes")

	var grove_chunk: TerrainChunk = null
	var farm_at := Vector2i.MAX
	for ch: TerrainChunk in g.chunks.values():
		for h in ch.tiles:
			if farm_at == Vector2i.MAX and w.check("olivegrove", h, 0).is_empty():
				farm_at = h
				grove_chunk = ch
	check(farm_at != Vector2i.MAX and grove_chunk != null, "an olive farm can stand")
	if farm_at == Vector2i.MAX or grove_chunk == null:
		return
	w.place("olivegrove", farm_at, 0)
	var grove: Array[Vector2i] = []
	for h in Tile.within(farm_at, 5):
		if grove.size() < 6 and h in grove_chunk.tiles and w.terrain.get(h, -1) in World.BUILDABLE and not w.occupant.has(h):
			w.add("olivepatch", [h] as Array[Vector2i])
			grove.append(h)
	check(grove.size() >= 3, "an olive grove is sown: %d" % grove.size())
	grove_chunk.rebuild()
	var add := Vector2i.MAX
	for h in Tile.within(farm_at, 6):
		if add == Vector2i.MAX and h in grove_chunk.tiles and w.terrain.get(h, -1) in World.BUILDABLE and not w.occupant.has(h):
			add = h
	check(add != Vector2i.MAX, "the grove can grow by one tile")
	if add == Vector2i.MAX:
		return
	w.add("olivepatch", [add] as Array[Vector2i])
	grove_chunk.rebuild([add])
	cached = Crops.sow(w, grove_chunk.tiles, [add], grove_chunk._sown)
	fresh = {}
	whole = Crops.sow(w, grove_chunk.tiles, [], fresh)
	check(_sig(cached) == _sig(whole), "a cached resow matches a full sow after a grove tile changes")
	check(_gate_at(cached) != "" and _gate_at(cached) == _gate_at(whole), "the grove gate matches a full sow: %s" % _gate_at(cached))
