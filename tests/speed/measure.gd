extends SceneTree
## Measures how smooth the late game runs (tests/speed.py starts it): the real game in its window, with the town of town.gd.
## Every part writes one line of JSON: frames from start to start, the scripts' share, the graphics card's.
## Run: godot --path . --resolution 1920x1080 --script res://tests/speed/measure.gd -- <save> [part,part...] [seconds]

const PARTS := ["zoom", "fast", "move", "build", "panels", "mouse", "save", "sail", "fight", "grow"]

## Runs after everything else in a frame, and says when that was.
class Last:
	extends Node
	var at := 0

	func _process(_dt: float) -> void:
		at = Time.get_ticks_usec()

var g: Node
var w: World
var last := Last.new()
var frames: Array = []  # of the part that runs: [whole frame, scripts, 3D on the graphics card, 3D on the processor, the second fell into it]
var began := 0
var drawn := 0
var _taking := false
var _tick_seen := 0.0
var _seconds := 6.0
var _home := Vector2.ZERO


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var parts: PackedStringArray = args[1].split(",") if args.size() > 1 and args[1] != "all" else PackedStringArray(PARTS)
	if args.size() > 2:
		_seconds = float(args[2])
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)  # keys typed elsewhere must not move the camera
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]))
	var t := Time.get_ticks_msec()
	World.next = SaveGame.way_to(args[0])
	if World.next.is_empty():
		push_error("no save for this version at " + args[0])
		quit(1)
		return
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	while not g.is_processing():
		await process_frame
	say({"part": "load", "ms": Time.get_ticks_msec() - t, "static_mb": mb(Performance.MEMORY_STATIC), "video_mb": mb(Performance.RENDER_VIDEO_MEM_USED)})
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	seed(7)
	w = g.world
	Settings.pick("autosave", 0)  # only when it is measured
	last.process_priority = 100000
	root.add_child(last)
	process_frame.connect(_frame)
	RenderingServer.viewport_set_measure_render_time(g.rig.view.get_viewport_rid(), true)
	_home = Vector2(g.rig.position.x, g.rig.position.z)
	var towns := {}
	for b: Dictionary in w.buildings:
		towns[b["island"]] = towns.get(b["island"], []) + [b]
	var most: int = towns.keys().reduce(func(a: int, b: int) -> int: return b if towns[b].size() > towns[a].size() else a)
	var mid := Vector2.ZERO
	for b: Dictionary in towns[most]:
		mid += Tile.center(b["tiles"])
	_home = mid / towns[most].size()
	g.look(_home, 40.0)
	g.set_speed(1.0)
	await wait(4.0)  # shaders, carriers on their way, the Telchines
	say({"part": "scene", "telchines": g.telchines.ours().size(), "lair": g.telchines.alive(), "wrecks": g.places.wrecks().size(), "carriers": g.logistics.carriers.size(), "buildings": w.buildings.size(), "ships": g.fleet.ships.size(), "squads": g.army.squads.size(), "nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)})
	for p in parts:
		await call("_" + p)
	quit()


func say(d: Dictionary) -> void:
	print("SPEED ", JSON.stringify(d))


static func mb(what: Performance.Monitor) -> float:
	return snappedf(Performance.get_monitor(what) / 1048576.0, 0.1)


func wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < until:
		await process_frame


func _frame() -> void:
	var now := Time.get_ticks_usec()
	if _taking and began:
		var vp: RID = g.rig.view.get_viewport_rid()
		frames.append([(now - began) / 1000.0, (last.at - began) / 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.viewport_get_measured_render_time_cpu(vp), g._second == 1])
	began = now


func start() -> void:
	frames = []
	_taking = true


## Ends the taking and says how it was.
func done(part: String, what: String, more := {}) -> void:
	_taking = false
	var out := {"part": part, "what": what, "n": frames.size()}
	for k in 4:
		var all: Array = frames.map(func(f: Array) -> float: return f[k])
		all.sort()
		var n := all.size()
		if n:
			out[["frame", "script", "gpu", "cpu3d"][k]] = [at(all, 0.5), at(all, 0.95), at(all, 0.99), snappedf(all[-1], 0.1)]
	var seconds: Array = frames.filter(func(f: Array) -> bool: return f[4]).map(func(f: Array) -> float: return f[1])
	seconds.sort()
	if seconds:
		out["second"] = [at(seconds, 0.5), snappedf(seconds[-1], 0.1)]
	out["over33"] = frames.filter(func(f: Array) -> bool: return f[0] > 33.3).size()
	out["over17"] = frames.filter(func(f: Array) -> bool: return f[0] > 16.7).size()
	out["draws"] = RenderingServer.viewport_get_render_info(g.rig.view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	out["shadow_draws"] = RenderingServer.viewport_get_render_info(g.rig.view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	out["tris"] = RenderingServer.viewport_get_render_info(g.rig.view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	out["shadow_tris"] = RenderingServer.viewport_get_render_info(g.rig.view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	out.merge(more)
	say(out)


static func at(sorted: Array, share: float) -> float:
	return snappedf(sorted[mini(int(sorted.size() * share), sorted.size() - 1)], 0.1)


# --- the parts ---------------------------------------------------------------------------

func _zoom() -> void:
	for d: float in [14.0, 40.0, 63.0, 160.0, 320.0]:
		g.look(_home, d)
		await wait(0.7)
		start()
		await wait(_seconds)
		done("zoom", str(int(d)))


## The fastest the game goes.
func _fast() -> void:
	g.set_speed(g.hud.speed_buttons.keys().max())
	for d: float in [40.0, 160.0]:
		g.look(_home, d)
		await wait(0.7)
		start()
		await wait(_seconds)
		done("fast", "x%d at %d" % [int(g.speed), int(d)])
	g.set_speed(1.0)


func _move() -> void:
	for d: float in [40.0, 160.0]:
		g.look(_home, d)
		await wait(0.7)
		start()
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < _seconds * 1000.0:
			var a := (Time.get_ticks_msec() - t0) / 1000.0 / _seconds * TAU
			var p := _home + Vector2(sin(a), 1.0 - cos(a)) * d * 1.2
			g.rig.position = Vector3(p.x, 0, p.y)
			await process_frame
		done("move", "over the town at %d" % int(d))
	g.look(_home, 14.0)
	await wait(0.5)
	start()
	for goal: float in [320.0, 14.0, 320.0, 14.0]:
		var dir := 1.15 if goal > 100.0 else 1.0 / 1.15
		while (g.rig._dist_goal < goal) if dir > 1.0 else (g.rig._dist_goal > goal):
			g.rig._zoom(dir, root.get_visible_rect().size * 0.5)
			await wait(0.05)
		await wait(0.3)
	done("move", "zooming in and out")
	start()
	for k in 12:  # from town to town, as with a click on the small map
		var h: Dictionary = g.conquest.ours[k % g.conquest.ours.size()]
		g.look(w.gate(h), 40.0)
		await wait(0.4)
	done("move", "jumping from town to town")


## Calls something in one frame and watches this one and those after it.
func event(part: String, what: String, act: Callable, seconds := 0.6) -> void:
	await wait(0.35)
	var until := Time.get_ticks_msec() + 1500  # the clock stands still behind the game menu
	while (g._second != 0 or g.clock > 0.25) and Time.get_ticks_msec() < until:  # not in the frame of the once-a-second work, or with its other parts
		await process_frame
	await process_frame
	start()
	var t := Time.get_ticks_usec()
	act.call()
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	await wait(seconds)
	done(part, what, {"call": snappedf(ms, 0.1)})


## Free tiles for a building by the town.
func room(id: String, n := 1, gap := 3) -> Array:
	var out := []
	for h: Vector2i in Tile.within(Tile.from_plane(_home), 45):
		if out.size() >= n:
			break
		for rot in (4 if w.types[id].has("requires") else 1):
			if w.check(id, h, rot).is_empty() and out.all(func(o: Array) -> bool: return Tile.distance(o[0], h) >= gap):
				out.append([h, rot])
				break
	return out


func put(id: String, at_: Array) -> void:
	g._add_view(w.place(id, at_[0], at_[1]))


func _build() -> void:
	g.economy.sandbox = true
	g.look(_home, 40.0)
	await wait(0.7)
	for k in 3:
		var at_: Array = room("house")
		await event("build", "a house", func() -> void: put("house", at_[0]))
		await event("build", "pulling it down", func() -> void:
			var b := w.remove_at(at_[0][0])
			b["node"].queue_free())
	for id: String in ["sculptor", "smelter", "parchment", "architects", "goats"]:
		var at_: Array = room(id)
		if at_:
			await event("build", "the first " + id, func() -> void: put(id, at_[0]))
	var up: Array = w.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "house" and b["tier"] < 3 and Tile.distance(b["tiles"][0], Tile.from_plane(_home)) < 25)
	for k in mini(6, up.size()):
		var b: Dictionary = up[k * (up.size() / 6)]
		await event("build", "a house moves up to tier %d" % (b["tier"] + 1), func() -> void: g.upgrade_house(b))
	for id: String in ["path", "wall"]:
		var from: Vector2i = room("house", 1)[0][0]
		var best := from
		for h: Vector2i in Tile.within(from, 24):
			if Tile.distance(h, from) == 20 and w.check(id, h, 0).is_empty():
				best = h
				break
		g.set_tool(id)
		g.hover = from
		g._apply()
		await event("build", "a %s of 20 tiles" % id, func() -> void:
			g.hover = best
			g._apply())
		g.set_tool("")
	g.economy.sandbox = false


func _panels() -> void:
	g.look(_home, 40.0)
	await wait(0.7)
	for id: String in ["house", "warehouse", "farm", "bakery", "temple", "barracks", "shipwright", "storehouse"]:
		var list: Array = w.of_type(g.current_island(), id)
		if list:
			await event("panels", "picking a " + id, func() -> void:
				g._select_none()
				g.selected = list[0]
				g._selection_changed())
	await event("panels", "nothing picked", func() -> void: g._select_none())
	await event("panels", "picking a ship", func() -> void:
		g.fleet.selected_ship = g.fleet.own_ships()[0]
		g._selection_changed())
	g._select_none()
	await event("panels", "the building menu", func() -> void: g.hud.bar.toggle_menu())
	await event("panels", "the building menu away", func() -> void: g.hud.bar.toggle_menu())
	for e: Array in [["production", g.hud.production], ["trade", g.hud.trade]]:
		await event("panels", "opening " + e[0], func() -> void: e[1].toggle())
		start()
		await wait(3.0)
		done("panels", e[0] + " stays open")
		await event("panels", "closing " + e[0], func() -> void: e[1].toggle())
	for page: String in ["", "save", "load", "settings"]:
		await event("panels", "game menu " + page, func() -> void: g.hud.menu.open(page) if page else g.hud.menu.open())
	g.hud.menu.close()
	g.set_speed(1.0)


## The mouse moves over the town, with nothing in hand and with a building.
func _mouse() -> void:
	g.look(_home, 40.0)
	g.economy.sandbox = true
	for tool: String in ["", "house", "bakery", "farm", "path", "wall"]:
		g.set_tool(tool)
		if tool in ["path", "wall"]:
			g.hover = room("house", 1)[0][0]
			g._apply()
		await wait(0.4)
		start()
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 4000:
			var a := (Time.get_ticks_msec() - t0) / 1000.0
			var ev := InputEventMouseMotion.new()
			ev.position = Vector2(960 + sin(a * 1.7) * 420, 480 + sin(a * 2.3) * 260)
			ev.global_position = ev.position
			Input.parse_input_event(ev)
			await process_frame
		done("mouse", "over the town with " + (tool if tool else "nothing") + " in hand")
	g.set_tool("")
	g.economy.sandbox = false


func _save() -> void:
	g.look(_home, 40.0)
	Settings.pick("autosave", 300)
	for k in 3:
		await event("save", "autosave", func() -> void: g.autosave_clock = 1e6, 1.5)
	Settings.pick("autosave", 0)


## Ships look for a way: across the whole map, and a fleet at once.
func _sail() -> void:
	g.look(_home, 160.0)
	var own: Array = g.fleet.own_ships()
	var far: Array = g.conquest.ours.map(func(b: Dictionary) -> Vector2: return w.gate(b))
	far.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(own[0].plane_pos()) > b.distance_to(own[0].plane_pos()))
	for k in 3:
		var q: Vector2 = Tile.to_plane(g.sea.dock(w.occupant[Tile.from_plane(far[k])])) if w.occupant.has(Tile.from_plane(far[k])) else far[k]
		await event("sail", "a ship is sent far off", func() -> void:
			g.fleet.selected_ship = own[0]
			g.fleet.order_ship(own[0], Vector3(q.x, 0, q.y)))
	g._select_none()
	start()
	await wait(20.0)
	done("sail", "twenty seconds of ships on their routes")


func _fight() -> void:
	var mine: Array = g.own_squads()
	if mine.is_empty():
		return
	g.look(mine[0].plane_pos(), 26.0)
	g.selected_squads.assign(mine)
	g._selection_changed()
	await wait(1.0)
	await event("fight", "it begins", func() -> void: g.practice_fight(), 1.0)
	start()
	await wait(20.0)
	done("fight", "%d squads against as many" % mine.size(), {"foes": g.army.squads.size() - g.own_squads().size()})
	g._select_none()
	start()
	await wait(10.0)
	done("fight", "ten seconds later", {"foes": g.army.squads.size() - g.own_squads().size()})


## A long game at the fastest speed: does anything pile up?
func _grow() -> void:
	g.look(_home, 63.0)
	g.set_speed(g.hud.speed_buttons.keys().max())
	for minute in 6:
		start()
		await wait(60.0)
		done("grow", "minute %d" % (minute + 1), {"static_mb": mb(Performance.MEMORY_STATIC), "video_mb": mb(Performance.RENDER_VIDEO_MEM_USED), "nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			"objects": Performance.get_monitor(Performance.OBJECT_COUNT), "orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), "carriers": g.logistics.carriers.size(), "paths": g.logistics._paths.size()})
	g.set_speed(1.0)
