extends SceneTree
## The small map: all islands on it, those that are settled in the colour of their player, a click goes there; and the
## colours of two players. python tests/run.py minimap

const Net := preload("res://scripts/net.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	for map: Dictionary in [{}, World.map_of({"seed": 7, "size": 0, "island_size": 1, "fertile": 1, "variety": 1, "shape": 0})]:
		World.next = {"map": map, "sandbox": true}
		var g: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		for f in 900:
			if g.is_processing():
				break
			await process_frame
		var w: World = g.world
		var m: Control = g.hud.map
		for f in 60:
			await process_frame
		check(m.visible and m._row >= m._img.get_height(), "the map is drawn")
		var box: Rect2 = m.get_global_rect()
		var screen: Vector2 = g.hud.play.size
		check(box.position.x < 20.0 and not box.intersects(g.hud.bar.row.get_global_rect()) and box.end.y < screen.y - 8.0 and box.end.y > screen.y * 0.75, "bottom left, clear of the bar: %s in %s" % [box, screen])
		check(box.size.x < 270.0 and box.size.y < 200.0, "and small: %s" % box.size)
		var free := range(w.islands.size()).filter(func(i: int) -> bool: return w.owner(i) == "")[0] as int
		for i in w.islands.size():  # each island is there: its number under its middle, or near it
			var p: Vector2 = m.to_map(w.islands[i]["center"]) * 2.0
			var there := false
			for dx in range(-3, 4):
				for dy in range(-3, 4):
					there = there or roundi(m._img.get_pixelv(Vector2i(p) + Vector2i(dx, dy)).a * 255.0) == i + 1
			check(there, "%s is on it" % w.islands[i]["name"])
		check(m._owned[0] == g.colour_of("player") and m._owned[free].a == 0.0, "ours has our colour, a free one none")
		w.claim_island(free, "rival")
		await process_frame
		check(m._owned[free] == g.colour_of("rival") and m._owned[free] != m._owned[0], "the other player's has theirs")
		# a click goes there
		m._go_there(m.marks.position + m.to_map(w.islands[free]["center"]))
		var at: Vector3 = g.rig.ground_at(screen * 0.5)
		check(Vector2(at.x, at.z).distance_to(w.islands[free]["center"]) < 8.0, "a click on the map goes there: %s, %s" % [at, w.islands[free]["center"]])
		# our own colour: the soldiers wear it, and take it off again
		var s: Squad = g._make_squad("hoplites", w.islands[0]["center"], "player")
		check(s.livery.is_empty(), "red is what they wear anyway")
		w.colour = 2
		g.recolour()
		await process_frame
		check(s.livery == Net.livery(2) and m._owned[0] == Net.COLOURS[2][1], "in green, on the map too")
		w.colour = 0
		g.recolour()
		check(s.livery.is_empty(), "and back")
		var d := SaveGame.pack(w, g.economy, [], g.army)
		check(d["colour"] == 0 and d["rival_colour"] == 1, "a save keeps the colours")
		g.queue_free()
		await process_frame
	check(Net.free_colour(3, 3) == 4 and Net.free_colour(3, 1) == 3 and Net.free_colour(5, 5) == 0, "nobody has the other's colour")
	print("tests: %d failure(s)" % failures)
	quit(failures)
