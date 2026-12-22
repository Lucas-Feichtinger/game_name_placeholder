extends SceneTree
## Villas in the running game: houses move up one by one, the villa is drawn anew each time, a house is pulled down,
## and all of it comes back out of a save.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func drawn(all: Array) -> int:
	return all.filter(func(b: Dictionary) -> bool: return b["node"].get_child(0).mesh != null).size()


func _initialize() -> void:
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	for f in 400:
		if g.is_processing():
			break
		await process_frame
	var w: World = g.world
	var at := Vector2i.MAX
	for h: Vector2i in w.island:
		if w.island[h] == 0 and at == Vector2i.MAX and range(16).all(func(i: int) -> bool: return w.terrain.get(h + Vector2i(i % 4, i / 4)) in World.BUILDABLE and not w.occupant.has(h + Vector2i(i % 4, i / 4)) and absi(w.level[h + Vector2i(i % 4, i / 4)] - w.level[h]) <= 1):
			at = h
	var all := []
	for i in 4:
		var b := w.place("house", at + Vector2i(i % 2, i / 2) * 2, i % 2)
		if w.corner(b) != at + Vector2i(i % 2, i / 2) * 2:
			w.remove_at(b["tiles"][0])
			b = w.place("house", at + Vector2i(i % 2, i / 2) * 2, 0)
		b["tier"] = 2
		g._add_view(b)
		all.append(b)
	for f in 3:
		await process_frame
	check(drawn(all) == 4, "four tier 2 houses, four models")
	for i in 4:
		all[i]["tier"] = 3
		g._on_upgraded(all[i])
		for f in 3:
			await process_frame
		check(w.villa(all[0]).size() == i + 1, "house %d joins: %d" % [i, w.villa(all[0]).size()])
		check(drawn(all) == 4 - i, "one model for the villa, one for each house still outside: %d" % drawn(all))
	check(all.all(func(b: Dictionary) -> bool: return b.has("worker") and is_instance_valid(b["worker"])), "every house has its people")
	var box := AABB()
	for b: Dictionary in all:
		var mi: MeshInstance3D = b["node"].get_child(0)
		if mi.mesh:
			box = mi.global_transform * mi.get_aabb()
	var mid := Tile.to_plane(at) + Vector2(1.5, 1.5) * Tile.SIZE
	check(Vector2(box.get_center().x, box.get_center().z).distance_to(mid) < 0.5, "the villa stands over its four houses: %s %s" % [box.get_center(), mid])
	# out of a save
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.pack(w, g.economy, [])))
	var kept: Array = d["buildings"].filter(func(r: Dictionary) -> bool: return r["type"] == "house" and r.has("villa"))
	check(kept.size() == 4 and kept.all(func(r: Dictionary) -> bool: return r["villa"] == kept[0]["villa"]), "the save knows who lives together")
	# one is pulled down
	var gone: Dictionary = all.pop_back()
	gone["node"].queue_free()
	w.remove_at(gone["tiles"][0])
	for f in 3:
		await process_frame
	check(w.villa(all[0]).size() == 3 and drawn(all) == 1, "three left, still one villa")
	print("tests: %d failure(s)" % failures)
	quit(1 if failures else 0)
