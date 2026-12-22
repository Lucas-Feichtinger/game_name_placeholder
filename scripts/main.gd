extends Node3D
## The game scene: a 3D view of the simulation (World, Economy, ships), input, and the HUD.
## Everything visual is rebuilt from the simulation data, so the view can be swapped without touching the rules.

const MAP_COLS := 502  # Greek islands, the Deep, then the Jade isles (square tiles of 1.6: the same 803 x 216 sea)
const MAP_ROWS := 135
const GrownHarbour := preload("res://scripts/models/grown/harbour.gd")
const GrownFishery := preload("res://scripts/models/grown/fishery.gd")
const MAP_SEED := 42
const CHUNK := 32
const GOODS := ["wood", "poros", "tools", "diagrammata", "fish", "olives", "grain", "flour", "bread", "grapes", "wine", "oil",
	"flax", "linen", "chitons", "sails", "hides", "parchment", "limestone", "charcoal", "copper_ore", "copper",
	"marble", "statues", "clay", "pottery", "wool", "murex", "purple", "tin", "bronze", "armour", "bows",
	"bamboo", "rice", "salt", "leaves", "cocoons", "silk", "herbs", "incense", "ceramics", "lacquer", "lacquerware", "jade_stone", "jade"]
const OK_COLOR := Color(0.35, 0.9, 0.45, 0.45)
const BAD_COLOR := Color(1.0, 0.3, 0.25, 0.5)
const SELECT_COLOR := Color(1.0, 0.85, 0.3, 0.45)
const AREA_COLOR := Color(1.0, 1.0, 1.0, 0.12)
const OUTLINE_RANGE := 9                            # tiles round the mouse that get outlines while placing
const FREE_LINE := Color(1.0, 1.0, 1.0, 0.22)       # open ground
const TAKEN_LINE := Color(0.75, 0.25, 0.15, 0.75)   # a building stands here
const ROAD_LINE := Color(0.95, 0.75, 0.35, 0.6)     # a road
const BLOCKED_LINE := Color(0.15, 0.15, 0.2, 0.5)   # water, rock or river: never buildable
const CLAIM_COLOR := Color(0.95, 0.8, 0.35, 0.28)  # shade over the forest or fields a producer works itself

var world := World.new()
var economy: Economy
var logistics: Logistics
var sea: Sea
var deep: Deep
var shipyard: Shipyard
var army: Army
var squad_root := Node3D.new()
var selected_squads: Array[Squad] = []
const Slip := preload("res://scripts/slip.gd")
var colony_ship: Ship = null       # founding a colony: the harbour is placed from this ship's hold
var drag_from := Vector2.INF       # where a box selection started, on screen
const COLONY_WOOD := 10.0          # wood a ship must carry to found a colony (gold comes from the treasury)
var chunks := {}
var ships: Array[Ship] = []
var tool := ""  # building id, one of PICKERS, "stopN" (picking route stop N) or "" (select)
const PICKERS := ["demolish", "move", "upgrade", "copy", "escort"]  # tools that pick something standing there
var moving := {}  # the building being moved, once picked up with the move tool
var _upgraded := {}  # the last house the upgrade tool touched, so a drag across it counts once
var _turn_of := {"ship": -1, "squad": -1}  # which one the buttons for ships and soldiers showed last
var rot := 0
var hover := Vector2i(-9999, -9999)
var origin := Vector2i(-9999, -9999)  # where the building being placed would stand: the hover tile, or where a quarry snaps to
var painting := false
const FLEET_GAP := 4.0  # how far apart ships stop that were sent off together
const NO_HEX := Vector2i(-9999, -9999)
var road_start := NO_HEX  # road tool: where the road being drawn begins
var house_from := NO_HEX  # the first house of a block being dragged out
var plan_sum := ""         # ... how many will be built and for how much
const BLOCK := 8           # ... and how many houses long and wide it may get
var message := ""
var why_not := ""  # why what is in hand can't be put where the mouse is, or "" if it can
var selected := {}
var fleet: Array[Ship] = []  # the ships picked together with selected_ship, itself included; read it through _my_ships()
var selected_ship: Ship = null
var clock := 0.0
var speed := 1.0  # game speed: 0 = paused
var autosave_clock := 0.0
var _autosave_about := {}  # head taken on the picture frame, packed on the next
var _autosave_phase := 0   # 1: picture taken, 2: JSON and the file on a worker
var played := 0.0      # real seconds, pauses not counted
var _saved_at := -1    # when the player last saved or loaded (ms since the start), -1: not yet
var _fresh := {}       # the game as it began, to start over from
var thumbs := {}  # building id -> Texture2D for the build bar and the cards

var rig := CameraRig.new()
var signs := preload("res://scripts/signs.gd").new()  # over the buildings: problems, houses ready to move up, what is made
var sun := DirectionalLight3D.new()
var building_root := Node3D.new()
var overlay := MeshInstance3D.new()
var ship_marks := MeshInstance3D.new()  # the selected ship's ring, its course and where it is bound
const SHIP_RING := Color(1.0, 0.85, 0.3, 0.85)
const COURSE := Color(1.0, 0.95, 0.8, 0.7)
const GOTO_MARK := Color(0.85, 0.35, 0.2, 0.9)
var ghost := Node3D.new()
var hud: Hud  # made once the colours are known, as its texts take theirs when they are made
var _dirty_chunks := {}  # chunk key -> the tiles that changed since it was last rebuilt
var _dirty_tiles := {}  # built on or cleared since the last frame: the ground is settled round them again
var _second := 0  # parts of the last second still to run: 1 stats, 2 workers, 3 army


func _ready() -> void:
	set_process(false)  # nothing runs until the HUD exists (thumbnails take a few frames)
	set_process_unhandled_input(false)
	var wrong: Array[String] = []
	World.rules(wrong)
	if wrong:  # say so instead of a game that doesn't start
		OS.alert("The game can't read this in data/gamerules.cfg:\n\n%s\n\nPut it right, save the file and start the game again." % "\n".join(wrong), "Game rules")
		get_tree().quit()
		return
	world.load_types()
	world.generate(MAP_SEED, MAP_COLS, MAP_ROWS)
	world.changed.connect(_on_changed)
	economy = Economy.new(world)
	economy.house_upgraded.connect(_on_upgraded)
	logistics = Logistics.new(world, economy)
	logistics.carrier_moved.connect(_on_carrier)
	sea = Sea.new(world)
	deep = Deep.new(world, sea, economy, ships)
	deep.spawned.connect(_dress)
	deep.removed.connect(_on_ship_removed)
	deep.news.connect(func(text: String) -> void:
		message = text
		hud.update_info())
	deep.resume = _sail
	shipyard = Shipyard.new(world, economy, sea)
	shipyard.launch = _launch
	shipyard.news.connect(func(text: String) -> void:
		message = text
		hud.update_info())
	army = Army.new(world, economy, sea, ships)
	army.make_squad = _make_squad
	army.make_ship = _make_ship
	army.removed.connect(_on_squad_removed)
	army.ship_gone.connect(_on_ship_removed)
	army.fort_fallen.connect(func(b: Dictionary) -> void:
		if b.has("node"):
			b["node"].queue_free()
		if is_same(b, selected):
			_select_none())
	army.news.connect(func(text: String) -> void:
		message = text
		hud.update_info())
	army.garrison()
	world.prepare_walking()
	world.land = Land.new(world)
	_setup_scene()
	add_child(squad_root)
	for b in world.buildings:
		_add_view(b)
	_add_outposts()
	var dry := {}  # the chunks with land in them; open sea needs none
	for h: Vector2i in world.island:
		dry[_chunk_key(h)] = true
	for h: Vector2i in world.outposts:
		dry[_chunk_key(h)] = true
	for h: Vector2i in world.terrain:
		var key := _chunk_key(h)
		if not dry.has(key):
			continue
		if not chunks.has(key):
			var ch := TerrainChunk.new()
			ch.world = world
			chunks[key] = ch
		chunks[key].tiles.append(h)
	Wild.prepare(MAP_SEED)
	var blocks := chunks.values()
	var grow := func(i: int) -> void: blocks[i].wild = Wild.grow(world, blocks[i].tiles)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(grow, blocks.size()))
	for ch in blocks:
		add_child(ch)
	if "--views" not in OS.get_cmdline_user_args():
		await _make_thumbs()
	Settings.read()
	UiTheme.paint(Settings.of("panels"))
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	Settings.apply(self)
	hud.update_info()
	hud.update_stats()
	_fresh = JSON.parse_string(JSON.stringify(SaveGame.pack(world, economy, ships, army)))
	get_tree().auto_accept_quit = false  # closing the window asks first
	set_process(true)
	set_process_unhandled_input(true)
	_maybe_screenshot()



## Light and sea for the pixel-art look: a warm afternoon sun with hard shadows, cool blue shade,
## no bloom or ambient occlusion (the outline pass and the toon bands do that work).
func _setup_scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("17486f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a6b4e6")  # the shade: cool and a little violet, so shadows read as shade, not dirt
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun.rotation_degrees = Vector3(-36, -38, 0)  # a lower afternoon sun: longer shadows that show the shapes
	sun.light_color = Color("ffe2b0")
	sun.light_energy = 1.4  # sun ≈ ambient: shade is about half as bright as sunlit ground
	sun.shadow_enabled = true
	sun.shadow_blur = 0.0
	sun.shadow_bias = 0.01
	sun.shadow_normal_bias = 0.3  # the default (2) pushed every cast shadow off the ground at this shadow range
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_fade_start = 1.0  # the ground sits near the far end of the shadow range: don't fade it out
	add_child(sun)

	var size := world.plane_size()
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size + Vector2(1200, 1200)
	water.mesh = plane
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://shaders/sea.gdshader")
	wm.set_shader_parameter("shore_map", world.land.shore_map)
	wm.set_shader_parameter("bank_map", world.land.bank_map)
	water.material_override = wm
	water.position = Vector3(size.x * 0.5, 0.0, size.y * 0.5)
	add_child(water)
	# the ground and stone shaders work in colours as they look in full sun, so they need to know what that does
	var sunny := sun.light_color.srgb_to_linear() * sun.light_energy
	var sky := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	var gain := Vector3(sunny.r + sky.r, sunny.g + sky.g, sunny.b + sky.b)
	TerrainChunk.land_material(world, gain)
	Rocks.material(gain)
	add_child(RiverView.make(world, gain))

	add_child(building_root)
	overlay.mesh = ImmediateMesh.new()
	var om := StandardMaterial3D.new()
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.vertex_color_use_as_albedo = true
	om.vertex_color_is_srgb = true
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	om.no_depth_test = true
	om.render_priority = 1
	overlay.material_override = om
	add_child(overlay)
	ship_marks.mesh = ImmediateMesh.new()
	ship_marks.material_override = om
	add_child(ship_marks)
	add_child(ghost)

	rig.bounds = Rect2(Vector2.ZERO, size)
	add_child(rig)
	signs.game = self
	rig.lay_over(signs)
	rig.set_view(world.harbours[0] + Vector2(7, 12), 40.0)  # the bay where the first harbour goes


func _chunk_key(h: Vector2i) -> Vector2i:
	return Vector2i(floori(h.x / float(CHUNK)), floori(h.y / float(CHUNK)))


func _on_changed(tiles: Array) -> void:
	_villas_due = true
	for h: Vector2i in tiles:
		_dirty_tiles[h] = true
		for o: Vector2i in [Vector2i.ZERO, Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]:  # what grows next door may have to go too
			var key := _chunk_key(h + o)
			if chunks.has(key):
				if not _dirty_chunks.has(key):
					_dirty_chunks[key] = []
				_dirty_chunks[key].append(h)


## One dirty chunk a frame, the one nearest the camera first. Far trees may appear a few frames late.
func _rebuild_nearest() -> void:
	if _dirty_chunks.is_empty():
		return
	var cam := Vector2(rig.position.x, rig.position.z)
	var best := Vector2i.ZERO
	var best_d := INF
	var started := false
	for key: Vector2i in _dirty_chunks:
		var ch: TerrainChunk = chunks[key]
		var corner: Vector2i = ch.tiles[0]
		for t in ch.tiles:
			corner = corner.min(t)
		var mid := Tile.to_plane(corner) + Vector2(TerrainChunk.SPAN, TerrainChunk.SPAN) * Tile.SIZE * 0.5
		var d := cam.distance_squared_to(mid)
		if not started or d < best_d:
			started = true
			best = key
			best_d = d
	chunks[best].rebuild(_dirty_chunks[best])
	_dirty_chunks.erase(best)


## The rest of a second, one part a frame: stats, then workers and signs, then army and the other ticks.
func _second_part() -> void:
	match _second:
		1:
			hud.update_stats()
			hud.update_details()
			_second = 2
		2:
			_update_workers()
			_second = 3
		3:
			deep.tick(1.0)
			army.tick(1.0)
			shipyard.tick(1.0)
			_board_waiting()
			for s in army.squads:
				_update_squad_bar(s)
			for s in ships:
				if not s.is_enemy():
					s.speed_mult = economy.mult("sea")
				_update_bar(s)
			_second = 0


func _flush_second() -> void:
	while _second > 0:
		_second_part()


# --- game loop and input ---------------------------------------------------

func _process(dt: float) -> void:
	if _villas_due:
		_villas_due = false
		_join_villas()
	if not _dirty_tiles.is_empty():
		world.land.resettle(_dirty_tiles.keys())
		_dirty_tiles.clear()
	_rebuild_nearest()
	sun.directional_shadow_max_distance = rig.lens_distance() + rig.cam.size * 2.0
	if speed > 0.0:
		played += dt
		autosave_clock += dt
	_autosave_tick()
	logistics.tick(dt * speed)
	_place_carriers()
	_draw_ship_marks()
	if drag_from != Vector2.INF:
		hud.show_drag(Rect2(drag_from, get_viewport().get_mouse_position() - drag_from).abs())
	clock += dt * speed
	var crossed := false
	while clock >= 1.0:
		clock -= 1.0
		_flush_second()  # a hitch must not skip the last second's other parts
		economy.tick(1.0)
		_second = 1
		crossed = true
	if not crossed and _second > 0:
		_second_part()
	var p := terrain_at(get_viewport().get_mouse_position())
	var h := Tile.from_plane(Vector2(p.x, p.z)) if p != Vector3.INF else Vector2i(-9999, -9999)
	if h != hover:
		hover = h
		if painting:
			_apply()
		_refresh_preview()
		hud.update_info()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F11:
		Settings.pick("full_screen", not Settings.of("full_screen"))
		Settings.apply(self)
		Settings.write()
		if hud.menu.visible:
			hud.menu.show_page(hud.menu.page)
		return
	if hud.menu.visible:  # the game waits behind it
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			hud.menu.close()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and tool == "":
		if e.pressed:  # a click selects; dragging draws a box round soldiers or ships
			drag_from = e.position
		elif drag_from != Vector2.INF:
			var r := Rect2(drag_from, e.position - drag_from).abs()
			drag_from = Vector2.INF
			hud.show_drag(Rect2())
			if r.size.length() > 10.0:
				_box_select(r, e.shift_pressed)
			else:
				_select(e.shift_pressed)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_upgraded = {}
		painting = e.pressed and (tool in ["demolish", "upgrade"] or world.types.get(tool, {}).has("module_of"))
		if not e.pressed:
			_build_block()
		elif world.types.get(tool, {}).has("tier") and moving.is_empty() and world.terrain.has(hover):  # houses are built when the mouse lets go
			house_from = hover
			_refresh_preview()
			hud.update_info()
		else:
			_apply()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		if tool == "" and _my_squads().size() > 0:
			order_squads(terrain_at(get_viewport().get_mouse_position()))
		elif tool == "" and selected_ship and not selected_ship.is_enemy():
			order_ships(terrain_at(get_viewport().get_mouse_position()))
		else:
			_cancel()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_R:
				rot = posmod(rot + (-1 if e.shift_pressed else 1), Tile.TURNS) + rot / Tile.TURNS * Tile.TURNS
				_refresh_preview()
				hud.update_info()
			KEY_F:  # mirror: left and right swapped
				rot = (rot + Tile.TURNS) % (2 * Tile.TURNS)
				_refresh_preview()
				hud.update_info()
			KEY_ESCAPE:
				if hud.production.visible:
					hud.production.visible = false
				elif hud.store_panel.visible:
					hud.store_panel.shut()
				elif _busy():
					_cancel()
				else:
					hud.menu.open()
			KEY_P:
				hud.production.toggle()
			KEY_I:
				hud.store_panel.toggle()
			KEY_U:  # the selected house, or else the tool for clicking houses
				if not selected.is_empty() and world.is_house(selected["type"]):
					upgrade_selected()
				else:
					set_tool("upgrade")
			KEY_M:
				set_tool("move")
			KEY_C:
				set_tool("copy")
			KEY_B:
				hud.bar.toggle_menu()
			KEY_V:
				next_ship()
			KEY_G:
				next_squad()
			KEY_X:
				set_tool("demolish")
			KEY_TAB:
				hud.bar.next_tier()
			KEY_SPACE:
				set_speed(1.0 if speed == 0.0 else 0.0)
			KEY_F5:
				save_game()
			KEY_F9:
				load_game()
			_:
				if e.keycode >= KEY_1 and e.keycode <= KEY_9 and hud.bar.tool_at(e.keycode - KEY_1):
					set_tool(hud.bar.tool_at(e.keycode - KEY_1))


## The player picked other colours for the panels: a new Hud in place of the old one, open on the same things.
func repaint_hud() -> void:
	var old := hud
	hud = Hud.new()
	add_child(hud)
	move_child(hud, old.get_index())
	hud.setup(self)
	hud.take_over(old)
	old.queue_free()


func set_speed(v: float) -> void:
	speed = v
	for s in ships:
		s.game_speed = v
	for s in army.squads:
		s.game_speed = v
	hud.set_speed(v)


## Whether there is anything for Esc to put away before it opens the game menu.
func _busy() -> bool:
	return road_start != NO_HEX or not moving.is_empty() or tool != "" or not selected.is_empty() or selected_ship != null \
		or not selected_squads.is_empty() or hud.bar.menu.visible or hud.bar.settle.visible


## Esc / right click: drop the road or the block of houses being drawn first, then the tool.
func _cancel() -> void:
	if road_start != NO_HEX or house_from != NO_HEX:
		road_start = NO_HEX
		house_from = NO_HEX
		message = ""
		_refresh_preview()
		hud.update_info()
	elif moving:
		set_tool("move")  # put it back, pick another
	elif tool == "" and (hud.bar.menu.visible or hud.bar.settle.visible) and selected.is_empty() and selected_ship == null:
		hud.bar.toggle_menu()
	else:
		set_tool("")


func set_tool(id: String) -> void:
	tool = id
	moving = {}
	if id != "warehouse":
		colony_ship = null
	road_start = NO_HEX
	house_from = NO_HEX
	hud.set_tool(id)
	message = ""
	_refresh_preview()
	hud.update_info()


func _apply() -> void:
	if tool == "":
		_select()
	elif tool == "escort":
		_set_escort()
	elif tool.begins_with("stop"):
		_set_stop(int(tool.right(1)))
	elif moving:
		_put_down()
	elif tool == "move":
		_pick_up()
	elif tool == "upgrade":
		var b: Dictionary = world.occupant.get(hover, {})
		if b.is_empty() or not world.is_house(b["type"]):
			message = "Click a house"
		elif not is_same(b, _upgraded):
			_upgraded = b
			upgrade_house(b)
	elif tool == "copy":
		var b: Dictionary = world.occupant.get(hover, {})
		if b.is_empty() or world.types[b["type"]].get("enemy", false):
			message = "Click a building to copy"
		else:
			set_tool(b["type"])
			rot = b.get("rot", 0)
	elif tool in World.ROADS:
		_road_click()
	elif tool == "demolish":
		var o: Dictionary = world.occupant.get(hover, {})
		if not o.is_empty() and (world.types[o["type"]].get("enemy", false) or not world.is_mine(o["island"])):
			message = "Not yours to pull down"
			return
		var b := world.remove_at(hover)
		shipyard.scrap(b)
		if b.has("node"):
			b["node"].queue_free()
		if is_same(b, selected):
			_select_none()
	elif world.terrain.has(hover):
		message = _build_problem(tool, origin, rot)
		if message.is_empty():
			var isle: int = world.island[origin]
			var founding := colony_ship != null and tool == "warehouse"
			var first := tool == "warehouse" and not founding and not settling().is_empty()
			if founding:
				_pay_colony(isle)
			else:
				economy.pay(tool, isle)
			if not world.is_mine(isle):  # a colony, or building on a free island in sandbox
				world.claim_island(isle)
			var b := world.place(tool, origin, rot)
			_add_view(b)
			if founding or first:  # settled: the harbour leaves the hand
				set_tool("")
				message = "%s is yours! Unload the ship into the new harbour" % world.islands[isle]["name"] if founding else "Your harbour stands. Now build houses"
				hud.update_info()
				hud.update_stats()
				return
			if world.types[tool].has("produce") and not world.depot_near(b):
				message = "No harbour or warehouse within 12 tiles: nobody will collect its goods, so it stops when full"
			var area: Dictionary = world.types[tool].get("area", {})
			if area:  # straight on to its fields
				set_tool(area["module"])
				message = "Now place its %s: %d tiles within %d tiles" % [world.types[area["module"]]["name"].to_lower(), area["tiles"], area["radius"]]
	_refresh_preview()
	hud.update_info()
	hud.update_stats()


## The houses of the block dragged from house_from to the mouse: [{at, why, fits}, ...]. why is "" for those that will
## be built; the others don't fit where they are, or the island can't pay for that many.
func house_plan() -> Array:
	var lo := house_from
	var hi := house_from
	for h in world.footprint(tool, house_from, rot):
		lo = lo.min(h)
		hi = hi.max(h)
	var size := hi - lo + Vector2i.ONE
	var d := hover - house_from
	var n := (d.abs() / size).clampi(0, BLOCK - 1) + Vector2i.ONE
	var way := Vector2i(-1 if d.x < 0 else 1, -1 if d.y < 0 else 1)
	var isle: int = world.island.get(house_from, -1)
	var count := 1
	var out := []
	for j in n.y:
		for i in n.x:
			var at := house_from + Vector2i(i, j) * size * way
			var why := economy.lock_problem(tool)
			if why.is_empty():
				why = world.check(tool, at, rot)
			if why.is_empty():
				why = _claim_problem(isle) if world.island[at] == isle else "That is another island"
			var fits := why.is_empty()
			if fits:
				why = economy.cost_problem_of(_times(world.types[tool]["cost"], count), isle)
				if why.is_empty():
					count += 1
			out.append({"at": at, "why": why, "fits": fits})
	return out


func _times(cost: Dictionary, n: int) -> Dictionary:
	var out := {}
	for g in cost:
		out[g] = cost[g] * n
	return out


## ["6 houses, 12 wood", "2 don't fit  ·  Not enough wood for 3 more"]: what will be built, and what keeps the rest.
func _plan_text(plan: Array) -> Array:
	var n := plan.filter(func(p: Dictionary) -> bool: return p["why"].is_empty()).size()
	var price := _times(world.types[tool]["cost"], n)
	var sum := "%d house%s, %s" % [n, "" if n == 1 else "s", "free" if economy.sandbox else ", ".join(price.keys().map(func(g: String) -> String: return "%d %s" % [price[g], g]))]
	var parts := PackedStringArray()
	var blocked := plan.filter(func(p: Dictionary) -> bool: return not p["fits"]).size()
	if blocked:
		parts.append("%d do%s fit" % [blocked, "esn't" if blocked == 1 else "n't"])
	var poor := plan.filter(func(p: Dictionary) -> bool: return p["fits"] and not p["why"].is_empty())
	if poor:
		parts.append("%s for %d more" % [poor[0]["why"], poor.size()])
	return [sum, "  ·  ".join(parts)]


## The mouse lets go: builds what fits of the block. A plain click is a block of one.
func _build_block() -> void:
	if house_from == NO_HEX:
		return
	var plan := house_plan() if world.terrain.has(hover) else []
	house_from = NO_HEX
	if plan.size() == 1:
		origin = plan[0]["at"]
		_apply()
		return
	var built := 0
	for p: Dictionary in plan:
		if p["why"].is_empty():
			var isle: int = world.island[p["at"]]
			economy.pay(tool, isle)
			if not world.is_mine(isle):  # on a free island in sandbox
				world.claim_island(isle)
			_add_view(world.place(tool, p["at"], rot))
			built += 1
	var said: String = "%d houses built" % built if built > 1 else "House built" if built else plan[0]["why"] if plan else ""
	_refresh_preview()
	message = said
	hud.update_info()
	hud.update_stats()


## Move tool, first click: picks up the building under the mouse. It stays where it is until it is put down.
func _pick_up() -> void:
	var b: Dictionary = world.occupant.get(hover, {})
	message = "Click a building to move" if b.is_empty() else move_problem(b)
	if message.is_empty():
		set_tool(b["type"])
		moving = b
		rot = b.get("rot", 0)
		hud.set_tool(tool)


## Why a building can't be moved at all ("" if it can).
func move_problem(b: Dictionary) -> String:
	if world.types[b["type"]].get("enemy", false) or not world.is_mine(b["island"]):
		return "Not yours to move"
	if b["type"] in World.ROADS:
		return "Roads can't be moved: draw a new one"
	if b["type"] == "warehouse":
		return "The harbour can't be moved: ships are bound for its quay"
	return ""


## Move tool, second click: puts the building down with its people, goods and progress.
func _put_down() -> void:
	if not world.occupant.has(moving["tiles"][0]) or not is_same(world.occupant[moving["tiles"][0]], moving):  # torn down meanwhile
		set_tool("move")
		return
	message = world.check_move(moving, origin, rot)
	if message.is_empty():
		var b := moving
		world.move(b, origin, rot)
		if b.has("node"):
			b["node"].queue_free()
		_add_view(b)
		set_tool("move")
		message = "%s moved" % world.types[b["type"]]["name"]


func own_ships() -> Array:
	return ships.filter(func(s: Ship) -> bool: return not s.is_enemy())


func own_squads() -> Array:
	return army.squads.filter(func(s: Squad) -> bool: return s.side == "player" and s.aboard == null)


## Selects the next of the player's ships and brings it into view.
func next_ship() -> void:
	var list := own_ships()
	_show_next("ship", list, "You have no ships yet: build one at a shipwright")


func next_squad() -> void:
	_show_next("squad", own_squads(), "You have no soldiers on land: train some at a barracks")


func _show_next(kind: String, list: Array, none: String) -> void:
	if tool:
		set_tool("")
	if list.is_empty():
		message = none
		hud.update_info()
		return
	_turn_of[kind] = (_turn_of[kind] + 1) % list.size()
	var it = list[_turn_of[kind]]
	_select_none()
	if kind == "ship":
		selected_ship = it
	else:
		selected_squads.append(it)
	look(it.plane_pos(), rig.dist)
	_selection_changed()


## Road tool: the first click picks the start, the second builds the route there and starts the next leg.
func _road_click() -> void:
	if not world.terrain.has(hover):
		return
	if road_start == NO_HEX:
		if _claim_problem(world.island.get(hover, 0)):
			message = _claim_problem(world.island.get(hover, 0))
		elif world.road_ok(hover, world.island.get(hover, -1)):
			road_start = hover
			message = "Now click where the road ends"
		else:
			message = "A road can't start here"
		return
	var path := world.road_path(road_start, hover)
	if path.is_empty():
		message = "No way through for a road"
		return
	var built := 0
	for h in path:
		if not _needs_road(h):
			continue
		var why := economy.cost_problem(tool, world.island[h])
		if why:
			message = "%s: built %d of %d tiles" % [why, built, _new_road(path)]
			road_start = NO_HEX
			return
		economy.pay(tool, world.island[h])
		var old := world.remove_at(h)  # a dirt path paved over
		if old.has("node"):
			old["node"].queue_free()
		_add_view(world.place(tool, h, 0))
		built += 1
	road_start = hover  # carry on from here
	message = "Road built (%d tiles). Click to continue it, Esc to stop" % built


## How many tiles of a route still need building.
func _new_road(path: Array[Vector2i]) -> int:
	return path.filter(_needs_road).size()


## Whether the road tool builds on h: open ground, or a dirt path under the stone-road tool.
func _needs_road(h: Vector2i) -> bool:
	return not world.occupant.has(h) or (tool == "road" and world.occupant[h]["type"] == "path")


## The rotation that turns a harbour at h with its quay (the model's front) to the open sea, or -1.
func _harbour_rot(h: Vector2i, min_face := -2.0, mirrored := false) -> int:
	var best := min_face
	var best_r := -1
	for k in Tile.TURNS:
		var r := k + (Tile.TURNS if mirrored else 0)
		var probe := {"tiles": world.footprint("warehouse", h, r), "rot": r}
		if not world.check("warehouse", h, r).is_empty() or not sea.has_dock(probe):
			continue
		var to := (Tile.to_plane(sea.dock(probe)) - Tile.center(probe["tiles"])).normalized()
		var face := Vector2(sin(-r * TAU / Tile.TURNS), cos(-r * TAU / Tile.TURNS)).dot(to)
		if face > best:
			best = face
			best_r = r
	return best_r


## Turns a building node by rot (see World.footprint): TURNS and up are mirrored.
func _turn(node: Node3D, r: int) -> void:
	node.rotation.y = -(r % Tile.TURNS) * TAU / Tile.TURNS


## Stands a building on its plot (see Land.plot_plane): on a hillside it leans with the hill. What stands at the water
## stays level.
func _stand(node: Node3D, id: String, tiles: Array) -> void:
	var c := Tile.center(tiles)
	var plane := world.land.plot_plane(id, tiles)
	var n := Vector3(-plane.y, 1.0, -plane.z).normalized()
	var axis := Vector3.UP.cross(n)
	if axis.length() > 0.001:
		node.basis = Basis(axis.normalized(), acos(n.y)) * node.basis
	node.position = Vector3(c.x, plane.x, c.y)


func _build_problem(id: String, h: Vector2i, r: int) -> String:
	if moving:
		return world.check_move(moving, h, r)
	var why := economy.lock_problem(id)
	if why:
		return why
	why = world.check(id, h, r)
	if why:
		return why
	var isle: int = world.island[h]
	if colony_ship and id == "warehouse":
		return _colony_problem(isle, world.footprint(id, h, r))
	why = _claim_problem(isle)
	return why if why else economy.cost_problem(id, isle)


## Why the player may not build on an island ("" if they may): it must be theirs. Sandbox lets them anywhere.
func _claim_problem(isle: int) -> String:
	if world.is_mine(isle) or economy.sandbox:
		return ""
	var name: String = world.islands[isle]["name"]
	if world.owner(isle) == "pirates":
		return "Pirates hold %s: take their stockade with soldiers first" % name
	return "%s isn't yours yet: sail a ship with %d wood to its coast and found a colony" % [name, COLONY_WOOD]


func _select(add := false) -> void:
	var sq := squad_at_mouse()
	if add and sq and not sq.is_enemy():  # Shift: add or take away one squad
		if sq in selected_squads:
			selected_squads.erase(sq)
		else:
			selected_squads = _my_squads()
			selected_squads.append(sq)
		selected = {}
		selected_ship = null
		_selection_changed()
		return
	_select_none()
	if sq:
		selected_squads.append(sq)
	else:
		selected_ship = ship_at_mouse()
		if selected_ship == null:
			selected = world.occupant.get(hover, {})
	_selection_changed()


func _selection_changed() -> void:
	hud.store_panel.follow(selected)
	_refresh_preview()
	hud.rebuild_actions()
	hud.update_details()
	hud.update_stats()


func _select_none() -> void:
	selected = {}
	selected_ship = null
	selected_squads.clear()
	hud.store_panel.follow({})
	hud.rebuild_actions()
	hud.update_details()


func current_island() -> int:
	if not selected.is_empty():
		return selected["island"]
	if hud and is_instance_valid(hud.store_panel.ship):  # a ship being loaded: the island it lies at
		return hud.store_panel.quay["island"]
	return world.nearest_island(Vector2(rig.position.x, rig.position.z))


## Where a screen point meets the land (hills and mountains included) or the sea, or Vector3.INF.
## Walks down the view ray in small steps until it is below the ground under it.
func terrain_at(screen: Vector2) -> Vector3:
	var top := world.land.top + 0.2  # above the highest peak
	var p := rig.ground_at(screen)
	if p == Vector3.INF:
		return p
	var from := rig.cam.project_ray_origin((screen - rig.picture_offset()) / rig.picture_scale())
	var dir := rig.cam.project_ray_normal((screen - rig.picture_offset()) / rig.picture_scale())
	var t := (top - from.y) / dir.y
	var step := 0.15 / -dir.y
	for i in ceili(top / 0.15) + 2:
		var q := from + dir * t
		var ground := maxf(0.0, TerrainChunk.height_at(world, Vector2(q.x, q.z)))
		if q.y <= ground:
			return q
		t += step
	return p


# --- soldiers ----------------------------------------------------------------

## The player's squads in the selection that are still alive and on land.
func _my_squads() -> Array[Squad]:
	var out: Array[Squad] = []
	for s in selected_squads:
		if is_instance_valid(s) and s.side == "player" and army.squads.has(s) and s.aboard == null:
			out.append(s)
	return out


func squad_at_mouse() -> Squad:
	var p := terrain_at(get_viewport().get_mouse_position())
	if p == Vector3.INF:
		return null
	var best: Squad = null
	var best_d := 1.3
	for s in army.squads:
		var d := s.plane_pos().distance_to(Vector2(p.x, p.z))
		if s.aboard == null and d < best_d:
			best = s
			best_d = d
	return best


## Every squad of yours inside a box drawn on the screen.
## The player's selected ships, the one the panel is about first.
func _my_ships() -> Array[Ship]:
	var out: Array[Ship] = []
	if not is_instance_valid(selected_ship) or selected_ship.is_enemy():
		return out
	out.append(selected_ship)
	if selected_ship in fleet:
		for s in fleet:
			if is_instance_valid(s) and s != selected_ship and ships.has(s):
				out.append(s)
	return out


## Where a point of the world is on the screen.
func _on_screen(p: Vector3) -> Vector2:
	return rig.cam.unproject_position(p) * rig.picture_scale() + rig.picture_offset()


## Picks the soldiers in the box; with none in it, the ships it touches.
func _box_select(r: Rect2, add: bool) -> void:
	var kept: Array[Ship] = []
	if add:
		kept = _my_ships()
	if not add:
		_select_none()
	selected = {}
	selected_ship = null
	for s in army.squads:
		if s.side != "player" or s.aboard or s in selected_squads:
			continue
		if r.has_point(_on_screen(s.global_position + Vector3(0, 0.3, 0))):
			selected_squads.append(s)
	if selected_squads.is_empty():
		fleet = kept
		for s in ships:
			if s.is_enemy() or s in fleet or rig.cam.is_position_behind(s.global_position):
				continue
			var at := _on_screen(s.global_position)
			var hull := at.distance_to(_on_screen(s.global_position + rig.cam.global_basis.x * 1.2))  # touching it is enough
			if r.intersects(Rect2(at - Vector2.ONE * hull, Vector2.ONE * hull * 2.0)):
				fleet.append(s)
		if fleet:
			selected_ship = fleet[0]
	_selection_changed()


## Right click with soldiers selected: march there in a loose block, attack the enemy squad or stockade under
## the mouse, or go aboard one of your ships (they march to the shore by it and board when it is near).
func order_squads(p: Vector3) -> void:
	var list := _my_squads()
	if list.is_empty() or p == Vector3.INF:
		return
	var at := Vector2(p.x, p.z)
	var foe := squad_at_mouse()
	var ship := ship_at_mouse()
	var b: Dictionary = world.occupant.get(Tile.from_plane(at), {})
	if foe and foe.is_enemy():
		for s in list:
			s.target = foe
			s.ordered = false
			s.path = world.march_route(s.plane_pos(), foe.plane_pos())
		message = "Attack the %s!" % foe.title.to_lower()
	elif not b.is_empty() and world.types[b["type"]].get("enemy", false):
		for s in list:
			s.target = b
			s.ordered = false
			s.path = world.march_route(s.plane_pos(), world.gate(b))
		message = "Storm the stockade!"
	elif ship and not ship.is_enemy():
		var h := army.shore(ship)
		if h == Vector2i.MAX:
			message = "Bring the ship closer to the shore first"
		else:
			for s in list:
				s.set_meta("board", ship)
				s.target = null
				s.ordered = true
				s.path = world.march_route(s.plane_pos(), Tile.to_plane(h))
			message = "Marching to board the %s" % ship.title
	elif not world.island.has(Tile.from_plane(at)):
		message = "Soldiers can't walk on water: right-click one of your ships to go aboard"
	else:
		var moved := 0
		for i in list.size():
			var s := list[i]
			var off := Vector2((i % 3 - 1) * 1.5, (i / 3) * 1.4)
			var path := world.march_route(s.plane_pos(), at + off)
			if path.is_empty():
				path = world.march_route(s.plane_pos(), at)
			if path.is_empty():
				continue
			s.path = path
			s.ordered = true
			s.target = null
			s.fighting = false
			s.remove_meta("board")
			moved += 1
		message = "" if moved else "No way there on foot: carry them by ship to another island"
	hud.update_info()


## Squads sent aboard a ship go on once it lies close enough.
func _board_waiting() -> void:
	for s in army.squads.duplicate():
		if not s.has_meta("board") or s.aboard:
			continue
		var ship: Ship = s.get_meta("board")
		if not is_instance_valid(ship) or not ships.has(ship):
			s.remove_meta("board")
		elif army.embark(ship, [s]) == 1:
			s.remove_meta("board")
			selected_squads.erase(s)
			message = "%s is aboard the %s" % [s.title, ship.title]
			hud.update_info()
			hud.rebuild_actions()
			hud.update_details()
		elif s.path.is_empty():
			s.remove_meta("board")
			message = "%s can't reach the %s: no room, or the ship is too far from the shore" % [s.title, ship.title]
			hud.update_info()


func land_troops(s: Ship) -> void:
	var n := army.land(s)
	message = ("%d squad%s ashore" % [n, "" if n == 1 else "s"]) if n else "No open shore within reach of the ship"
	hud.update_info()
	hud.rebuild_actions()
	hud.update_details()


func _make_squad(kind: String, at: Vector2, side: String) -> Squad:
	var s := Squad.make(kind, world, at)
	s.side = side
	s.game_speed = speed
	squad_root.add_child(s)
	army.add(s)
	var bar := _health_bar(Vector2(1.1, 0.14), 0.85, side != "player")  # its strength over its head, like a ship's hull
	s.add_child(bar)
	s.set_meta("bar", bar)
	_update_squad_bar(s)
	return s


func _update_squad_bar(s: Squad) -> void:
	var bar: MeshInstance3D = s.get_meta("bar")
	var share := clampf(s.hp / s.max_hp(), 0.0, 1.0)
	bar.visible = share < 1.0 or s.fighting or s in selected_squads
	bar.scale.x = maxf(share, 0.02)


## A ship the army needs (the raiders' ship): spawned on the sea with its view.
func _make_ship(kind: String, at: Vector2) -> Ship:
	var s := Ship.new()
	s.set_kind(kind)
	s.position = Vector3(at.x, 0, at.y)
	ships.append(s)
	_dress(s)
	return s


func _on_squad_removed(s: Squad) -> void:
	selected_squads.erase(s)
	s.queue_free()
	hud.rebuild_actions()
	hud.update_details()


# --- colonies -------------------------------------------------------------------

## The island a ship lies off, if it isn't yours (free or held by pirates), or -1.
func colony_island(s: Ship) -> int:
	var c := Tile.from_plane(s.plane_pos())
	for r in range(1, 7):
		for h in Tile.within(c, r):
			if Tile.distance(h, c) == r and world.island.has(h) and not world.is_mine(world.island[h]):
				return world.island[h]
	return -1


## What the settling screen is about: {island, ship}. The free island the selected ship lies off, or, as long as the
## player has no harbour at all, their first island (ship: null). {} if there is nothing to settle.
func settling() -> Dictionary:
	if is_instance_valid(selected_ship) and not selected_ship.is_enemy():
		var i := colony_island(selected_ship)
		if i >= 0 and world.owner(i) == "":
			return {"island": i, "ship": selected_ship}
	var home := range(world.islands.size()).find_custom(world.is_mine)
	if home < 0 or world.buildings.any(func(b: Dictionary) -> bool: return b["type"] == "warehouse" and world.is_mine(b["island"])):
		return {}
	return {"island": home, "ship": null}


func settle_cost(t: Dictionary) -> Dictionary:
	var cost: Dictionary = world.types["warehouse"]["cost"]
	return {"gold": cost.get("gold", 0), "wood": COLONY_WOOD} if t["ship"] else cost


## Why it can't be paid for yet ("" if it can).
func settle_problem(t: Dictionary) -> String:
	if t["ship"] == null:
		return economy.cost_problem("warehouse", t["island"])
	if economy.sandbox:
		return ""
	if economy.gold < world.types["warehouse"]["cost"].get("gold", 0):
		return "Not enough gold"
	if t["ship"].cargo.get("wood", 0.0) < COLONY_WOOD:
		return "The ship needs %d wood in its hold to build the harbour" % COLONY_WOOD
	return ""


## Start placing the colony's harbour from this ship's hold.
func found_colony(s: Ship) -> void:
	var i := colony_island(s)
	if i < 0 or world.owner(i) != "":
		return
	set_tool("warehouse")
	colony_ship = s
	message = "Place the harbour on the coast of %s, near the ship" % world.islands[i]["name"]
	hud.update_info()


func _colony_problem(isle: int, tiles: Array[Vector2i]) -> String:
	if isle != colony_island(colony_ship):
		return "Found the colony on %s, near the ship" % world.islands[colony_island(colony_ship)]["name"] if colony_island(colony_ship) >= 0 else "The ship has sailed away from the coast"
	if Tile.center(tiles).distance_to(colony_ship.plane_pos()) > 16.0:
		return "Too far from the ship: put the harbour on the coast close to it"
	return settle_problem({"island": isle, "ship": colony_ship})


func _pay_colony(isle: int) -> void:
	if economy.sandbox:
		return
	economy.gold -= world.types["warehouse"]["cost"].get("gold", 0)
	colony_ship.unload("wood", COLONY_WOOD)


## The harbour of yours a ship lies at (its quay within reach), or {}.
func harbour_at(s: Ship) -> Dictionary:
	for b in world.buildings:
		if b["type"] == "warehouse" and world.is_mine(b["island"]) and sea.has_dock(b) \
				and Tile.to_plane(sea.dock(b)).distance_to(s.plane_pos()) < 4.0:
			return b
	return {}


## Whether a ship of yours lies still at one of your harbours, ready to be loaded by hand. One that only calls there on
## its route is not.
func moored(s: Variant) -> bool:
	return is_instance_valid(s) and ships.has(s) and not s.is_enemy() and s.path.is_empty() and s.wait <= 0.0 and not harbour_at(s).is_empty()


## Your ships that lie so at an island.
func moored_at(i: int) -> Array:
	return ships.filter(func(s: Ship) -> bool: return moored(s) and harbour_at(s)["island"] == i)


# --- ships -----------------------------------------------------------------

func ship_at_mouse() -> Ship:
	var p := rig.ground_at(get_viewport().get_mouse_position())
	if p == Vector3.INF:
		return null
	for s in ships:
		if s.plane_pos().distance_to(Vector2(p.x, p.z)) < (4.0 if s.kind == "kraken" else 1.8):
			return s
	return null


func _spawn_ship(h: Vector2i, kind := "trade") -> Ship:
	var s := Ship.new()
	s.set_kind(kind)
	var used := ships.map(func(o): return o.title)
	var free := Ship.NAMES.filter(func(n): return n not in used)
	s.title = free[0] if free else "%s %d" % [Ship.NAMES[ships.size() % Ship.NAMES.size()], ships.size()]
	s.position = Tile.to_world(h)
	s.arrived.connect(_on_ship_arrived)
	s.departed.connect(_on_ship_departed)
	ships.append(s)
	_dress(s)
	return s


## The view of a ship: model and health bar.
func _dress(s: Ship) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Models.ship(s.kind)
	s.add_child(m)
	var bar := _health_bar(Vector2(2.0, 0.22), 5.0 if s.kind == "kraken" else 2.4, s.is_enemy())
	s.add_child(bar)
	s.bar = bar
	s.game_speed = speed
	add_child(s)
	_update_bar(s)


## A flat bar that always faces the camera and shows through everything: red for enemies, olive for your own.
## Its x scale is the share of strength left.
func _health_bar(size: Vector2, y: float, enemy: bool) -> MeshInstance3D:
	var bar := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	bar.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.no_depth_test = true
	mat.albedo_color = Color("c0392b") if enemy else Color("6d8a3a")
	bar.material_override = mat
	bar.position.y = y
	return bar


func _update_bar(s: Ship) -> void:
	var share := clampf(s.hp / float(s.stats()["hp"]), 0.0, 1.0)
	s.bar.visible = share < 1.0 or s.is_enemy()
	s.bar.scale.x = maxf(share, 0.02)


## Sunk ships keel over and go under; ships that sail away just vanish.
func _on_ship_removed(s: Ship) -> void:
	army.lost_with(s)
	if s == colony_ship:
		set_tool("")
	if s == selected_ship:
		var rest := _my_ships()
		rest.erase(s)
		_select_none()
		if rest:  # another one of them takes the lead
			fleet = rest
			selected_ship = rest[0]
			_selection_changed()
	if s.hp > 0:
		s.queue_free()
		return
	s.bar.visible = false
	s.game_speed = 0.0
	var tw := create_tween()
	tw.tween_property(s, "rotation:x", 1.2, 2.0)
	tw.parallel().tween_property(s, "position:y", -2.5, 2.5)
	tw.tween_callback(s.queue_free)


func build_ship(yard: Dictionary, kind := "trade") -> void:
	var why := shipyard.problem(yard, kind)
	message = why
	if why.is_empty() and shipyard.order(yard, kind) and not economy.sandbox:
		message = "%s ordered" % Ship.KINDS[kind]["name"]
	_show_slip(yard)
	hud.update_info()
	hud.update_stats()
	hud.update_details()


func cancel_ship(yard: Dictionary, k: int) -> void:
	shipyard.cancel(yard, k)
	message = "Order cancelled: its price is back" if not economy.sandbox else ""
	_show_slip(yard)
	hud.update_info()
	hud.update_stats()
	hud.update_details()


## A finished ship goes into the water. The key for the next ship goes to this one.
func _launch(yard: Dictionary, kind: String) -> Ship:
	var s := _spawn_ship(sea.dock(yard), kind)
	_turn_of["ship"] = own_ships().size() - 2
	return s


func route_ok(s: Ship) -> bool:
	return s.stops.all(func(b): return not b.is_empty() and world.buildings.has(b))


## Send the ship toward the spot it was ordered to, else its current stop (idle when the route is incomplete).
func _sail(s: Ship) -> void:
	s.path = PackedVector2Array()
	if s.goto != Vector2.INF:
		s.path = sea.route(s.plane_pos(), s.goto)
	elif route_ok(s):
		s.path = sea.to_dock(s.plane_pos(), s.stops[s.leg])


## Right click with ships selected: the first sails to that spot, the others to open water round it.
func order_ships(p: Vector3) -> void:
	var list := _my_ships()
	order_ship(list[0], p)
	if message or p == Vector3.INF:
		return
	var spots := [p]
	if sea.is_sea(Vector2(p.x, p.z)):  # at a harbour they all go to its quay
		for ring in [1, 2, 3]:
			for k in ring * 6:
				var at := p + Vector3(FLEET_GAP * ring, 0, 0).rotated(Vector3.UP, TAU * k / (ring * 6))
				if sea.is_sea(Vector2(at.x, at.z)):
					spots.append(at)
	for k in range(1, list.size()):
		order_ship(list[k], spots[k % spots.size()])
		if message:  # that spot can't be reached: next to the first, then
			order_ship(list[k], p)


## Right click with a ship selected: sail to that spot on the sea, or to a harbour's quay. It leaves its route
## and any escort and anchors there until sent on or put back on its route.
func order_ship(s: Ship, p: Vector3) -> void:
	if p == Vector3.INF:
		return
	var at := Vector2(p.x, p.z)
	var b: Dictionary = world.occupant.get(Tile.from_plane(at), {})
	var quay: bool = b.get("type") == "warehouse" and sea.has_dock(b)
	if quay:
		at = Tile.to_plane(sea.dock(b))
	elif not sea.is_sea(at):
		message = "Ships sail only on the open sea"
		hud.update_info()
		return
	var path := sea.to_dock(s.plane_pos(), b) if quay else sea.route(s.plane_pos(), at)
	if path.is_empty():
		message = "No way there by sea"
		hud.update_info()
		return
	s.goto = at
	s.escort = null
	s.wait = 0.0
	s.path = path
	message = ""
	hud.update_info()
	hud.rebuild_actions()
	hud.update_details()


## The selected ship: a gold ring round it, its course dotted across the water, and a terracotta ring where
## a right-click order sends it. Redrawn every frame as it sails.
func _draw_ship_marks() -> void:
	var im: ImmediateMesh = ship_marks.mesh
	im.clear_surfaces()
	var marked := false
	for q in selected_squads:  # soldiers: a ring under each squad, its march dotted, a red ring on its foe
		if not is_instance_valid(q) or q.aboard:
			continue
		if not marked:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			marked = true
		var y := q.position.y + 0.05
		_ring(im, q.plane_pos(), 0.95, 0.09, SHIP_RING if q.side == "player" else BAD_COLOR, y)
		var from := q.plane_pos()
		var walked := 1.2
		for p in q.path:
			var d := p - from
			while walked < d.length():
				var c := from + d.normalized() * walked
				_ring(im, c, 0.11, 0.11, COURSE, TerrainChunk.height_at(world, c) + 0.06)
				walked += 0.6
			walked -= d.length()
			from = p
		if q.target != null and army.squads.has(q.target) if q.target is Squad else q.target != null and world.buildings.has(q.target):
			var tp: Vector2 = q.target.plane_pos() if q.target is Squad else world.gate(q.target)
			_ring(im, tp, 1.0 if q.target is Squad else 2.2, 0.1, GOTO_MARK, TerrainChunk.height_at(world, tp) + 0.06)
	var s := selected_ship
	if s == null or not ships.has(s):
		if marked:
			im.surface_end()
		return
	if not marked:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for one: Ship in _my_ships() if not s.is_enemy() else [s]:
		_draw_ship_mark(im, one)
	im.surface_end()


func _draw_ship_mark(im: ImmediateMesh, s: Ship) -> void:
	var r := 4.2 if s.kind == "kraken" else 1.7
	_ring(im, s.plane_pos(), r, 0.12, SHIP_RING if not s.is_enemy() else BAD_COLOR)
	if not s.is_enemy() and not s.path.is_empty():
		var from := s.plane_pos()
		var walked := 0.0
		for p in s.path:  # dashes, evenly spaced over the whole course
			var d := p - from
			while walked < d.length():
				if walked > r:
					var c := from + d.normalized() * walked
					_ring(im, c, 0.2, 0.2, COURSE)
				walked += 0.9
			walked -= d.length()
			from = p
	if s.goto != Vector2.INF and not s.is_enemy():
		var pulse := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.006)
		_ring(im, s.goto, 0.7 * pulse, 0.12, GOTO_MARK)
		_ring(im, s.goto, 0.16, 0.16, GOTO_MARK)


## A flat ring on the water (a filled disc when the width reaches the middle).
func _ring(im: ImmediateMesh, c: Vector2, r: float, w: float, col: Color, y := 0.06) -> void:
	var n := 24 if r > 0.3 else 8
	var inner := maxf(0.0, r - w)
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var o0 := Vector2(cos(a0), sin(a0))
		var o1 := Vector2(cos(a1), sin(a1))
		var q := [c + o0 * r, c + o1 * r, c + o1 * inner, c + o0 * inner]
		for i in [0, 1, 2, 0, 2, 3]:
			im.surface_set_color(col)
			im.surface_add_vertex(Vector3(q[i].x, y, q[i].y))


## Drop a right-click order: back to the trade route, or anchored where it is.
func resume_route(s: Ship) -> void:
	s.goto = Vector2.INF
	_sail(s)
	hud.rebuild_actions()
	hud.update_details()


func anchor(s: Ship) -> void:
	s.goto = s.plane_pos()
	s.escort = null
	s.path = PackedVector2Array()
	hud.rebuild_actions()
	hud.update_details()


func _on_ship_arrived(s: Ship) -> void:
	if s.goto != Vector2.INF or not route_ok(s) or s.fighting or s.escort:  # an order, a chase or escort leg, not a stop
		return
	economy.trade(s, s.leg)
	s.wait = Ship.LOAD_TIME


func _on_ship_departed(s: Ship) -> void:
	s.leg = (s.leg + 1) % s.stops.size()
	_sail(s)


## Warships: the next click on one of your ships sets the ship to guard.
func pick_escort() -> void:
	set_tool("escort")
	message = "Click one of your ships to escort it"
	hud.update_info()


func _set_escort() -> void:
	var s := ship_at_mouse()
	if s == null or s.is_enemy() or s == selected_ship or selected_ship == null:
		message = "Click one of your other ships"
		return
	selected_ship.escort = s
	selected_ship.goto = Vector2.INF
	set_tool("")
	hud.rebuild_actions()
	hud.update_details()


func stop_escort(s: Ship) -> void:
	s.escort = null
	_sail(s)
	hud.rebuild_actions()
	hud.update_details()


## Start picking stop k of the selected ship: the next click on a harbour sets it.
func pick_stop(k: int) -> void:
	set_tool("stop%d" % k)
	message = "Click a harbour for stop %d" % (k + 1)
	hud.update_info()


func _set_stop(k: int) -> void:
	var b: Dictionary = world.occupant.get(hover, {})
	if b.get("type") != "warehouse":
		message = "That's not a harbour"
		return
	if selected_ship == null:
		return
	selected_ship.stops[k] = b
	if selected_ship.goto == Vector2.INF and selected_ship.path.is_empty() and selected_ship.wait <= 0.0:
		selected_ship.leg = 0
		_sail(selected_ship)
	set_tool("")
	hud.update_details()


func add_stop(s: Ship) -> void:
	s.add_stop()
	hud.rebuild_actions()
	hud.update_details()


func remove_stop(s: Ship) -> void:
	s.remove_stop()
	if s.wait <= 0.0:
		_sail(s)
	hud.rebuild_actions()
	hud.update_details()


func dedicate(temple: Dictionary, god: String) -> void:
	temple["god"] = god
	hud.rebuild_actions()
	hud.update_details()


func stop_name(s: Ship, k: int) -> String:
	var b: Dictionary = s.stops[k]
	if b.is_empty() or not world.buildings.has(b):
		return "not set"
	return world.islands[b["island"]]["name"]


func _berth(s: Ship) -> String:
	var b := harbour_at(s)
	return "At anchor" if b.is_empty() else "In harbour on %s" % world.islands[b["island"]]["name"]


func ship_status(s: Ship) -> String:
	if s.is_enemy():
		return "Hunting ships in the Deep" if s.fighting else "Lurking in the Deep"
	if s.fighting:
		return "Fighting!"
	if s.escort and ships.has(s.escort):
		return "Escorting a ship"
	if s.goto != Vector2.INF:
		return ("Sailing to the marked spot" if not s.path.is_empty() else _berth(s)) + ("  ·  route paused" if route_ok(s) else "")
	if not route_ok(s):
		return _berth(s)
	if s.wait > 0.0:
		return "Loading at " + stop_name(s, s.leg)
	return "Sailing to " + stop_name(s, s.leg)


# --- building views ----------------------------------------------------------

func _model_of(b: Dictionary) -> Dictionary:
	var def: Dictionary = world.types[b["type"]]
	if not def.has("model"):
		return {}
	if b.has("villa"):  # the first house of a villa carries the whole of it
		var all := world.villa(b)
		var shape := world.villa_shape(all)
		var place := (world.corner(b) - world.villa_corner(all)) / 2
		var m := Models.villa(shape, posmod(hash(b["villa"]), 2))
		return {"mesh": m["mesh"] if is_same(b, all[0]) else null, "spot": m["spots"][place.x + place.y * 2], "middle": all}
	var h: Vector2i = b["tiles"][0]
	return Models.building(def["model"], b.get("tier", 1), _variant(h), b.get("rot", 0) >= Tile.TURNS, world.plot_size(b["type"]))


## Which look a building gets, fixed by where it stands so neighbours differ (tier 1 houses have four).
func _variant(h: Vector2i) -> int:
	var args := OS.get_cmdline_user_args()
	if "--variant" in args:  # debug: show one look
		return int(args[args.find("--variant") + 1])
	return posmod(hash(h), 4)  # random-looking but fixed, so a save loads the same looks


## The 3D node for a building: its model and a worker. Roads and fields are drawn by the terrain.
func _add_view(b: Dictionary) -> void:
	if b["type"] == "house" and int(b.get("tier", 1)) >= World.VILLA and not b.has("villa"):
		_villas_new.append_array(world.join_villas())
		_villas_due = true  # its neighbours are drawn anew with the next frame
	var m := _model_of(b)
	if m.is_empty():
		return
	var node := Node3D.new()
	if not m.has("middle"):  # a villa looks to the front whichever way its houses were turned
		_turn(node, b.get("rot", 0))
	_stand(node, b["type"], b["tiles"])
	var mi := MeshInstance3D.new()
	mi.mesh = m["mesh"]
	node.add_child(mi)
	if m.has("middle"):
		var tiles := []
		for o: Dictionary in m["middle"]:
			tiles.append_array(o["tiles"])
		var off := Tile.center(tiles) - Tile.center(b["tiles"])
		mi.position = Vector3(off.x, 0, off.y)
		m["spot"] += mi.position
	var work: String = world.types[b["type"]].get("work", "sweep" if world.is_house(b["type"]) else "")
	if work:
		var w := Worker.make(work, hash(b["tiles"][0]))
		w.position = m["spot"]
		node.add_child(w)
		b["worker"] = w
	if b["type"] == "warehouse":
		_add_boat(b, node)
	if b["type"] == "fishery":  # its boat rides on the sea, however high the shore
		var boat := MeshInstance3D.new()
		boat.mesh = Models.harbour_boat()
		var flip := -1.0 if b.get("rot", 0) >= Tile.TURNS else 1.0
		var at: Vector3 = node.transform * Vector3(GrownFishery.BOAT.x * flip, 0, GrownFishery.BOAT.z)  # alongside the deck
		boat.position = node.transform.affine_inverse() * Vector3(at.x, -0.02, at.z)
		boat.rotation.y = 0.16 * flip
		node.add_child(boat)
	var top := 1.6  # the roof: the signs float over it
	for c in node.get_children():
		if c is MeshInstance3D and c.mesh:
			top = maxf(top, c.get_aabb().end.y)
	node.set_meta("top", top)
	building_root.add_child(node)
	b["node"] = node
	if b["type"] == "shipwright":
		_show_slip(b)


## The forts and the like on islands of their own (World.OUTPOSTS): only to look at so far.
func _add_outposts() -> void:
	for o: Dictionary in World.OUTPOSTS:
		var node := Node3D.new()
		node.name = o["name"]
		node.position = Vector3(o["center"].x, o["high"] + 0.13, o["center"].y)
		var mi := MeshInstance3D.new()
		mi.mesh = Models.building(o["model"])["mesh"]
		node.add_child(mi)
		var boat := MeshInstance3D.new()
		boat.mesh = Models.harbour_boat()
		boat.position = load("res://scripts/models/grown/%s.gd" % o["model"]).BOAT
		node.add_child(boat)
		building_root.add_child(node)


## The ship on a yard's slip, as far as it has got.
func _show_slip(b: Dictionary) -> void:
	if not b.has("node"):
		return
	var mi: MeshInstance3D = b["node"].get_node_or_null("Slip")
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Slip"
		mi.position = Slip.AT * Vector3(-1.0 if b.get("rot", 0) >= Tile.TURNS else 1.0, 1, 1)
		b["node"].add_child(mi)
	var o: Dictionary = Shipyard.orders(b)[0] if Shipyard.orders(b) else {}
	mi.mesh = Slip.hull(o["kind"], Slip.stage(Shipyard.done(o))) if o else null


## The harbour's own rowing boat, moored on the right of its pier (ships lie on the left), if there is water.
func _add_boat(b: Dictionary, node: Node3D) -> void:
	if b["tiles"].size() < 14:
		return
	var side: Vector2i = b["tiles"][1] - b["tiles"][0]
	for i: int in [12, 13]:
		if world.terrain.get(b["tiles"][i] + side, World.T.DEEP) not in World.WATER:
			return
	var boat := MeshInstance3D.new()
	boat.mesh = Models.harbour_boat()
	var at := GrownHarbour.BOAT
	boat.position = Vector3(-at.x if b.get("rot", 0) >= Tile.TURNS else at.x, -node.position.y - 0.02, at.z)
	node.add_child(boat)


## A carrier set out, turned round or got home: give it a figure (with a sack on the way back) or remove it.
func _on_carrier(c: Dictionary) -> void:
	if c.has("node"):
		c["node"].queue_free()
		c.erase("node")
	if c["done"]:
		return
	var w := Worker.make("haul" if c["back"] else "walk", hash(c["home"]["tiles"][0]))
	building_root.add_child(w)
	c["node"] = w


func _place_carriers() -> void:
	for c in logistics.carriers:
		if not c.has("node"):
			continue
		var w: Array = logistics.where(c)
		var a := Tile.to_plane(w[0])
		var b := Tile.to_plane(w[1])
		var p := a.lerp(b, w[2])
		var node: Node3D = c["node"]
		node.position = Vector3(p.x, TerrainChunk.height_at(world, p) + 0.03, p.y)
		if a != b:
			node.rotation.y = atan2(b.x - a.x, b.y - a.y)


func _on_upgraded(b: Dictionary) -> void:
	if b.has("node"):
		b["node"].queue_free()
	_villas_due = true
	_add_view(b)


var _villas_due := false  # houses were built, moved up or pulled down: look which stand together now
var _villas_new := []      # houses found to stand in another villa than before, still to be drawn


## Tier 3 houses side by side become one villa, drawn anew when a house joins or leaves (see World.join_villas).
func _join_villas() -> void:
	var changed := _villas_new + world.join_villas()
	_villas_new = []
	for b: Dictionary in changed:
		for h: Vector2i in b["tiles"]:
			_dirty_tiles[h] = true
		if b.has("node"):
			b["node"].queue_free()
			_add_view(b)


## Workers only move while their building is actually working; a marker floats over buildings with a problem
## (a red !) and over houses ready to move up a tier (a green arrow).
func _update_workers() -> void:
	for b in world.buildings:
		if b.has("worker"):
			var producing: bool = world.types[b["type"]].has("produce")
			b["worker"].active = not producing or b.get("status", "") == "Working"
			if b["type"] == "shipwright":
				b["worker"].active = not Shipyard.orders(b).is_empty() and economy.speed(b) > 0.0
				_show_slip(b)
	signs.update()


## Brings a place into the middle of the picture, however high it lies.
func look(p: Vector2, dist: float) -> void:
	rig.set_view(p, dist, maxf(0.0, TerrainChunk.height_at(world, p)))


## Selects a building and brings it into view.
func focus_on(b: Dictionary) -> void:
	_select_none()
	selected = b
	look(Tile.center(b["tiles"]), rig.dist)
	_refresh_preview()
	hud.rebuild_actions()
	hud.update_details()
	hud.update_stats()


## Moves the selected house up a tier, if it is ready and the island can pay.
func upgrade_selected() -> void:
	if not selected.is_empty() and world.is_house(selected["type"]):
		upgrade_house(selected)


func upgrade_house(b: Dictionary) -> void:
	var why := economy.upgrade_problem(b) if world.is_mine(b["island"]) else "Not your house"
	if why.is_empty():
		economy.upgrade(b)
		message = "Moved up to %s" % economy.tiers[b["tier"]]["name"]
	else:
		message = why
	hud.update_info()
	hud.update_stats()
	hud.rebuild_actions()
	hud.update_details()


# --- preview, selection and area overlay ---------------------------------------

func _refresh_preview() -> void:
	origin = hover
	why_not = ""
	if (world.types.get(tool, {}).get("requires") == "rock" or world.types.get(tool, {}).has("water")) and world.terrain.has(hover):
		var s := world.snap(tool, hover, rot >= Tile.TURNS)
		if s:
			origin = s[0]
			rot = s[1]
	if tool == "warehouse" and world.terrain.has(hover):
		var s := world.snap_quay(tool, hover, rot >= Tile.TURNS)  # the harbour moves up to the water and turns its quay to it by itself
		if s:
			origin = s[0]
			rot = s[1]
		else:
			var r := _harbour_rot(hover, -2.0, rot >= Tile.TURNS)
			if r >= 0:
				rot = r
	var im: ImmediateMesh = overlay.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var drew := false
	for c in ghost.get_children():
		c.queue_free()
	if not selected.is_empty():
		drew = _area_of(selected) or drew
		for h: Vector2i in selected["tiles"]:
			_fill(im, h, SELECT_COLOR)
			drew = true
	if selected_ship:
		for b: Dictionary in selected_ship.stops:
			if not b.is_empty():
				for h: Vector2i in b["tiles"]:
					_fill(im, h, SELECT_COLOR)
					drew = true
	if world.terrain.has(hover) and tool != "" and tool not in PICKERS and not tool.begins_with("stop"):
		_outlines(im, hover)
	if world.terrain.has(hover) and tool != "" and not tool.begins_with("stop"):
		var tiles: Array[Vector2i] = [hover]
		var color := BAD_COLOR
		if tool in PICKERS:
			if world.occupant.has(hover):
				var b: Dictionary = world.occupant[hover]
				tiles = b["tiles"]
				if tool == "move":
					why_not = move_problem(b)
				elif tool == "upgrade":
					why_not = economy.upgrade_problem(b) if world.is_house(b["type"]) else "Only houses move up"
				if tool != "demolish" and why_not.is_empty():
					color = OK_COLOR
			elif tool != "demolish":
				color = Color(1, 1, 1, 0.18)
		elif tool in World.ROADS:
			var isle: int = world.island.get(hover, -1)
			if road_start == NO_HEX:
				color = OK_COLOR if world.road_ok(hover, isle) else BAD_COLOR
				message = "Click where the road starts"
			else:
				tiles = world.road_path(road_start, hover)
				var n := _new_road(tiles)
				var cost: Dictionary = world.types[tool]["cost"]
				var price := {}
				for g in cost:
					price[g] = n * cost[g]
				color = OK_COLOR if not tiles.is_empty() and economy.cost_problem_of(price, isle) == "" else BAD_COLOR
				var parts := price.keys().map(func(g): return "%d %s" % [price[g], g])
				message = ("%s: %d new tiles, %s" % [world.types[tool]["name"], n, ", ".join(parts)]) if not tiles.is_empty() else "No way through for a road"
				if tiles.is_empty():
					tiles = [hover]
				_fill(im, road_start, SELECT_COLOR)
		elif house_from != NO_HEX:
			var plan := house_plan()
			for p: Dictionary in plan:
				var plot := world.footprint(tool, p["at"], rot)
				for h in plot:
					_fill(im, h, OK_COLOR if p["why"].is_empty() else BAD_COLOR)
				if p["why"].is_empty():
					_ghost(tool, plot)
			tiles = [] as Array[Vector2i]
			var said := _plan_text(plan)
			plan_sum = said[0]
			message = said[1]
		else:
			tiles = world.footprint(tool, origin, rot)
			why_not = _build_problem(tool, origin, rot)
			if why_not.is_empty():
				color = OK_COLOR
			var def: Dictionary = world.types[tool]
			var r: int = def.get("area", {}).get("radius", def.get("reach", 0))
			if r:
				for h in Tile.within(Tile.from_plane(Tile.center(tiles)), r):
					_fill(im, h, AREA_COLOR)
				for h in world.claim({"type": tool, "tiles": tiles}):  # what it would get, after older neighbours
					_fill(im, h, CLAIM_COLOR)
			if def.has("module_of"):
				for b in world.buildings:
					if b["type"] == def["module_of"] and Tile.distance(world.hub(b), hover) < 40:
						_area_of(b)
			if moving:
				for h: Vector2i in moving["tiles"]:  # where it stands now
					_fill(im, h, SELECT_COLOR)
			_ghost(tool, tiles)
		for h in tiles:
			_fill(im, h, color)
		drew = true
	elif world.occupant.has(hover) and tool == "" and not world.is_road(hover):  # open land stays free of any grid
		for h: Vector2i in world.occupant[hover]["tiles"]:
			_fill(im, h, Color(1, 1, 1, 0.18))
		drew = true
	if not drew:
		_fill(im, Vector2i.ZERO, Color(0, 0, 0, 0))  # a surface can't be empty
	im.surface_end()


## Shades the reach or field area of a building; true if it has one.
func _area_of(b: Dictionary) -> bool:
	var def: Dictionary = world.types[b["type"]]
	var r: int = def.get("area", {}).get("radius", def.get("reach", 0))
	if r == 0:
		return false
	for h in Tile.within(world.hub(b), r):
		_fill(overlay.mesh, h, AREA_COLOR)
	for h in world.claim(b):
		_fill(overlay.mesh, h, CLAIM_COLOR)
	return true


## While placing: an outline round every tile near the mouse, so the grid shows, built-on tiles in red-brown
## and tiles that can't be built on (water, rock, rivers) in grey.
func _outlines(im: ImmediateMesh, at: Vector2i) -> void:
	for h in Tile.within(at, OUTLINE_RANGE):
		var fade := 1.0 - Tile.distance(h, at) / float(OUTLINE_RANGE + 1)
		var o: Dictionary = world.occupant.get(h, {})
		var c := FREE_LINE
		if not o.is_empty():
			c = ROAD_LINE if o["type"] in World.ROADS else TAKEN_LINE
		elif world.terrain.get(h, World.T.DEEP) not in World.BUILDABLE:
			if world.terrain.get(h, World.T.DEEP) == World.T.DEEP:
				continue
			c = BLOCKED_LINE
		_outline(im, h, Color(c, c.a * fade))


func _outline(im: ImmediateMesh, h: Vector2i, color: Color) -> void:
	var c := Tile.to_plane(h)
	var y := _corner_heights(c, 0.05)
	for i in Tile.SIDES:
		var j := (i + 1) % Tile.SIDES
		var a0 := Tile.corner(c, i, 0.95)
		var a1 := Tile.corner(c, j, 0.95)
		var b0 := Tile.corner(c, i, 0.86)
		var b1 := Tile.corner(c, j, 0.86)
		for p: Vector3 in [Vector3(a0.x, y[i], a0.y), Vector3(a1.x, y[j], a1.y), Vector3(b1.x, y[j], b1.y),
				Vector3(a0.x, y[i], a0.y), Vector3(b1.x, y[j], b1.y), Vector3(b0.x, y[i], b0.y)]:
			im.surface_set_color(color)
			im.surface_add_vertex(p)


## How high the ground lies under a tile's four corners, for marks drawn on it.
func _corner_heights(c: Vector2, lift: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in Tile.SIDES:
		out.append(maxf(TerrainChunk.height_at(world, Tile.corner(c, i, 0.9)), 0.0) + lift)
	return out


func _fill(im: ImmediateMesh, h: Vector2i, color: Color) -> void:
	var c := Tile.to_plane(h)
	var y := _corner_heights(c, 0.04)
	var mid := maxf(TerrainChunk.height(world, h), 0.0) + 0.04
	for i in Tile.SIDES:
		var j := (i + 1) % Tile.SIDES
		var a := Tile.corner(c, i, 0.94)
		var b := Tile.corner(c, j, 0.94)
		for p: Vector3 in [Vector3(c.x, mid, c.y), Vector3(a.x, y[i], a.y), Vector3(b.x, y[j], b.y)]:
			im.surface_set_color(color)
			im.surface_add_vertex(p)


## A see-through copy of the building under the mouse while placing it.
func _ghost(id: String, tiles: Array[Vector2i]) -> void:
	var def: Dictionary = world.types[id]
	if not def.has("model"):
		return
	var mi := MeshInstance3D.new()
	mi.mesh = Models.building(def["model"], def.get("tier", 1), _variant(tiles[0]), rot >= Tile.TURNS, world.plot_size(tool))["mesh"]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 0.6)
	mi.material_override = mat
	_turn(mi, rot)
	_stand(mi, id, tiles)
	ghost.add_child(mi)


# --- build bar thumbnails --------------------------------------------------------

## The picture of every building type. One that has none in assets/icons/ yet gets its model photographed instead.
func _make_thumbs() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bare := []
	for id in world.types:
		var art: Variant = Art.own_icon(Art.icon_names(id, world.types[id]["name"], GOODS))
		if art == null:
			bare.append(id)
		else:
			thumbs[id] = ImageTexture.create_from_image(Art.fitted(art, 42))
	if bare.is_empty():
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(112, 112)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, -40, 0)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.55, 0.57, 0.62)
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(cam)
	vp.add_child(light)
	vp.add_child(we)
	add_child(vp)
	var stage := Node3D.new()
	vp.add_child(stage)
	for id in bare:
		var def: Dictionary = world.types[id]
		for c in stage.get_children():
			c.free()
		var mi := MeshInstance3D.new()
		var n: int = def["footprint"].size()
		if def.has("model"):
			mi.mesh = Models.building(def["model"], def.get("tier", 1), 0, false, world.plot_size(id))["mesh"]
		else:  # a field or pasture: its ground with what grows on it
			var b := Models.Builder.new()
			for p: Vector2i in def["footprint"]:
				var at := Tile.to_plane(p) - Tile.center(def["footprint"])
				b.cyl(0.98, 0.25, Vector3(at.x, -0.25, at.y), TerrainChunk.color(def["ground"]), -1.0, 6)
			mi.mesh = b.commit()
			var kind: Array = TerrainChunk.DECOR.get(def["ground"], [])
			if kind:
				for k in mini(kind[1], 3):
					var d := MeshInstance3D.new()
					d.mesh = Models.decor(kind[0])
					d.position = Vector3((k - 1) * 0.5, 0, (k % 2) * 0.3 - 0.15)
					stage.add_child(d)
		stage.add_child(mi)
		cam.size = 2.3 if n <= 2 else 2.8 if n <= 4 else 5.0
		cam.position = Vector3(0, 0.8, 1).normalized() * 20.0 + Vector3(0, 0.6, 0)
		cam.look_at(Vector3(0, 0.6, 0))
		await RenderingServer.frame_post_draw
		thumbs[id] = ImageTexture.create_from_image(vp.get_texture().get_image())
	vp.queue_free()


# --- save / load -----------------------------------------------------------

## Picture on one frame, pack on the next, JSON and the file on a worker. No one frame does all of it.
func _autosave_tick() -> void:
	if _autosave_phase == 2 and SaveGame.write_ready():
		var err := SaveGame.wait_write()
		_autosave_phase = 0
		if err.is_empty():
			message = "Autosaved"
		else:
			message = err
		hud.update_info()
	if _autosave_phase == 1:
		_autosave_phase = 2
		SaveGame.write_soon(world, economy, ships, SaveGame.AUTOSAVE_PATH, army, _autosave_about)
		_autosave_about = {}
	elif _autosave_phase == 0 and Settings.of("autosave") > 0 and autosave_clock >= Settings.of("autosave"):
		autosave_clock = 0.0
		_autosave_about = _head()
		_autosave_phase = 1


## A load, a manual save, the save list or quitting must not meet a half-written autosave.
func _settle_autosave() -> void:
	if _autosave_phase == 1:
		_autosave_phase = 0
		_autosave_about = {}
	SaveGame.wait_write()
	if _autosave_phase == 2:
		_autosave_phase = 0


## Returns "" on success, otherwise what went wrong.
func save_game(path := SaveGame.PATH) -> String:
	_settle_autosave()
	var err := SaveGame.write(world, economy, ships, path, army, _head())
	if err.is_empty():
		_saved_at = Time.get_ticks_msec()
	message = err if err else "Game saved"
	hud.update_info()
	return err


## Picks up the game from a save: the newest one, unless told which.
func load_game(path := "") -> void:
	_settle_autosave()
	if path.is_empty():
		path = SaveGame.newest()
	var d := SaveGame.read(path)
	if d.is_empty() or int(d["seed"]) != MAP_SEED or int(d["cols"]) != MAP_COLS or int(d["rows"]) != MAP_ROWS:
		message = "No save found" if path.is_empty() else "That save is from an older version and can't be loaded"
		hud.update_info()
		return
	_take_up(d)
	_saved_at = Time.get_ticks_msec()
	message = "Game loaded"
	hud.update_info()


## Starts over on the same islands.
func new_game(sandbox: bool) -> void:
	_take_up(_fresh.duplicate(true))
	economy.sandbox = sandbox
	hud.sandbox_button.set_pressed_no_signal(sandbox)
	_saved_at = -1
	rig.set_view(world.harbours[0] + Vector2(7, 12), 40.0)
	hud.store_panel.shut()
	hud.production.visible = false
	hud.bar.settle.shut = false
	hud.bar.open = true
	set_tool("")
	message = ""  # the settling screen says what to do
	hud.update_info()
	hud.update_stats()


## The town in a few words: for the game menu and the list of saves.
func about() -> Dictionary:
	var homes := {}  # island -> houses
	var living := 0.0
	for b in world.buildings:
		if world.is_house(b["type"]) and world.is_mine(b["island"]):
			homes[b["island"]] = homes.get(b["island"], 0) + 1
			living += b.get("residents", 0.0)
	var i: int = 0 if homes.is_empty() else homes.keys().reduce(func(a: int, b: int) -> int: return b if homes[b] > homes[a] else a)
	return {"title": world.islands[i]["name"], "people": int(living), "gold": int(economy.gold), "tier": economy.reached,
		"played": played, "sandbox": economy.sandbox}


## tier -> how many people of it live on the player's islands
func people() -> Dictionary:
	var found := {}
	for b in world.buildings:
		if world.is_house(b["type"]) and world.is_mine(b["island"]):
			found[b["tier"]] = found.get(b["tier"], 0.0) + b.get("residents", 0.0)
	var out := {}
	for t in economy.tiers:
		if found.get(t, 0.0) >= 1.0:
			out[t] = int(found[t])
	return out


## The head of a save: the town in a few words, with a small picture.
func _head() -> Dictionary:
	var h := about()
	var img := photo(Vector2i(320, 180))
	if img:
		h["picture"] = Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.9))
	return h


## What the world looks like right now, without the HUD. null when nothing is drawn, as in the tests.
func photo(size: Vector2i) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	if rig.fitted_at == Engine.get_process_frames():
		RenderingServer.force_draw(false)
	var img := rig.view.get_texture().get_image()
	if img == null or img.is_empty():
		return null
	var all := Vector2(img.get_size())
	var cut := Vector2(size) * minf(all.x / size.x, all.y / size.y)
	img = img.get_region(Rect2i((all - cut) * 0.5, cut))
	img.convert(Image.FORMAT_RGB8)
	img.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
	return img


## Seconds since the player last saved or loaded, INF if never.
func unsaved() -> float:
	return INF if _saved_at < 0 else (Time.get_ticks_msec() - _saved_at) / 1000.0


## Whether leaving now would lose anything worth asking about.
func at_stake() -> bool:
	return unsaved() > 60.0 and world.buildings.any(func(b: Dictionary) -> bool: return world.is_mine(b["island"]) and not world.types[b["type"]].get("enemy", false))


## Puts away whatever the mouse was doing, for the game menu.
func hold() -> void:
	drag_from = Vector2.INF
	hud.show_drag(Rect2())
	painting = false
	if tool != "" or moving:
		set_tool("")


func leave() -> void:
	_settle_autosave()
	get_tree().quit()


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST or hud == null:  # still loading
		return
	if at_stake() and not (hud.menu.visible and hud.menu.page == "quit"):
		hud.menu.open("quit")
	else:
		leave()


## Puts a saved game in place of the one that is running.
func _take_up(d: Dictionary) -> void:
	_settle_autosave()
	played = d.get("played", 0.0)
	autosave_clock = 0.0
	for b in world.buildings:
		if b.has("node"):
			b["node"].queue_free()
	for s in ships:
		s.queue_free()
	ships.clear()  # pirates and the Kraken are not saved; the Deep fills up again
	for s in army.squads:
		s.queue_free()
	army.squads.clear()
	army.training.clear()
	army.raids.clear()
	selected_squads.clear()
	_select_none()
	SaveGame.restore(d, world, economy)
	world.prepare_walking()
	world.land.reset()
	_dirty_tiles.clear()
	_dirty_chunks.clear()
	for b in world.buildings:
		_add_view(b)
	for ch in chunks.values():
		ch.rebuild()
	for row in d["ships"]:
		var s := _spawn_ship(Vector2i(row["hex"][0], row["hex"][1]), row.get("kind", "trade"))
		s.hp = row.get("hp", s.hp)
		s.stops = []
		for idx in row["stops"]:
			s.stops.append(world.buildings[int(idx)] if idx >= 0 and idx < world.buildings.size() else {})
		for g in row["transfers"]:
			var v = row["transfers"][g]
			s.transfers[g] = [int(v[0]), int(v[1])]
		s.cargo = row["cargo"]
		s.leg = int(row["leg"])
		if row.has("pos"):
			s.position = Vector3(row["pos"][0], 0, row["pos"][1])
		var here := Tile.from_plane(s.plane_pos())
		if world.outposts.has(here) and not sea.has(here):  # the fort was not there yet when this was saved
			s.position = Tile.to_world(Tile.within(here, 14).filter(sea.has).reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return a if Tile.distance(a, here) <= Tile.distance(b, here) else b))
		if row.get("goto") is Array:
			s.goto = Vector2(row["goto"][0], row["goto"][1])
		s.title = row.get("name", s.title)
	for row in d.get("squads", []):
		var q := _make_squad(row["kind"], Vector2(row["pos"][0], row["pos"][1]), row["side"])
		q.hp = row["hp"]
		q.home = int(row["home"])
		q.title = row["title"]
		if row.get("post") is Array:
			q.post = Vector2(row["post"][0], row["post"][1])
		var on := int(row.get("aboard", -1))
		if on >= 0 and on < ships.size():
			q.aboard = ships[on]
			q.visible = false
			ships[on].troops.append(q)
		q.lose_men()
	for k in d["ships"].size():  # escorts point at other saved ships
		var e: int = int(d["ships"][k].get("escort", -1))
		if e >= 0 and e < ships.size():
			ships[k].escort = ships[e]
	for s in ships:
		_sail(s)
	hud.sandbox_button.set_pressed_no_signal(economy.sandbox)
	hud.update_stats()


# --- debug: `godot -- --screenshot out.png [--overview|--ship|--close]` builds a sample town, saves a picture and quits ---

func _maybe_screenshot() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--screenshot")
	if i < 0 or i + 1 >= args.size():
		return
	if "--views" in args:
		await _shoot_views(args[args.find("--views") + 1], args[i + 1], "--hud" in args)
		return
	if "--start" in args:  # debug: a new game as the player first sees it
		for f in 5:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(args[i + 1])
		get_tree().quit()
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
			_on_upgraded(b)
			shown = b
	for x in 20:
		_try("road" if x < 10 else "path", c + Vector2i(x - 8, -2))  # stone road turning into a dirt path
	var ids := ["shrine", "paddy", "bamboo", "mulberry", "silkworms", "silkweaver", "porcelain", "incensegarden", "incensemaker", "lacquerworks", "jadecarver"] if east 		else ["temple", "agora", "farm", "olivegrove", "sheep", "lumberjack", "weaver", "potter", "toolsmith", "stonemason", "architects", "charcoal", "storehouse"]
	for id in ids:
		var b := _place_near(id, c + Vector2i(randi_range(-10, 10), randi_range(0, 10)))
		_fill_area(b)
		if id == "temple" and not b.is_empty():
			b["god"] = "demeter"
	var dock: Vector2i = sea.tiles.reduce(func(a, b): return b if Tile.distance(b, c) < Tile.distance(a, c) else a)
	var ship := _spawn_ship(dock)
	for t in 30:
		economy.tick(1.0)
	_update_workers()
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
					_on_upgraded(hb)
		_update_workers()
		rig.set_view(Tile.to_plane(o + Vector2i(5, 3)), 21.0)
	elif "--deep" in args:  # a sea battle in the Deep
		var mid := Tile.from_plane(world.deep_rect().get_center())
		deep.spawn("kraken", mid + Vector2i(6, 3))
		var pirate := deep.spawn("pirate", mid)
		var war := _spawn_ship(mid + Vector2i(2, 0), "warship")
		war.hp = 120
		pirate.hp = 50
		_update_bar(war)
		_update_bar(pirate)
		_spawn_ship(mid + Vector2i(-3, 2))
		rig.set_view(Tile.to_plane(mid + Vector2i(2, 1)), 26.0)
		selected_ship = war
	elif "--road" in args:  # the road tool: a dirt path built by two clicks each leg, then stone paved over part of it
		var o := c + Vector2i(4, 8)
		economy.isle(world.island[c]).stock["poros"] = 50.0
		for leg in [["path", o, o + Vector2i(9, -6)], ["road", o + Vector2i(0, -3), o + Vector2i(5, -3)]]:  # a path, then stone paved over part of it
			set_tool(leg[0])
			for k in [1, 2]:
				var spot: Vector2i = leg[k]
				for n in Tile.within(spot, 4):  # the nearest open ground
					if world.road_ok(n, world.island.get(spot, -1)):
						spot = n
						break
				hover = spot
				_road_click()
		set_tool("")  # no preview over the finished roads
		rig.set_view(Tile.to_plane(o + Vector2i(0, -6)), 12.0)
	elif "--harbour" in args or "--carriers" in args:  # a harbour on the nearest coast, carriers at work
		var hb := {}
		for d in 40:
			for n in Tile.within(c, d):
				if not hb.is_empty() or Tile.distance(n, c) != d:
					continue
				var r := _harbour_rot(n, 0.6, "--mirror" in args)
				if r >= 0 and world.check("warehouse", n, r).is_empty():
					hb = world.place("warehouse", n, r)
					_add_view(hb)
		for b in world.buildings:
			if world.types[b["type"]].has("produce"):
				b["held"] = {world.types[b["type"]]["produce"]["out"].keys()[0]: 3.0}
		for k in 40:
			logistics.tick(0.1)
		print("carriers: ", logistics.carriers.map(func(c): return "%s->%s %s at %.1f/%d" % [c["home"]["type"], c["target"]["type"], "back" if c["back"] else "out", c["at"], c["path"].size()]))
		var focus: Vector2 = Tile.center(hb["tiles"])
		if "--carriers" in args and logistics.carriers:
			focus = Tile.to_plane(logistics.where(logistics.carriers[0])[0])
			set_speed(0.0)  # hold the carriers where they are for the picture
		look(focus, 16.0)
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
		set_speed(0.0)
		var fields: Array[Vector2i] = []
		for b in world.buildings:
			if b["type"] == pt and Tile.distance(b["tiles"][0], world.hub(farm)) <= 6:
				fields.append_array(b["tiles"])
		var focus := Tile.center(fields) if "--fields" in args and fields else Tile.center(farm["tiles"])
		look(focus, 14.0)
	elif "--gallery" in args:  # debug: up to 8 buildings in two rows on cleared meadow, e.g. --gallery mill,bakery,potter
		var picks: PackedStringArray = args[args.find("--gallery") + 1].split(",")
		var open := NO_HEX
		for d in 70:
			for h in Tile.within(c, d):
				if open == NO_HEX and Tile.distance(h, c) == d and Tile.within(h, 9).all(func(n): return world.terrain.get(n, -1) in [World.T.GRASS, World.T.SAND, World.T.FOREST] and not world.occupant.has(n) and absi(world.level.get(n, 0) - world.level.get(h, 0)) <= 1 and world.island.get(n, -1) == world.island.get(h, -2)):
					open = h
		for h in Tile.within(open, 9):  # clear the trees so every plot shows
			if world.terrain[h] == World.T.FOREST:
				world.terrain[h] = World.T.GRASS
		_on_changed(Tile.within(open, 10))
		for k in picks.size():  # placed straight down: fertility and the like don't matter for a look
			var fp: Array = world.types[picks[k]]["footprint"]
			var at := open + Vector2i(-8 + (k % 4) * 4, -3 + (k / 4) * 4) if fp.size() <= 4 else open + Vector2i(-8 + (k % 2) * 8, -3 + (k / 2) * 4)
			var b := world.place(picks[k], at, 0)
			_add_view(b)
		_update_workers()
		set_speed(0.0)
		if "--gzoom" in args:  # a close look at the first two: --gzoom 9
			rig.set_view(Tile.to_plane(open) + Vector2(-10.2, -3.8), float(args[args.find("--gzoom") + 1]))
		else:
			rig.set_view(Tile.to_plane(open) + Vector2(-3.4, 0.6), 21.0)
	elif "--battle" in args:  # hoplites and archers by their barracks meet two bands of raiders
		var open := NO_HEX  # open meadow: no trees to hide the fight
		for d in 60:
			for h in Tile.within(c, d):
				if open == NO_HEX and Tile.distance(h, c) == d and Tile.within(h, 6).all(func(n): return world.terrain.get(n, -1) in [World.T.GRASS, World.T.SAND] and not world.occupant.has(n) and absi(world.level.get(n, 0) - world.level.get(h, 0)) <= 1):
					open = h
		var bk := _place_near("barracks", open + Vector2i(-2, -5))
		var p0 := Tile.to_plane(open)
		var mine: Array[Squad] = []
		for k in 3:
			var q := _make_squad(["hoplites", "hoplites", "archers"][k], p0 + Vector2([-1.2, 1.2, 0.0][k], [0.0, 0.0, -2.2][k]), "player")
			q.rotation.y = 0.0
			mine.append(q)
		for k in 2:
			var r := _make_squad("raiders", p0 + Vector2(-1.5 + k * 3.0, 6.5), "pirates")
			r.path = world.march_route(r.plane_pos(), p0 + Vector2(-1.2 + k * 2.4, 1.5))
		selected_squads = mine
		mine[0].hp *= 0.7
		mine[0].lose_men()
		for f in 150:
			await get_tree().process_frame
			if f % 30 == 0:
				army.tick(1.0)
		look(p0 + Vector2(0, 2.5), 11.0)
	elif "--stockade" in args:  # the pirates' hold on Skyros, guards about it; --storm sends hoplites at it
		var fort: Dictionary = {}
		for b in world.buildings:
			if b["type"] == "stockade":
				fort = b
		if "--storm" in args:
			var at := Tile.center(fort["tiles"]) + Vector2(0, 7)
			for k in 3:
				var q := _make_squad(["hoplites", "hoplites", "archers"][k], at + Vector2(-2.0 + k * 2.0, (k / 2) * 1.5), "player")
				q.home = 0
				selected_squads.append(q)
			for f in 180:
				await get_tree().process_frame
				if f % 30 == 0:
					army.tick(1.0)
		elif "--select" in args:
			selected = fort
		look(Tile.center(fort["tiles"]) + Vector2(0, 2.0), 9.0)
	elif "--colony" in args:  # a trireme loaded with wood off the coast of Melos, selected
		var melos := 5
		var spot := Vector2.INF
		for h: Vector2i in sea.tiles:
			if Tile.within(h, 2).any(func(n): return world.island.get(n, -1) == melos) and Tile.within(h, 1).all(func(n): return sea.has(n)):
				spot = Tile.to_plane(h)
				break
		var s := _spawn_ship(Tile.from_plane(spot))
		s.cargo = {"wood": 20.0, "tools": 6.0, "fish": 14.0}
		selected_ship = s
		rig.set_view(spot, 16.0)
	elif "--show" in args:  # one building of the given type on open ground, front to the camera
		var id: String = args[args.find("--show") + 1]
		var one := {}
		if world.types[id].has("water"):  # a fishery: the nearest shore it snaps to
			for d in 60:
				for n in Tile.within(c, d):
					if one.is_empty() and Tile.distance(n, c) == d and world.island.get(n, -1) == 0:
						var s := world.snap(id, n, false)
						if s:
							one = world.place(id, s[0], s[1])
							_add_view(one)
		for d in 30:
			for n in Tile.within(c + Vector2i(4, 16), d):
				if one.is_empty() and Tile.distance(n, c + Vector2i(4, 16)) == d and world.check(id if world.types[id]["footprint"].size() != 4 else "lumberjack", n, 0).is_empty():
					one = world.place(id, n, 0)  # fertility and the like aside: same ground as a lumberjack
					if "--tier" in args:
						one["tier"] = int(args[args.find("--tier") + 1])
					_add_view(one)
		set_speed(0.0)
		if "--place" in args:  # placing another one beside it: outlines, ghost and icons
			set_tool(id)
			hover = world.hub(one) + Vector2i(3, -1)
			_refresh_preview()
		if "--slip" in args:  # a shipwright with a ship this far, 0 to 1, and another ordered
			var share := float(args[args.find("--slip") + 1])
			one["orders"] = [{"kind": "trade", "left": Ship.build_time("trade") * (1.0 - share)}, {"kind": "gaulos", "left": Ship.build_time("gaulos")}]
			_show_slip(one)
			if "--bare" not in args:  # without its panel and the tint over its tiles
				selected = one
				_selection_changed()
		if "--area" in args:  # selected, so its area and the tiles it works are shaded
			selected = one
			_refresh_preview()
		var back := Vector2(0, -1.6) if "--back" in args else Vector2.ZERO  # debug: frame the back of the plot
		look((Tile.center(one["tiles"]) if one else Tile.to_plane(c)) + back, 22.0 if "--area" in args else 9.0)
	elif "--cliff" in args:  # an inland cliff near the start: a quarry snapped to its foot, houses on a slope nearby
		var spot := NO_HEX
		tool = "stonequarry"
		for d in 80:
			for n in Tile.within(c, d):
				if spot == NO_HEX and Tile.distance(n, c) == d and world.island.get(n, -1) == 0 and Tile.neighbors(n).any(func(m): return world.cliff(n, m) and world.level[m] > world.level[n]) and not Tile.within(n, 2).any(func(m): return world.terrain.get(m) == World.T.ROCK) and not world.snap(tool, n, rot >= Tile.TURNS).is_empty():
					spot = n
		hover = spot
		_refresh_preview()
		_add_view(world.place(tool, origin, rot))
		var put := 0
		for d in range(3, 12):
			for n in Tile.within(spot, d):
				if put < 6 and Tile.distance(n, spot) == d and world.check("house", n, 0).is_empty() and Tile.neighbors(n).any(func(m): return absi(world.level.get(m, 0) - world.level.get(n, 0)) == 1):
					_add_view(world.place("house", n, 0))
					put += 1
		tool = ""
		_refresh_preview()
		set_speed(0.0)
		hover = NO_HEX
		_refresh_preview()
		get_viewport().warp_mouse(Vector2(4, 4))  # off the scene, so no hover highlight
		look(Tile.to_plane(spot), 10.0 if "--close" in args else 14.0)
	elif "--overview" in args:
		rig.set_view(world.plane_size() / 2, 600.0)
	elif "--ship" in args:
		rig.set_view(ship.plane_pos(), 18.0)
		selected_ship = ship
	elif "--close" in args or east:
		look(Tile.center(shown["tiles"]) if shown else Vector2(rig.position.x, rig.position.z), 12.0 if "--close" in args else 24.0)
	else:
		selected = shown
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
	_refresh_preview()
	for f in 150:  # let the first rebuilds pass, so the fps reading is the steady one
		await get_tree().process_frame
		if "--zoom" in args:  # no hover highlight in close-ups
			overlay.visible = false
			ghost.visible = false
	if "--focus" in args:  # debug: select the first building of a type, 3 goods waiting, badges shown
		var id: String = args[args.find("--focus") + 1]
		for b in world.buildings:
			if b["type"] == id:
				b["held"] = {world.types[id]["produce"]["out"].keys()[0]: 3.0}
				focus_on(b)
				look(Tile.center(b["tiles"]), 14.0)
				signs.goods = true
				break
	if "--sail" in args:  # debug: a trireme selected and sent by right click to open water 10 tiles off
		var s: Ship = ships[0]
		var from := s.plane_pos()
		var best := Vector2.INF
		for h: Vector2i in sea.tiles:
			var p := Tile.to_plane(h)
			if absf(from.distance_to(p) - 16.0) < 1.0 and Tile.within(h, 2).all(func(n): return sea.has(n)):
				best = p + Vector2(0.3, -0.2)  # off the tile centre: orders are free spots
				break
		_select_none()
		selected_ship = s
		s.cargo = {"fish": 12.0, "olives": 8.0, "wood": 5.0}
		order_ship(s, Vector3(best.x, 0, best.y))
		for f in 20:
			await get_tree().process_frame
		rig.set_view((s.plane_pos() + best) * 0.5, 24.0)
		hud.store_panel.shut()
		hud.rebuild_actions()
		hud.update_details()
		for f in 30:
			await get_tree().process_frame
	if "--fleet" in args:  # debug: three ships picked with a box and sent off, a pirate among them
		var sea_at: Vector2i = sea.tiles.filter(func(h: Vector2i) -> bool: return Tile.within(h, 8).all(func(n: Vector2i) -> bool: return sea.has(n)))[0]
		ships.filter(func(s: Ship) -> bool: return not s.is_enemy()).map(func(s: Ship) -> void: s.position = Tile.to_world(sea_at + Vector2i(0, 60)))
		for k in 3:
			_spawn_ship(sea_at + Vector2i(-3 + k * 3, k % 2 * 2))
		_spawn_ship(sea_at + Vector2i(0, -4), "pirate")
		rig.set_view(Tile.to_plane(sea_at), 24.0)
		for f in 3:
			await get_tree().process_frame
		_box_select(get_viewport().get_visible_rect(), false)
		order_ships(Tile.to_world(sea_at + Vector2i(1, 5)))
	if "--production" in args:  # debug: the production screen after a minute of play
		for f in 240:
			economy.tick(0.25)
		hud.production.toggle()
		if "--group" in args:  # ... at a group: 1 to 5, or -1 for the materials
			hud.production.pick(int(args[args.find("--group") + 1]))
	if "--menu" in args:  # debug: the building menu open at a tier (0: closed)
		var t := int(args[args.find("--menu") + 1])
		hud.store_panel.shut()
		_select_none()
		if t:
			hud.bar.show_tier(t)
		else:
			hud.bar.toggle_menu()
	if "--tool" in args:  # debug: a tool or building in hand
		set_tool(args[args.find("--tool") + 1])
	if "--quay" in args:  # debug: a ship at the quay being loaded; with a number, as many ships
		var quay := _place_near("warehouse", Tile.from_plane(world.harbours[0]))
		var n := args.find("--quay") + 1
		for k in maxi(1, int(args[n]) if n < args.size() else 1):
			selected_ship = _spawn_ship(sea.dock(quay), "trade" if k == 0 else "gaulos")
			selected_ship.cargo = {"wood": 20.0, "fish": 8.0}
		look(selected_ship.plane_pos(), 20.0)
		_selection_changed()
	if "--storage" in args:  # debug: the storage of the sample town after a minute
		_select_none()
		hud.store_panel.shut()
		for f in 240:
			economy.tick(0.25)
		economy.isle(0).stock["fish"] = economy.capacity(0)
		hud.store_panel.toggle()
		for f in 3:
			await get_tree().process_frame
		if "--depot" in args:  # ... opened by a click on the warehouse instead
			hud.store_panel.shut()
			selected = world.buildings.filter(func(b: Dictionary) -> bool: return b["type"] == "storehouse")[0]
			_selection_changed()
			for f in 5:
				await get_tree().process_frame
		hud.store_panel.cells["bread"]["button"].mouse_entered.emit()  # with a good's card
	if "--block" in args:  # debug: houses being dragged out, with wood for 9
		_select_none()
		hud.store_panel.shut()
		set_process(false)  # the real mouse stays out of it
		set_tool("house")
		economy.isle(0).stock["wood"] = 18.0
		hover = c + Vector2i(-6, 3)
		house_from = hover
		hover += Vector2i(9, 5)
		rig.set_view(Tile.to_plane(c + Vector2i(-1, 5)), 18.0)
		_refresh_preview()
		hud.update_info()
	if "--game-menu" in args:  # debug: the game menu open at a page (first, save, load, new, settings, controls, quit)
		for f in 3:
			await get_tree().process_frame
		hud.menu.open(args[args.find("--game-menu") + 1].replace("first", ""))
	if "--card" in args:  # debug: the build card of one building, as if its button were hovered
		var id: String = args[args.find("--card") + 1]
		if id.begins_with("tier"):  # a tier's portrait card: --card tier2
			await get_tree().process_frame
			hud.card.show_now(hud.bar.numerals[int(id.substr(4)) % 10])
			id = ""
		else:
			hud.bar.show_tier(economy.unlock_tier(id))
		if "--locked" in args:  # as if only fishers lived on the islands
			set_speed(0.0)
			economy.reached = 1
			hud.update_stats()
		await get_tree().process_frame
		if id:
			hud.card.show_now(hud.buttons[id])
	for f in 5:
		await get_tree().process_frame
	print("fps %d  process %.1f ms  prims %d  draws %d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_viewport().get_texture().get_image().save_png(args[i + 1])
	get_tree().quit()


## Debug: pictures of bare places on the map, quickly: --views "x,z,distance[,quarter turns];..." saves out_0.png, out_1.png...
## "name:distance" looks at an island's harbour, "@type:distance" at the last building of a type.
func _shoot_views(list: String, out: String, with_hud: bool) -> void:
	hud.visible = with_hud
	set_speed(0.0)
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
							var at := world.snap(it[0], h, false) if snaps else world.snap_quay(it[0], h, false) if it[0] == "warehouse" else [h, maxi(0, _harbour_rot(h, 0.6)) if it[0] == "shipwright" else int(it[3]) if it.size() > 3 else 0]
							if at and world.check(it[0], at[0], at[1]).is_empty():
								spot = at
				print("built ", it[0], " ", spot)
				if spot:
					_add_view(world.place(it[0], spot[0], spot[1]))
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
		look(Vector2(float(xy[0]), float(xy[1])), float(xy[2]))
		overlay.visible = false
		while not _dirty_chunks.is_empty():
			await get_tree().process_frame
		for f in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.get_basename() + "_%d.png" % n)
		n += 1
	print("gen views ", n, "  prims ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()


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
			_add_view(world.place(b[0], c + Vector2i(b[1], b[2]), b[3]))


func _try(id: String, h: Vector2i, r := 0) -> Dictionary:
	if not world.check(id, h, r).is_empty():
		return {}
	var b := world.place(id, h, r)
	_add_view(b)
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
