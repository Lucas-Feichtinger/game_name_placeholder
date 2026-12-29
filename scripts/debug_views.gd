extends RefCounted
## The debug pictures: `godot -- --screenshot out.png [--overview|--ship|--close]` builds a sample town, saves a picture and quits.
## main.gd loads this only when --screenshot was asked for; tests use it to put buildings somewhere.

const Fleet := preload("res://scripts/fleet.gd")
const BuildPreview := preload("res://scripts/build_preview.gd")

var game: Node  # main.gd
var world: World
var economy: Economy
var sea: Sea
var army: Army
var rig: CameraRig
var hud: Hud
var fleet: Fleet
var preview: BuildPreview


func _init(g: Node) -> void:
	game = g
	world = g.world
	economy = g.economy
	sea = g.sea
	army = g.army
	rig = g.rig
	hud = g.hud
	fleet = g.fleet
	preview = g.preview


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--screenshot")
	if i < 0 or i + 1 >= args.size():
		return
	if "--views" in args:
		await _shoot_views(args[args.find("--views") + 1], args[i + 1], "--hud" in args)
		return
	if "--start" in args:  # debug: a new game as the player first sees it
		for f in 5:
			await game.get_tree().process_frame
		game.get_viewport().get_texture().get_image().save_png(args[i + 1])
		game.get_tree().quit()
		return
	hud.bar.settle.shut = true  # the sample town has no harbour
	seed(7)
	var east := "--east" in args
	if east:
		rig.set_view(world.islands[3]["center"], 40.0)
	else:
		rig.set_view(world.islands[0]["center"] + Vector2(-8, 18), 32.0)  # the plain: room for a town
	var c := Tile.from_plane(Vector2(rig.position.x, rig.position.z))
	var shown := {}
	for k in 6:
		var b := _place_near("jadehouse" if east else "house", c + Vector2i(-6 + k * 3, -4))
		if not b.is_empty():
			b["tier"] = (11 + k % 3) if east else (1 + k % 5)
			game._on_upgraded(b)
			shown = b
	for x in 20:
		_try("road" if x < 10 else "path", c + Vector2i(x - 8, -2))  # stone road turning into a dirt path
	var ids := ["shrine", "paddy", "bamboo", "bambooworks", "mulberry", "silkworms", "silkweaver", "porcelain", "incensegarden", "incensemaker", "lacquerworks", "jadecarver"] if east 		else ["temple", "agora", "farm", "olivegrove", "sheep", "lumberjack", "weaver", "potter", "toolsmith", "stonemason", "architects", "charcoal", "storehouse"]
	for id in ids:
		var b := _place_near(id, c + Vector2i(randi_range(-10, 10), randi_range(0, 10)))
		_fill_area(b)
		if id == "temple" and not b.is_empty():
			b["god"] = "demeter"
	var dock: Vector2i = sea.tiles.reduce(func(a, b): return b if Tile.distance(b, c) < Tile.distance(a, c) else a)
	var ship := fleet._spawn_ship(dock)
	for t in 30:
		economy.tick(1.0)
	game._update_workers()
	if "--houses" in args:  # a street of Greek houses, tiers 1-5 in two rows
		for b in world.buildings.duplicate():
			if b.has("node"):
				b["node"].queue_free()
			world.remove_at(b["tiles"][0])
		var o := c + Vector2i(20, 6)
		for row in 2:
			for k in 5:
				var hb := {}
				for n in Tile.within(o + Vector2i(k * 3 - row, row * 4), 2):
					hb = _try("house", n, 0)  # rot 0: fronts face the camera
					if not hb.is_empty():
						break
				if not hb.is_empty():
					hb["tier"] = k + 1
					hb["residents"] = 1.0
					game._on_upgraded(hb)
		game._update_workers()
		rig.set_view(Tile.to_plane(o + Vector2i(5, 3)), 21.0)
	elif "--sea-fight" in args:
		var mid := Tile.from_plane(Vector2(472, 108))
		var pirate: Ship = fleet._make_ship("pirate", Tile.to_plane(mid))
		var war := fleet._spawn_ship(mid + Vector2i(2, 0), "warship")
		war.hp = 120
		pirate.hp = 50
		fleet._update_bar(war)
		fleet._update_bar(pirate)
		fleet._spawn_ship(mid + Vector2i(-3, 2))
		rig.set_view(Tile.to_plane(mid + Vector2i(2, 1)), 26.0)
		fleet.selected_ship = war
	elif "--road" in args:  # the road tool: a dirt path built by two clicks each leg, then stone paved over part of it
		var o := c + Vector2i(4, 8)
		economy.isle(world.island[c]).stock["poros"] = 50.0
		for leg in [["path", o, o + Vector2i(9, -6)], ["road", o + Vector2i(0, -3), o + Vector2i(5, -3)]]:  # a path, then stone paved over part of it
			game.set_tool(leg[0])
			for k in [1, 2]:
				var spot: Vector2i = leg[k]
				for n in Tile.within(spot, 4):  # the nearest open ground
					if world.road_ok(n, world.island.get(spot, -1)):
						spot = n
						break
				game.hover = spot
				game._road_click()
		game.set_tool("")  # no preview over the finished roads
		rig.set_view(Tile.to_plane(o + Vector2i(0, -6)), 12.0)
	elif "--harbour" in args or "--carriers" in args:  # a harbour on the nearest coast, carriers at work
		var hb := {}
		for d in 40:
			for n in Tile.within(c, d):
				if not hb.is_empty() or Tile.distance(n, c) != d:
					continue
				var r := preview._harbour_rot(n, 0.6, "--mirror" in args)
				if r >= 0 and world.check("warehouse", n, r).is_empty():
					hb = world.place("warehouse", n, r)
					game._add_view(hb)
		for b in world.buildings:
			if world.types[b["type"]].has("produce"):
				b["held"] = {world.types[b["type"]]["produce"]["out"].keys()[0]: 3.0}
		for k in 40:
			game.logistics.tick(0.1)
		print("carriers: ", game.logistics.carriers.map(func(c): return "%s->%s %s at %.1f/%d" % [c["home"]["type"], c["target"]["type"], "back" if c["back"] else "out", c["at"], c["path"].size()]))
		var focus: Vector2 = Tile.center(hb["tiles"])
		if "--carriers" in args and game.logistics.carriers:
			focus = Tile.to_plane(game.logistics.where(game.logistics.carriers[0])[0])
			game.set_speed(0.0)  # hold the carriers where they are for the picture
		game.look(focus, 16.0)
	elif "--olives" in args or "--grain" in args:  # an olive (or grain) farm with its fields
		var ft := "farm" if "--grain" in args else "olivegrove"
		var pt := "wheatfield" if "--grain" in args else "olivepatch"
		for b in world.buildings.duplicate():  # clear the town's olive farm, its fields would count for the new one
			if b["type"] in [ft, pt]:
				if b.has("node"):
					b["node"].queue_free()
				world.remove_at(b["tiles"][0])
		var farm := {}
		for d in 20:  # a new farm, front to the camera, on open ground
			for n in Tile.within(c + Vector2i(4, 16), d):
				if farm.is_empty() and Tile.distance(n, c + Vector2i(4, 16)) == d:
					farm = _try(ft, n, 0)
		_fill_area(farm)
		game.set_speed(0.0)
		var fields: Array[Vector2i] = []
		for b in world.buildings:
			if b["type"] == pt and Tile.distance(b["tiles"][0], world.hub(farm)) <= 6:
				fields.append_array(b["tiles"])
		var focus := Tile.center(fields) if "--fields" in args and fields else Tile.center(farm["tiles"])
		game.look(focus, 14.0)
	elif "--gallery" in args:  # debug: up to 8 buildings in two rows on cleared meadow, e.g. --gallery mill,bakery,potter
		var picks: PackedStringArray = args[args.find("--gallery") + 1].split(",")
		var open: Vector2i = game.NO_HEX
		for d in 70:
			for h in Tile.within(c, d):
				if open == game.NO_HEX and Tile.distance(h, c) == d and Tile.within(h, 9).all(func(n): return world.terrain.get(n, -1) in [World.T.GRASS, World.T.SAND, World.T.FOREST] and not world.occupant.has(n) and absi(world.level.get(n, 0) - world.level.get(h, 0)) <= 1 and world.island.get(n, -1) == world.island.get(h, -2)):
					open = h
		for h in Tile.within(open, 9):  # clear the trees so every plot shows
			if world.terrain[h] == World.T.FOREST:
				world.terrain[h] = World.T.GRASS
		game._on_changed(Tile.within(open, 10))
		for k in picks.size():  # placed straight down: fertility and the like don't matter for a look
			var fp: Array = world.types[picks[k]]["footprint"]
			var at := open + Vector2i(-8 + (k % 4) * 4, -3 + (k / 4) * 4) if fp.size() <= 4 else open + Vector2i(-8 + (k % 2) * 8, -3 + (k / 2) * 4)
			var b := world.place(picks[k], at, 0)
			game._add_view(b)
		game._update_workers()
		game.set_speed(0.0)
		_light_fires.call_deferred()
		if "--gzoom" in args:  # a close look at the first two: --gzoom 9
			rig.set_view(Tile.to_plane(open) + Vector2(-10.2, -3.8), float(args[args.find("--gzoom") + 1]))
		else:
			rig.set_view(Tile.to_plane(open) + Vector2(-3.4, 0.6), 21.0)
	elif "--battle" in args:  # hoplites and archers by their barracks meet two bands of Telchines
		var open: Vector2i = game.NO_HEX  # open meadow: no trees to hide the fight
		for d in 60:
			for h in Tile.within(c, d):
				if open == game.NO_HEX and Tile.distance(h, c) == d and Tile.within(h, 6).all(func(n): return world.terrain.get(n, -1) in [World.T.GRASS, World.T.SAND] and not world.occupant.has(n) and absi(world.level.get(n, 0) - world.level.get(h, 0)) <= 1):
					open = h
		var bk := _place_near("barracks", open + Vector2i(-2, -5))
		var p0 := Tile.to_plane(open)
		var mine: Array[Squad] = []
		for k in 3:
			var q: Squad = game._make_squad(["hoplites", "hoplites", "archers"][k], p0 + Vector2([-1.2, 1.2, 0.0][k], [0.0, 0.0, -2.2][k]), "player")
			q.rotation.y = 0.0
			mine.append(q)
		for k in 2:
			var r: Squad = game._make_squad("raiders", p0 + Vector2(-1.5 + k * 3.0, 6.5), "pirates")
			r.path = world.march_route(r.plane_pos(), p0 + Vector2(-1.2 + k * 2.4, 1.5))
		game.selected_squads = mine
		mine[0].hp *= 0.7
		mine[0].lose_men()
		for f in 150:
			await game.get_tree().process_frame
			if f % 30 == 0:
				army.tick(1.0)
		game.look(p0 + Vector2(0, 2.5), 11.0)
	elif "--stockade" in args:  # the Telchines' hold on Skyros, guards about it; --storm sends hoplites at it
		var fort: Dictionary = {}
		for b in world.buildings:
			if b["type"] == "stockade":
				fort = b
		if fort.is_empty():
			push_error("no stockade on this map")
			game.get_tree().quit(1)
			return
		if "--storm" in args:
			var at := Tile.center(fort["tiles"]) + Vector2(0, 7)
			for k in 3:
				var q: Squad = game._make_squad(["hoplites", "hoplites", "archers"][k], at + Vector2(-2.0 + k * 2.0, (k / 2) * 1.5), "player")
				q.home = 0
				game.selected_squads.append(q)
			for f in 180:
				await game.get_tree().process_frame
				if f % 30 == 0:
					army.tick(1.0)
		elif "--select" in args:
			game.selected = fort
		game.look(Tile.center(fort["tiles"]) + Vector2(0, 2.0), 9.0)
	elif "--colony" in args:  # a trireme loaded with wood off the coast of Melos, selected
		var melos := 5
		var spot := Vector2.INF
		for h: Vector2i in sea.tiles:
			if Tile.within(h, 2).any(func(n): return world.island.get(n, -1) == melos) and Tile.within(h, 1).all(func(n): return sea.has(n)):
				spot = Tile.to_plane(h)
				break
		var s := fleet._spawn_ship(Tile.from_plane(spot))
		s.cargo = {"wood": 20.0, "tools": 6.0, "fish": 14.0}
		fleet.selected_ship = s
		rig.set_view(spot, 16.0)
	elif "--show" in args:  # one building of the given type on open ground, front to the camera
		var id: String = args[args.find("--show") + 1]
		var one := {}
		if world.types[id].has("water"):  # a fishery: the nearest shore it snaps to
			for d in 60:
				for n in Tile.within(c, d):
					if one.is_empty() and Tile.distance(n, c) == d and world.island.get(n, -1) == (3 if east else 0):
						var s := world.snap(id, n, false)
						if s:
							one = world.place(id, s[0], s[1])
							game._add_view(one)
		for d in 30:
			for n in Tile.within(c + Vector2i(4, 16), d):
				if one.is_empty() and Tile.distance(n, c + Vector2i(4, 16)) == d and world.check(id if world.types[id]["footprint"].size() != 4 else "lumberjack", n, 0).is_empty():
					one = world.place(id, n, 0)  # fertility and the like aside: same ground as a lumberjack
					if "--tier" in args:
						one["tier"] = int(args[args.find("--tier") + 1])
					game._add_view(one)
		game.set_speed(0.0)
		if "--place" in args:  # placing another one beside it: outlines, ghost and icons
			game.set_tool(id)
			game.hover = world.hub(one) + Vector2i(3, -1)
			preview.refresh()
		if "--slip" in args:  # a shipwright with a ship this far, 0 to 1, and another ordered
			var share := float(args[args.find("--slip") + 1])
			var two := ["junk", "junk"] if east else ["trade", "gaulos"]
			one["orders"] = [{"kind": two[0], "left": Ship.build_time(two[0]) * (1.0 - share)}, {"kind": two[1], "left": Ship.build_time(two[1])}]
			game._show_slip(one)
			if "--bare" not in args:  # without its panel and the tint over its tiles
				game.selected = one
				game._selection_changed()
		if "--area" in args:  # selected, so its area and the tiles it works are shaded
			game.selected = one
			preview.refresh()
		var back := Vector2(0, -1.6) if "--back" in args else Vector2.ZERO  # debug: frame the back of the plot
		game.look((Tile.center(one["tiles"]) if one else Tile.to_plane(c)) + back, 22.0 if "--area" in args else 9.0)
	elif "--cliff" in args:  # an inland cliff near the start: a quarry snapped to its foot, houses on a slope nearby
		var spot: Vector2i = game.NO_HEX
		game.tool = "stonequarry"
		for d in 80:
			for n in Tile.within(c, d):
				if spot == game.NO_HEX and Tile.distance(n, c) == d and world.island.get(n, -1) == 0 and Tile.neighbors(n).any(func(m): return world.cliff(n, m) and world.level[m] > world.level[n]) and not Tile.within(n, 2).any(func(m): return world.terrain.get(m) == World.T.ROCK) and not world.snap(game.tool, n, game.rot >= Tile.TURNS).is_empty():
					spot = n
		game.hover = spot
		preview.refresh()
		game._add_view(world.place(game.tool, game.origin, game.rot))
		var put := 0
		for d in range(3, 12):
			for n in Tile.within(spot, d):
				if put < 6 and Tile.distance(n, spot) == d and world.check("house", n, 0).is_empty() and Tile.neighbors(n).any(func(m): return absi(world.level.get(m, 0) - world.level.get(n, 0)) == 1):
					game._add_view(world.place("house", n, 0))
					put += 1
		game.tool = ""
		preview.refresh()
		game.set_speed(0.0)
		game.hover = game.NO_HEX
		preview.refresh()
		game.get_viewport().warp_mouse(Vector2(4, 4))  # off the scene, so no hover highlight
		game.look(Tile.to_plane(spot), 10.0 if "--close" in args else 14.0)
	elif "--overview" in args:
		rig.set_view(world.plane_size() / 2, 600.0)
	elif "--ship" in args:  # --ship [kind]
		var of := args.find("--ship") + 1
		if of < args.size() and Ship.KINDS.has(args[of]):
			ship.set_kind(args[of])
			for seen in ship.get_children():
				ship.remove_child(seen)
				seen.queue_free()
			fleet._view(ship)
		rig.set_view(ship.plane_pos(), 18.0)
		fleet.selected_ship = ship
	elif "--close" in args or east:
		game.look(Tile.center(shown["tiles"]) if shown else Vector2(rig.position.x, rig.position.z), 12.0 if "--close" in args else 24.0)
	else:
		game.selected = shown
		hud.bar.show_tier(2)
	if "--zoom" in args:  # look closer at the same spot, or shifted by --pan x,z
		var pan := Vector2.ZERO
		if "--pan" in args:
			var xy: PackedStringArray = args[args.find("--pan") + 1].split(",")
			pan = Vector2(float(xy[0]), float(xy[1]))
		var at := Vector2(rig.position.x, rig.position.z)
		if "--at" in args:  # a spot on the map, in plane units
			var ab: PackedStringArray = args[args.find("--at") + 1].split(",")
			at = Vector2(float(ab[0]), float(ab[1]))
		rig.set_view(at + pan, float(args[args.find("--zoom") + 1]))
	hud.rebuild_actions()
	hud.update_stats()
	hud.update_details()
	hud.update_info()
	preview.refresh()
	for f in 150:  # let the first rebuilds pass, so the fps reading is the steady one
		await game.get_tree().process_frame
		if "--zoom" in args:  # no hover highlight in close-ups
			preview.overlay.visible = false
			preview.reach.visible = false
			preview.ghost.visible = false
	if "--focus" in args:  # debug: select the first building of a type, 3 goods waiting, badges shown
		var id: String = args[args.find("--focus") + 1]
		for b in world.buildings:
			if b["type"] == id:
				if world.types[id].has("produce"):
					b["held"] = {world.types[id]["produce"]["out"].keys()[0]: 3.0}
				game.focus_on(b)
				game.look(Tile.center(b["tiles"]), 14.0)
				game.signs.goods = true
				break
	if "--settle" in args:  # debug: a ship with 10 poles off a free Jade isle
		var at: Vector2i = sea.tiles.filter(func(h: Vector2i) -> bool: return Tile.within(h, 2).any(func(o: Vector2i) -> bool: return world.island.get(o, -1) == 3))[0]
		var s := fleet._spawn_ship(at)
		s.cargo = {"poles": 10.0}
		game._select_none()
		fleet.selected_ship = s
		game.look(Tile.to_plane(at), 30.0)
		game._selection_changed()
	if "--sail" in args:  # debug: a trireme selected and sent by right click to open water 10 tiles off
		var s: Ship = fleet.ships[0]
		var from := s.plane_pos()
		var best := Vector2.INF
		for h: Vector2i in sea.tiles:
			var p := Tile.to_plane(h)
			if absf(from.distance_to(p) - 16.0) < 1.0 and Tile.within(h, 2).all(func(n): return sea.has(n)):
				best = p + Vector2(0.3, -0.2)  # off the tile centre: orders are free spots
				break
		game._select_none()
		fleet.selected_ship = s
		s.cargo = {"fish": 12.0, "olives": 8.0, "wood": 5.0}
		fleet.order_ship(s, Vector3(best.x, 0, best.y))
		for f in 20:
			await game.get_tree().process_frame
		rig.set_view((s.plane_pos() + best) * 0.5, 24.0)
		hud.store_panel.shut()
		hud.rebuild_actions()
		hud.update_details()
		for f in 30:
			await game.get_tree().process_frame
	if "--fleet" in args:  # debug: three ships picked with a box and sent off, one of the Telchines' among them
		var sea_at: Vector2i = sea.tiles.filter(func(h: Vector2i) -> bool: return Tile.within(h, 8).all(func(n: Vector2i) -> bool: return sea.has(n)))[0]
		fleet.ships.filter(func(s: Ship) -> bool: return not s.is_enemy()).map(func(s: Ship) -> void: s.position = Tile.to_world(sea_at + Vector2i(0, 60)))
		for k in 3:
			fleet._spawn_ship(sea_at + Vector2i(-3 + k * 3, k % 2 * 2))
		fleet._spawn_ship(sea_at + Vector2i(0, -4), "pirate")
		rig.set_view(Tile.to_plane(sea_at), 24.0)
		for f in 3:
			await game.get_tree().process_frame
		game._box_select(game.get_viewport().get_visible_rect(), false)
		fleet.order_ships(Tile.to_world(sea_at + Vector2i(1, 5)))
	if "--production" in args:  # debug: the production screen after a minute of play
		for f in 240:
			economy.tick(0.25)
		hud.production.toggle()
		if "--pins" in args:  # ... with some goods pinned
			for g: String in hud.production._cells.keys().slice(0, 8):
				hud.pins.toggle(game.current_island(), g)
		if "--group" in args:  # ... at a group: 1 to 5, or -1 for the materials
			hud.production.pick(int(args[args.find("--group") + 1]))
	if "--trade" in args:  # debug: the trading screen with a few ships; with a number, that stop of the first one
		await _sample_trade(int(args[args.find("--trade") + 1]) if args.find("--trade") + 1 < args.size() else 0)
	if "--menu" in args:  # debug: the building menu open at a tier (0: closed)
		var t := int(args[args.find("--menu") + 1])
		hud.store_panel.shut()
		game._select_none()
		if t:
			hud.bar.show_tier(t)
		else:
			hud.bar.toggle_menu()
	if "--tool" in args:  # debug: a tool or building in hand
		game.set_tool(args[args.find("--tool") + 1])
	if "--quay" in args:  # debug: a ship at the quay being loaded; with a number, as many ships
		var quay := _place_near("warehouse", Tile.from_plane(world.harbours[0]))
		var n := args.find("--quay") + 1
		for k in maxi(1, int(args[n]) if n < args.size() else 1):
			fleet.selected_ship = fleet._spawn_ship(sea.dock(quay), "trade" if k == 0 else "gaulos")
			fleet.selected_ship.cargo = {"wood": 20.0, "fish": 8.0}
		game.look(fleet.selected_ship.plane_pos(), 20.0)
		game._selection_changed()
	if "--storage" in args:  # debug: the storage of the sample town after a minute
		game._select_none()
		hud.store_panel.shut()
		for f in 240:
			economy.tick(0.25)
		economy.isle(0).stock["fish"] = economy.capacity(0)
		hud.store_panel.toggle()
		for f in 3:
			await game.get_tree().process_frame
		if "--depot" in args:  # ... opened by a click on the warehouse instead
			hud.store_panel.shut()
			game.selected = world.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "storehouse")[0]
			game._selection_changed()
			for f in 5:
				await game.get_tree().process_frame
		hud.store_panel.cells["bread"]["button"].mouse_entered.emit()  # with a good's card
	if "--block" in args:  # debug: houses being dragged out, with wood for 9
		game._select_none()
		hud.store_panel.shut()
		game.set_process(false)  # the real mouse stays out of it
		game.set_tool("house")
		economy.isle(0).stock["wood"] = 18.0
		game.hover = c + Vector2i(-6, 3)
		game.house_from = game.hover
		game.hover += Vector2i(9, 5)
		rig.set_view(Tile.to_plane(c + Vector2i(-1, 5)), 18.0)
		preview.refresh()
		hud.update_info()
	if "--game-menu" in args:  # debug: the game menu open at a page (first, save, load, new, settings, controls, quit)
		for f in 3:
			await game.get_tree().process_frame
		hud.menu.open(args[args.find("--game-menu") + 1].replace("first", ""))
	if "--give-up" in args:  # debug: the question before the last harbour goes
		economy.sandbox = true
		game._ask_give_up(_place_near("warehouse", Tile.from_plane(world.harbours[world.home])))
	if "--card" in args:  # debug: the build card of one building, as if its button were hovered
		var id: String = args[args.find("--card") + 1]
		if id.begins_with("tier"):  # a tier's portrait card: --card tier2
			await game.get_tree().process_frame
			hud.card.show_now(hud.bar.numerals[int(id.substr(4)) % 10])
			id = ""
		else:
			hud.bar.show_tier(economy.unlock_tier(id, hud.bar.region()))
		if "--locked" in args:  # as if only fishers lived on the islands
			game.set_speed(0.0)
			economy.reached = 1
			economy.reached_east = 1
			hud.update_stats()
		await game.get_tree().process_frame
		if id:
			if hud.buttons.has(id):  # the menu hides the tiers nobody lives in yet
				hud.card.show_now(hud.buttons[id])
	for f in 5:
		await game.get_tree().process_frame
	print("fps %d  process %.1f ms  prims %d  draws %d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	game.get_viewport().get_texture().get_image().save_png(args[i + 1])
	game.get_tree().quit()


## Debug: pictures of bare places on the map, quickly: --views "x,z,distance[,quarter turns];..." saves out_0.png, out_1.png...
## "name:distance" looks at an island's harbour, "@type:distance" at the last building of a type.
func _shoot_views(list: String, out: String, with_hud: bool) -> void:
	hud.visible = with_hud
	game.set_speed(0.0)
	var args := OS.get_cmdline_user_args()
	if "--sample" in args:
		var at := args[args.find("--sample") + 1].split(",")
		_sample(Tile.from_plane(Vector2(float(at[0]), float(at[1]))))
	if "--lay" in args:  # roads laid as the road tool would, and buildings: --lay "road,x,z,x,z;path,x,z,x,z;house,x,z,turn"
		for row in args[args.find("--lay") + 1].split(";", false):
			var it := row.split(",")
			var a := Tile.from_plane(Vector2(float(it[1]), float(it[2])))
			if it[0] in World.ROADS:
				var route := world.road_path(a, Tile.from_plane(Vector2(float(it[3]), float(it[4]))), 20000)
				print("laid ", it[0], " ", route.size())
				for h in route:
					if not world.occupant.has(h):
						world.add(it[0], [h] as Array[Vector2i])
			else:
				var snaps: bool = world.types[it[0]].get("requires") == "rock" or world.types[it[0]].has("water")
				var spot := []
				for d in 30:  # the nearest place it fits
					for h in Tile.within(a, d):
						if spot.is_empty() and Tile.distance(h, a) == d:
							var at := world.snap(it[0], h, false) if snaps else world.snap_quay(it[0], h, false) if it[0] == "warehouse" else [h, maxi(0, preview._harbour_rot(h, 0.6)) if it[0] == "shipwright" else int(it[3]) if it.size() > 3 else 0]
							if at and world.check(it[0], at[0], at[1]).is_empty():
								spot = at
				print("built ", it[0], " ", spot)
				if spot:
					game._add_view(world.place(it[0], spot[0], spot[1]))
	_light_fires()
	var n := 0
	for v in list.split(";", false):
		var xy := v.split(",")
		if v.begins_with("@"):
			for b in world.buildings:
				if b["type"] == v.get_slice(":", 0).substr(1):
					var mid := Tile.center(b["tiles"])
					xy = PackedStringArray([str(mid.x), str(mid.y), v.get_slice(":", 1)])
		elif ":" in v:
			for i in world.islands.size():
				if world.islands[i]["name"] == v.get_slice(":", 0):
					xy = PackedStringArray([str(world.harbours[i].x), str(world.harbours[i].y), v.get_slice(":", 1)])
		rig.yaw = float(xy[3]) * PI / 2.0 if xy.size() > 3 else 0.0
		rig._yaw_goal = rig.yaw
		game.look(Vector2(float(xy[0]), float(xy[1])), float(xy[2]))
		preview.overlay.visible = false
		preview.reach.visible = false
		while not game._dirty_chunks.is_empty():
			await game.get_tree().process_frame
		for f in 4:
			await game.get_tree().process_frame
		await RenderingServer.frame_post_draw
		game.get_viewport().get_texture().get_image().save_png(out.get_basename() + "_%d.png" % n)
		n += 1
	print("gen views ", n, "  prims ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	game.get_tree().quit()


## --fires: every hearth and kiln smokes, whether anybody works there or not.
func _light_fires() -> void:
	if "--fires" in OS.get_cmdline_user_args():
		for b in world.buildings:
			if b.has("node"):
				for smoke: Smoke in b["node"].get_meta("smokes", []):
					smoke.lit = 1.0


## Debug: every kind of field, some yards and winding roads laid out round a tile, for --views: --sample x,z
func _sample(c: Vector2i) -> void:
	for leg in [["road", -17, 3, -9, 0], ["road", -9, 0, -3, 1], ["road", -3, 1, 1, 5], ["road", 1, 5, 6, 5], ["road", 6, 5, 11, 1], ["road", 11, 1, 17, 1],
			["path", 1, 5, -1, 12], ["path", 6, 5, 8, 11], ["path", -9, 0, -11, -8], ["path", 11, 1, 10, -8]]:
		for h in world.road_path(c + Vector2i(leg[1], leg[2]), c + Vector2i(leg[3], leg[4])):
			if not world.occupant.has(h):
				world.add(leg[0], [h] as Array[Vector2i])
	for f in [["wheatfield", -15, 5, 6, 5], ["flaxfield", -16, -7, 4, 4], ["olivepatch", 1, -4, 6, 5], ["vinepatch", 12, 4, 6, 4], ["sheeppasture", -7, 8, 4, 4],
			["goatpasture", 13, -7, 4, 4], ["paddyfield", -7, 3, 5, 4], ["herbpatch", 3, 8, 3, 3], ["bamboopatch", 10, 9, 3, 3], ["mulberrypatch", 14, 9, 4, 3],
			["lacquerpatch", -15, 11, 4, 3], ["trees", -21, 7, 3, 5]]:
		var size: int = world.types[f[0]]["footprint"].size()
		for y in f[4]:
			for x in range(0, f[3], size):
				if (x == 0 or x + size >= f[3]) and (y == 0 or y == f[4] - 1) and posmod(hash(Vector2i(x, y) + c), 3):
					continue  # fields are seldom full rectangles
				var tiles := [] as Array[Vector2i]
				for k in size:
					tiles.append(c + Vector2i(f[1] + x + k, f[2] + y))
				if tiles.all(func(h: Vector2i) -> bool: return world.terrain.get(h, 0) in World.BUILDABLE and not world.occupant.has(h)):
					world.add(f[0], tiles)
	for b in [["house", -8, -3, 0], ["house", -5, -2, 0], ["house", -3, -5, 1], ["farm", -17, 0, 0], ["olivegrove", 8, -2, 0], ["potter", 4, 2, 0], ["agora", -1, 2, 0],
			["temple", 5, -8, 0], ["sheep", -3, 7, 0], ["lumberjack", -19, 3, 0], ["claypit", -8, -8, 0]]:
		if world.footprint(b[0], c + Vector2i(b[1], b[2]), b[3]).all(func(h: Vector2i) -> bool: return world.terrain.get(h, 0) in World.BUILDABLE and not world.occupant.has(h)):
			game._add_view(world.place(b[0], c + Vector2i(b[1], b[2]), b[3]))


func _try(id: String, h: Vector2i, r := 0) -> Dictionary:
	if not world.check(id, h, r).is_empty():
		return {}
	var b := world.place(id, h, r)
	game._add_view(b)
	return b


## Places a building at the first free spot near h (debug scenes only).
func _place_near(id: String, h: Vector2i) -> Dictionary:
	for d in 12:
		for n in Tile.within(h, d):
			if Tile.distance(n, h) == d:
				var b := _try(id, n, randi() % Tile.TURNS)
				if not b.is_empty():
					return b
	return {}


## Fills a producer's area with its fields (debug scenes only).
func _fill_area(b: Dictionary) -> void:
	if b.is_empty() or not world.types[b["type"]].has("area"):
		return
	var area: Dictionary = world.types[b["type"]]["area"]
	for h in Tile.within(world.hub(b), area["radius"]):
		if world.area_tiles(b).x >= area["tiles"]:
			return
		_try(area["module"], h)


## Harbours on the first three islands that have a coast for one, yours from now on.
func three_harbours() -> Array:
	var quays := []
	for i in world.islands.size():
		if quays.size() == 3 or world.region(i) != "west" or world.owner(i) == "pirates":
			continue
		for h in Tile.within(Tile.from_plane(world.harbours[i]), 14):
			var at := world.snap_quay("warehouse", h, false)
			if at and world.island[at[0]] == i:
				world.claim_island(i)
				var b := world.place("warehouse", at[0], at[1])
				game._add_view(b)
				quays.append(b)
				break
	return quays


## A route over three harbours, one with something wrong, and a ship that has none.
func _sample_trade(k: int) -> void:
	var quays := three_harbours()
	for t in 60:
		economy.tick(1.0)
	economy.isle(quays[0]["island"]).stock.merge({"wood": 84.0, "fish": 62.0, "olives": 37.0, "poros": 20.0, "bread": 12.0, "clay_pots": 9.0}, true)
	economy.isle(quays[1]["island"]).stock.merge({"wool": 55.0, "olives": 90.0, "wood": 6.0}, true)
	economy.isle(quays[2]["island"]).stock.merge({"marble": 48.0}, true)
	var made := []
	for kind: String in ["trade", "gaulos", "trade"]:
		made.append(fleet._spawn_ship(sea.dock(quays[0]), kind))
	var s: Ship = made[0]
	s.stops = quays.duplicate()
	s.plans.append(Ship.new_plan())
	s.set_aboard(0, "wood", 40)
	s.set_aboard(0, "fish", 40)
	s.set_keep(0, "fish", 20)
	s.set_ashore(1, "wood", 25)
	s.set_ashore(2, "wood", Ship.ALL)
	s.set_ashore(2, "fish", Ship.ALL)
	s.set_aboard(1, "wool", 40)
	s.set_ashore(0, "wool", Ship.ALL)
	fleet._sail(s)
	made[1].stops = [quays[0], quays[2]]
	for g: String in ["wood", "olives"]:
		made[1].set_aboard(0, g, 40)
	made[1].plans[1]["ashore"].erase("olives")
	hud.trade.open(s)
	hud.trade.pick_stop(k)
	for q: Dictionary in quays:
		game.supply.look(q["island"])
	hud.trade.refresh()
	var args := OS.get_cmdline_user_args()
	if "--lanes" in args:  # the routes on the sea, from this far out
		hud.trade.toggle()
		game.rig.set_view((Tile.to_plane(sea.dock(quays[0])) + Tile.to_plane(sea.dock(quays[1]))) * 0.5, float(args[args.find("--lanes") + 1]))
	for f in 5:
		await game.get_tree().process_frame
