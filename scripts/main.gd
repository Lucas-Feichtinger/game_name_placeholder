extends Node3D
## The game scene: a 3D view of the simulation (World, Economy, ships), input, and the HUD.
## Everything visual is rebuilt from the simulation data, so the view can be swapped without touching the rules.

const Sounds := preload("res://scripts/sounds.gd")
const MAP_COLS := 502  # the fixed map the game opens on: Greek islands, then the Jade isles (square tiles of 1.6)
const MAP_ROWS := 135
const GrownHarbour := preload("res://scripts/models/grown/harbour.gd")
const GrownFishery := preload("res://scripts/models/grown/fishery.gd")
const MAP_SEED := 42
const CHUNK := 32
const GOODS := ["wood", "poros", "tools", "diagrammata", "fish", "olives", "grain", "flour", "bread", "grapes", "wine", "oil",
	"flax", "linen", "chitons", "sails", "hides", "parchment", "limestone", "charcoal", "copper_ore", "copper",
	"marble", "statues", "clay", "pottery", "wool", "murex", "purple", "tin", "bronze", "armour", "bows",
	"bamboo", "poles", "loam", "rammed_earth", "rice", "salt", "leaves", "cocoons", "silk", "herbs", "incense", "ceramics", "lacquer", "lacquerware", "jade_stone", "jade", "mirrors", "pearls"]

var world := World.new()
var economy: Economy
var logistics: Logistics
var sea: Sea
var fights: SeaFights
var shipyard: Shipyard
var army: Army
var fleet := Fleet.new()           # ships, their orders and the colonies
var preview := BuildPreview.new()  # what is in hand, over the tiles it would take
var squad_root := Node3D.new()
var selected_squads: Array[Squad] = []
const Rig := preload("res://scripts/rig.gd")
const BattleFx := preload("res://scripts/battle_fx.gd")
const Slip := preload("res://scripts/slip.gd")
const Fauna := preload("res://scripts/fauna.gd")
const Fleet := preload("res://scripts/fleet.gd")
const Conquest := preload("res://scripts/conquest.gd")
const Market := preload("res://scripts/market.gd")
const Places := preload("res://scripts/places.gd")
const Telchines := preload("res://scripts/telchines.gd")
var conquest: Conquest  # harbours with walls, and islands taken by force
const Net := preload("res://scripts/net.gd")
const HomeScreen := preload("res://scripts/home.gd")
const Keys := preload("res://scripts/keys.gd")
const BuildPreview := preload("res://scripts/build_preview.gd")
var line_from := Vector2.INF       # where the right button went down with soldiers picked, on screen ...
var line_at := Vector3.INF         # ... and in the world: dragging draws the line they stand in
var marks := preload("res://scripts/battle_marks.gd").new()  # on the ground, round the soldiers that are picked
var drag_from := Vector2.INF       # where a box selection started, on screen
var chunks := {}
var tool := ""  # building id, one of PICKERS, "stopN" (picking route stop N) or "" (select)
const PICKERS := ["demolish", "move", "upgrade", "copy", "escort", "follow"]  # tools that pick something standing there
var moving := {}  # the building being moved, once picked up with the move tool
var _upgraded := {}  # the last house the upgrade tool touched, so a drag across it counts once
var _turn_of := {"ship": -1, "squad": -1}  # which one the buttons for ships and soldiers showed last
var rot := 0
var hover := Vector2i(-9999, -9999)
var origin := Vector2i(-9999, -9999)  # where the building being placed would stand: the hover tile, or where a quarry snaps to
var painting := false
const NO_HEX := Vector2i(-9999, -9999)
var road_start := NO_HEX  # road tool: where the road being drawn begins
var house_from := NO_HEX  # the first house of a block being dragged out
const BLOCK := 8           # ... and how many houses long and wide it may get
var message := ""
var selected := {}
var clock := 0.0
var fauna := Fauna.new()  # the wild animals of the Jade isles
var speed := 1.0  # game speed: 0 = paused
var autosave_clock := 0.0
var _autosave_about := {}  # head taken on the picture frame, packed on the next
var _autosave_phase := 0   # 1: picture taken, 2: JSON and the file on a worker
var played := 0.0      # real seconds, pauses not counted
var _saved_at := -1    # when the player last saved or loaded (ms since the start), -1: not yet
var _fresh := {}       # the game as it began, to start over from
const Raising := preload("res://scripts/raising.gd")
var sounds := Sounds.new(self)    # all other sounds
var raising := Raising.new(self)  # how new buildings go up, with their sounds
var thumbs := {}  # building id -> Texture2D for the build bar and the cards

var rig := CameraRig.new()
var supply := preload("res://scripts/supply.gd").new(self)  # what the islands run out of, and could ship each other
var market: Market                  # buying and selling with others
var places: Places                  # lighthouses and shipwrecks
var telchines: Telchines            # the sea demons: their lair and their ships
var news_from := ["", Vector2.INF]  # the last news of something out in the world, and where: a click on it goes there
var lanes := preload("res://scripts/lanes.gd").new()  # the trade routes on the sea, from far out
var isle_names := preload("res://scripts/isle_names.gd").new()  # from farther out still
var signs := preload("res://scripts/signs.gd").new()  # over the buildings: problems, houses ready to move up, what is made
var sun := DirectionalLight3D.new()
var building_root := Node3D.new()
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
	var next := World.next  # what New game or Load asked for before this scene was made again
	World.next = {}
	var args := OS.get_cmdline_user_args()
	if "--map" in args and next.is_empty():  # debug: a made map, as seed,size,island size,fertile,variety,shape
		var of := args[args.find("--map") + 1].split_floats(",")
		next = {"map": World.map_of({"seed": of[0], "size": of[1], "island_size": of[2], "fertile": of[3], "variety": of[4], "shape": of[5] if of.size() > 5 else 0.0})}
	var cover: CanvasLayer = null
	if next and DisplayServer.get_name() != "headless":
		cover = HomeScreen.waiting(HomeScreen.wait_words(next))
		add_child(cover)
		for f in 3:
			await get_tree().process_frame
	if next.get("map", {}):
		world.make_map(next["map"])
	else:
		world.coast = int(next.get("coast", 2))
		world.generate(MAP_SEED, MAP_COLS, MAP_ROWS)
	world.set_home(int(next.get("home", 0)))
	world.set_second(int(next.get("second", -1)))
	world.changed.connect(_on_changed)
	economy = Economy.new(world)
	economy.house_upgraded.connect(_on_upgraded)
	logistics = Logistics.new(world, economy)
	logistics.carrier_moved.connect(_on_carrier)
	sea = Sea.new(world)
	fights = SeaFights.new(sea, economy, fleet.ships)
	fights.removed.connect(func(s: Ship) -> void:
		if Net.on():
			Net.here.tell_dead(s)
		fleet._on_ship_removed(s))
	fights.news.connect(func(text: String) -> void:
		message = text
		hud.update_info())
	fights.bounty.connect(func(gold: int) -> void:
		if Net.on():
			Net.here.tell_bounty(gold))
	fights.resume = fleet._sail
	shipyard = Shipyard.new(world, economy, sea)
	shipyard.launch = fleet._launch
	shipyard.news.connect(func(text: String) -> void:
		message = text
		hud.update_info())
	army = Army.new(world, economy, sea, fleet.ships)
	army.make_squad = _make_squad
	army.removed.connect(_on_squad_removed)
	army.shot.connect(_on_shot)
	conquest = Conquest.new(world, army)
	army.conquest = conquest
	fights.conquest = conquest
	conquest.news.connect(func(t: String) -> void:
		message = t
		hud.update_info())
	conquest.fallen.connect(give_island)
	conquest.broken.connect(_on_broken)
	army.fort_fallen.connect(func(b: Dictionary) -> void:
		Sounds.at("gate", Tile.to_world(b["tiles"][0]))
		Sounds.ui("win")
		if b.has("node"):
			b["node"].queue_free()
		if is_same(b, selected):
			_select_none())
	army.news.connect(func(text: String) -> void:
		message = text
		hud.update_info())
	army.garrison()
	if not next.has("load"):  # or else once the save's buildings stand
		world.prepare_walking()
		world.kinds()  # for the first autosave
	world.land = Land.new(world)
	_setup_scene()
	add_child(squad_root)
	add_child(raising)
	add_child(sounds)
	add_child(fauna)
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
	Wild.prepare(world.map_seed)
	var blocks := chunks.values()
	var grow := func(i: int) -> void: blocks[i].wild = Wild.grow(world, blocks[i].tiles)
	var growing := WorkerThreadPool.add_group_task(grow, blocks.size())
	Models.prepare(world.types)  # there is nothing else to do meanwhile
	Fauna.prepare()
	Worker.Figures.prepare(world.islands.any(func(i: Dictionary) -> bool: return i.get("region", "west") == "east"))
	WorkerThreadPool.wait_for_group_task_completion(growing)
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
	fauna.setup(self)
	hud.update_info()
	hud.update_stats()
	_fresh = JSON.parse_string(JSON.stringify(SaveGame.pack(world, economy, fleet.ships, army)))
	if next.has("load"):
		load_game(next["load"])
	elif next.has("sandbox"):
		_set_rules(next["sandbox"], next.get("gold", -1), next.get("telchines", -1))
	if next.has("guest"):
		_come_as_guest(next["guest"])
		world.colour = int(next.get("colour", 1))
		world.rival_colour = int(next.get("rival_colour", 0))
		recolour()
	if is_instance_valid(Net.here) or Net.open_next:
		Net.get_or_make(get_tree()).attach(self)
	if Net.open_next:
		Net.open_next = false
		message = Net.here.open()
		hud.update_info()
	if cover:
		cover.queue_free()
	get_tree().auto_accept_quit = false  # closing the window asks first
	set_process(true)
	set_process_unhandled_input(true)
	if "--screenshot" in OS.get_cmdline_user_args():
		var debug: RefCounted = load("res://scripts/debug_views.gd").new(self)  # not loaded in an ordinary game
		await debug.run()


## Makes the whole scene again on another map: {map: the choices, {} for the fixed one; sandbox; load: a save's path}.
func go_to(next: Dictionary) -> void:
	_settle_autosave()
	World.next = next
	if get_tree().current_scene == self:  # a test makes the next game itself
		get_tree().reload_current_scene()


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
	sun.shadow_bias = 0.03  # with these two no wall is hatched with its own shade, on every setting of the shadows (2026-12-23)
	sun.shadow_normal_bias = 1.0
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
	Rocks.material(gain).set_shader_parameter("east_x", world.land.east_x)
	wm.set_shader_parameter("east_x", world.land.east_x)
	wm.set_shader_parameter("sun_gain", gain)
	add_child(RiverView.make(world, gain))

	add_child(building_root)
	preview.setup(self)
	fleet.setup(self)
	market = Market.new(self)
	places = Places.new(self)
	places.news.connect(func(t: String) -> void:
		message = t
		hud.update_info())
	telchines = Telchines.new(self)
	telchines.news.connect(tell_of)
	army.telchines = telchines
	fights.telchines = telchines
	places.show()

	rig.bounds = Rect2(Vector2.ZERO, size)
	add_child(rig)
	isle_names.game = self
	rig.lay_over(isle_names)
	lanes.game = self
	rig.lay_over(lanes)
	signs.game = self
	marks.setup(self)
	add_child(marks)
	rig.lay_over(signs)
	rig.set_view(world.harbours[world.home] + Vector2(7, 12), 40.0)  # the bay where the first harbour goes


func _chunk_key(h: Vector2i) -> Vector2i:
	return Vector2i(floori(h.x / float(CHUNK)), floori(h.y / float(CHUNK)))


func _on_changed(tiles: Array) -> void:
	_villas_due = true
	for h: Vector2i in tiles:
		_dirty_tiles[h] = true
		for d: Vector2i in World.NORTH_ON:
			if world.occupant.get(h + d, {}).get("type", "") in World.JOINS:
				_walls_due[h + d] = true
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
			fleet.free_ships()
			fights.tick(1.0)
			army.tick(1.0)
			conquest.tick(1.0)
			_their_archers()
			shipyard.tick(1.0)
			_board_waiting()
			supply.tick()
			market.tick(1.0)
			telchines.tick(1.0)
			places.tick(1.0)
			for s in army.squads:
				_update_squad_bar(s)
			for s in fleet.ships:
				if not s.is_enemy():
					s.speed_mult = economy.mult("sea") * places.sail()
				fleet._update_bar(s)
			_second = 0


## Whether this frame has other work than to move things on: what can wait then does.
func is_busy() -> bool:
	return _second > 0 or not (_dirty_tiles.is_empty() and _dirty_chunks.is_empty())


func _flush_second() -> void:
	while _second > 0:
		_second_part()


# --- game loop and input ---------------------------------------------------

func _process(dt: float) -> void:
	if _walls_due:
		_join_walls()
	if _villas_due:
		_villas_due = false
		_join_villas()
	if not _dirty_tiles.is_empty():
		world.land.resettle(_dirty_tiles.keys())
		for h: Vector2i in Crops.regated(world, _dirty_tiles.keys()):  # groves with a new gate, also in blocks where nothing was built
			var key := _chunk_key(h)
			if chunks.has(key):
				_dirty_chunks[key] = _dirty_chunks.get(key, []) + [h]
		_dirty_tiles.clear()
		preview._reach_for = []  # the ground it lies on has moved
		preview._ground_at.clear()
		_plants_wait = not _plants_wait  # they follow with the next frame: ground and plants in one would be felt
	else:
		_plants_wait = false
	if not _plants_wait:
		_rebuild_nearest()
	sun.directional_shadow_max_distance = rig.lens_distance() + rig.cam.size * 2.0
	if speed > 0.0:
		played += dt
	if not hud.menu.visible:  # also while paused: one can build then
		autosave_clock += dt
	_autosave_tick()
	logistics.tick(dt * speed)
	_place_carriers()
	fleet._draw_ship_marks()
	if drag_from != Vector2.INF:
		hud.show_drag(Rect2(drag_from, get_viewport().get_mouse_position() - drag_from).abs())
	Rig.go_on(dt * speed)
	_draw_line()
	clock += dt * speed
	var crossed := false
	while clock >= 1.0:
		clock -= 1.0
		_flush_second()  # a hitch must not skip the last second's other parts
		economy.fleet_upkeep = fleet.upkeep()
		economy.tick(1.0)
		_second = 1
		crossed = true
	if not crossed and _second > 0:
		_second_part()
	hud.follow()
	var look_now := [get_viewport().get_mouse_position(), rig.cam.global_transform, rig.cam.size, get_viewport().get_visible_rect().size, world.gen, world]
	if look_now == _looked:
		return  # the same tile as before
	_looked = look_now
	var p := terrain_at(get_viewport().get_mouse_position())
	var h := Tile.from_plane(Vector2(p.x, p.z)) if p != Vector3.INF else Vector2i(-9999, -9999)
	if h != hover:
		hover = h
		origin = h  # what is laid by dragging goes here, not where the mouse was before
		if painting:
			_apply()
		_refresh_preview()
		hud.update_info()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and Keys.hit("full_screen", e):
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
	if hud.ask.visible:  # a question waits for its answer
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			hud.ask.close()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		painting = false  # whatever became of the tool meanwhile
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
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and not e.pressed:
		if line_from != Vector2.INF:
			var places: Array = marks.plan
			line_from = Vector2.INF
			marks.plan = []
			if places:
				_march(places)
			else:
				order_squads(terrain_at(e.position))
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		if tool == "" and _my_squads().size() > 0:  # the order goes out when the button is let go: until then it may become a line
			line_from = e.position
			line_at = terrain_at(e.position)
		elif tool == "" and fleet.selected_ship and not fleet.selected_ship.is_enemy():
			fleet.order_ships(terrain_at(get_viewport().get_mouse_position()))
		else:
			_cancel()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			if hud.trade.visible:
				hud.trade.toggle()
			elif hud.production.visible:
				hud.production.toggle()
			elif hud.store_panel.visible:
				hud.store_panel.shut()
			elif _busy():
				_cancel()
			else:
				hud.menu.open()
			return
		match Keys.action(e):
			"turn":
				rot = posmod(rot + (-1 if e.shift_pressed else 1), Tile.TURNS) + rot / Tile.TURNS * Tile.TURNS
				_refresh_preview()
				hud.update_info()
			"mirror":  # mirror: left and right swapped
				rot = (rot + Tile.TURNS) % (2 * Tile.TURNS)
				_refresh_preview()
				hud.update_info()
			"production":
				hud.production.toggle()
			"trade":
				hud.trade.toggle()
			"storage":
				hud.store_panel.toggle()
			"upgrade":  # the selected house, or else the tool for clicking houses
				if not selected.is_empty() and world.is_house(selected["type"]):
					upgrade_selected()
				else:
					set_tool("upgrade")
			"move":
				set_tool("move")
			"copy":
				set_tool("copy")
			"build":
				hud.bar.toggle_menu()
			"ships":
				next_ship()
			"soldiers":
				next_squad()
			"order_charge", "order_hold", "order_free", "order_follow", "order_back":
				give_order(Keys.action(e).trim_prefix("order_"))
			"order_fire":
				toggle_fire()
			"form_line", "form_wall", "form_loose", "form_wedge":
				give_form(Keys.action(e).trim_prefix("form_"))
			"demolish":
				set_tool("demolish")
			"tier":
				hud.bar.next_tier()
			"pause":
				set_speed(1.0 if speed == 0.0 else 0.0)
			"quick_save":
				save_game()
			"quick_load":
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


## Two who play together share the speed; `told`: the other has set it.
func set_speed(v: float, told := false) -> void:
	if Net.on() and not told and v != speed:
		Net.here.tell_speed(v)
	speed = v
	for s in fleet.ships:
		s.game_speed = v
	for s in army.squads:
		s.game_speed = v
	hud.set_speed(v)


## Whether there is anything for Esc to put away before it opens the game menu.
func _busy() -> bool:
	return road_start != NO_HEX or not moving.is_empty() or tool != "" or not selected.is_empty() or fleet.selected_ship != null \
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
	elif tool == "" and (hud.bar.menu.visible or hud.bar.settle.visible) and selected.is_empty() and fleet.selected_ship == null:
		hud.bar.toggle_menu()
	else:
		set_tool("")


func set_tool(id: String) -> void:
	tool = id
	moving = {}
	painting = false  # a drag ends with the tool it was for
	drag_from = Vector2.INF
	line_from = Vector2.INF
	marks.plan = []
	hud.show_drag(Rect2())
	if id != "warehouse":
		fleet.colony_ship = null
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
		fleet._set_escort()
	elif tool == "follow":
		_set_leader()
	elif tool.begins_with("stop"):
		fleet._set_stop(int(tool.right(1)))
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
	elif tool == "wall":
		_wall_click()
	elif tool == "demolish":
		var o: Dictionary = world.occupant.get(hover, {})
		if not o.is_empty() and (world.types[o["type"]].get("enemy", false) or not world.is_mine(o["island"])):
			message = "Not yours to pull down"
			return
		if not o.is_empty() and last_harbour(o):
			painting = false
			_ask_give_up(o)
			return
		var b := world.remove_at(hover)
		if not b.is_empty():
			Sounds.at("dig" if b["type"] in World.ROADS or world.types[b["type"]].has("module_of") else "down", Tile.to_world(hover))
		shipyard.scrap(b)
		if b.has("node"):
			b["node"].queue_free()
		if is_same(b, selected):
			_select_none()
	elif world.terrain.has(hover):
		message = _build_problem(tool, origin, rot)
		if message.is_empty():
			var isle: int = world.island[origin]
			var founding := fleet.colony_ship != null and tool == "warehouse"
			var first := tool == "warehouse" and not founding and not fleet.settling().is_empty()
			if founding:
				fleet._pay_colony(isle)
			else:
				economy.pay(tool, isle)
			if not world.is_mine(isle):  # a colony, or building on a free island in sandbox
				world.claim_island(isle)
			if world.occupant.has(origin):  # a gate or a tower goes where a wall or a road is
				var old := world.remove_at(origin)
				if old.has("node"):
					old["node"].queue_free()
			var b := world.place(tool, origin, rot)
			if not b.has("planted"):
				_add_view(b)
				raising.raise([b])
			if b.has("planted") or Raising.sound_of(tool, world.types[tool]) == "":
				Sounds.lay(tool, Tile.to_world(origin))
			if founding or first:  # settled: the harbour leaves the hand
				set_tool("")
				if founding:
					Sounds.ui("win")
				message = "%s is yours! Unload the ship into the new harbour" % world.islands[isle]["name"] if founding else "Your harbour stands. Now build houses"
				hud.update_info()
				hud.update_stats()
				return
			if world.types[tool].has("produce") and not world.depot_near(b):
				message = "No harbour or warehouse within 12 tiles: nobody will collect its goods, so it stops when full"
			var area: Dictionary = world.types[tool].get("area", {})
			if area:  # straight on to its fields
				set_tool(area["module"])
				message = "Fells the forest around it. Too little of it? Plant trees" if tool == "trees" else "Now place its %s: %d tiles within %d tiles" % [world.types[area["module"]]["name"].to_lower(), area["tiles"], area["radius"]]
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
			var why := economy.lock_problem(tool, world.region(isle))
			if why.is_empty():
				why = world.check(tool, at, rot)
			if why.is_empty():
				why = _claim_problem(isle) if world.island[at] == isle else "That is another island"
			var fits := why.is_empty()
			if fits:
				why = economy.cost_problem_of(_times(world.cost_of(tool, world.region(isle)), count), isle)
				if why.is_empty():
					count += 1
			out.append({"at": at, "why": why, "fits": fits})
	return out


func _times(cost: Dictionary, n: int) -> Dictionary:
	var out := {}
	for g in cost:
		out[g] = cost[g] * n
	return out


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
	var new_: Array[Dictionary] = []
	for p: Dictionary in plan:
		if p["why"].is_empty():
			var isle: int = world.island[p["at"]]
			economy.pay(tool, isle)
			if not world.is_mine(isle):  # on a free island in sandbox
				world.claim_island(isle)
			new_.append(world.place(tool, p["at"], rot))
			_add_view(new_[-1])
			built += 1
	raising.raise(new_)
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
		raising.land(b)
		set_tool("move")
		message = "%s moved" % world.types[b["type"]]["name"]


func own_squads() -> Array:
	return army.squads.filter(func(s: Squad) -> bool: return s.side == "player" and s.aboard == null)


## Selects the next of the player's ships and brings it into view.
func next_ship() -> void:
	var list := fleet.own_ships()
	_show_next("ship", list, "You have no ships yet: build one at a shipwright")


func next_squad() -> void:
	_show_next("squad", own_squads(), "You have no soldiers on land: train some at a barracks or a fort")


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
		fleet.selected_ship = it
	else:
		selected_squads.append(it)
	look(it.plane_pos(), rig.dist)
	_selection_changed()


## Road tool: the first click picks the start, the second builds the route there and starts the next leg.
func _road_click() -> void:
	if not world.terrain.has(hover):
		return
	if road_start == NO_HEX:
		if _claim_problem(world.island.get(hover, my_start())):
			message = _claim_problem(world.island.get(hover, my_start()))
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
	if built:
		Sounds.lay(tool, Tile.to_world(hover))
	road_start = hover  # carry on from here
	message = "Road built (%d tiles). Click to continue it, Esc to stop" % built


## Wall tool: the first click is the start, the second builds up to there and starts the next stretch. Where a road passes
## there comes a gate.
func _wall_click() -> void:
	if not world.terrain.has(hover):
		return
	var isle: int = world.island.get(hover, -1)
	if road_start == NO_HEX:
		message = "A wall can't start here" if isle < 0 else economy.lock_problem("wall", world.region(isle))
		if message == "":
			message = _claim_problem(isle)
		if message == "":
			road_start = hover
			message = "Now click where the wall ends"
		return
	var plan := wall_plan()
	if plan["why"]:
		message = plan["why"]
		return
	var new_: Array[Dictionary] = []
	for h: Vector2i in plan["tiles"]:
		var id: String = plan["tiles"][h]
		economy.pay(id, isle)
		if world.occupant.has(h):
			var old := world.remove_at(h)
			if old.has("node"):
				old["node"].queue_free()
		new_.append(world.place(id, h, 0))
		_add_view(new_[-1])
	raising.raise(new_)
	message = "Wall built (%d tiles). Click to continue it, Esc to stop" % plan["tiles"].size()
	road_start = hover


## The stretch of wall from road_start to the mouse: {tiles: {tile: "wall" or "gate"}, bad: [tiles in the way], price, why: ""
## if it can be built}. What stands in the way is left out: the wall ends there.
func wall_plan() -> Dictionary:
	var isle: int = world.island.get(road_start, -1)
	var out := {"tiles": {}, "bad": [], "price": {}, "why": ""}
	for h in world.wall_path(road_start, hover):
		var id := world.wall_piece(h, isle)
		if id in ["wall", "gate"]:
			out["tiles"][h] = id
			var cost := world.cost_of(id, world.region(isle))
			for g: String in cost:
				out["price"][g] = out["price"].get(g, 0) + cost[g]
		elif id:
			out["bad"].append(h)
	if out["tiles"].is_empty():
		out["why"] = "Something is in the way" if out["bad"] else "Wall stands here already"
	else:
		out["why"] = economy.cost_problem_of(out["price"], isle)
	return out


## How many tiles of a route still need building.
func _new_road(path: Array[Vector2i]) -> int:
	return path.filter(_needs_road).size()


## Whether the road tool builds on h: open ground, or a dirt path under the stone-road tool.
func _needs_road(h: Vector2i) -> bool:
	return not world.occupant.has(h) or (tool == "road" and world.occupant[h]["type"] == "path")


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
	var why := economy.lock_problem(id, world.region(world.island.get(h, -1)))
	if why:
		return why
	world.free_land = economy.sandbox
	why = world.check(id, h, r)
	if why:
		return why
	var isle: int = world.island[h]
	if fleet.colony_ship and id == "warehouse":
		return fleet._colony_problem(isle, world.footprint(id, h, r))
	why = _claim_problem(isle)
	return why if why else economy.cost_problem(id, isle)


## Why the player may not build on an island ("" if they may): it must be theirs. Sandbox lets them anywhere.
func _claim_problem(isle: int) -> String:
	if world.owner(isle) == "rival":
		return "%s belongs to %s" % [world.islands[isle]["name"], world.rival]
	if world.is_mine(isle) or economy.sandbox:
		return ""
	var name: String = world.islands[isle]["name"]
	if world.owner(isle) == "pirates":
		return "The Telchines hold %s: take their stockade with soldiers first" % name
	return "%s isn't yours yet: sail a ship with %d wood or bamboo poles to its coast and found a colony" % [name, Fleet.COLONY_LOAD]


func _select(add := false) -> void:
	var sq := squad_at_mouse()
	if add and sq and not sq.is_enemy():  # Shift: add or take away one squad
		if sq in selected_squads:
			selected_squads.erase(sq)
		else:
			selected_squads = _my_squads()
			selected_squads.append(sq)
		selected = {}
		fleet.selected_ship = null
		_selection_changed()
		return
	_select_none()
	if sq:
		selected_squads.append(sq)
	else:
		fleet.selected_ship = fleet.ship_at_mouse()
		if fleet.selected_ship == null:
			selected = world.occupant.get(hover, {})
	_selection_changed()


func _selection_changed() -> void:
	if selected_squads:
		Sounds.ui("ready")
	hud.store_panel.follow(selected)
	_refresh_preview()
	hud.rebuild_actions()
	hud.update_details()
	hud.update_stats()


func _select_none() -> void:
	selected = {}
	fleet.selected_ship = null
	selected_squads.clear()
	if tool in ["escort", "follow"] or tool.begins_with("stop"):  # these pick something for the ship that was selected
		set_tool("")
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


## Where a point of the world is on the screen.
func _on_screen(p: Vector3) -> Vector2:
	return rig.cam.unproject_position(p) * rig.picture_scale() + rig.picture_offset()


## Picks the soldiers in the box; with none in it, the ships it touches.
func _box_select(r: Rect2, add: bool) -> void:
	var kept: Array[Ship] = []
	if add:
		kept = fleet._my_ships()
	if not add:
		_select_none()
	selected = {}
	fleet.selected_ship = null
	for s in army.squads:
		if s.side != "player" or s.aboard or s in selected_squads:
			continue
		if r.has_point(_on_screen(s.global_position + Vector3(0, 0.3, 0))):
			selected_squads.append(s)
	if selected_squads.is_empty():
		fleet.picked = kept
		for s in fleet.ships:
			if s.is_enemy() or s in fleet.picked or rig.cam.is_position_behind(s.global_position):
				continue
			var at := _on_screen(s.global_position)
			var hull := at.distance_to(_on_screen(s.global_position + rig.cam.global_basis.x * 1.2))  # touching it is enough
			if r.intersects(Rect2(at - Vector2.ONE * hull, Vector2.ONE * hull * 2.0)):
				fleet.picked.append(s)
		if fleet.picked:
			fleet.selected_ship = fleet.picked[0]
	_selection_changed()


## Right click with soldiers selected: march there in a loose block, attack the enemy squad or stockade under
## the mouse, or go aboard one of your ships (they march to the shore by it and board when it is near).
func order_squads(p: Vector3) -> void:
	var list := _my_squads()
	if p == Vector3.INF:
		return
	if list.is_empty():
		return
	var at := Vector2(p.x, p.z)
	var foe := squad_at_mouse()
	var ship := fleet.ship_at_mouse()
	var b: Dictionary = world.occupant.get(Tile.from_plane(at), {})
	if foe and foe.side == "rival" and not world.war:
		message = "You are at peace with %s. Declare war first" % world.rival
	elif foe and foe.is_enemy():
		for s in list:
			s.target = foe
			_attack_freely(s)
			s.path = world.march_route(s.plane_pos(), foe.plane_pos())
		message = "Attack the %s!" % foe.title
	elif not b.is_empty() and world.types[b["type"]].get("enemy", false):
		for s in list:
			s.target = b
			_attack_freely(s)
			s.path = world.march_route(s.plane_pos(), world.gate(b))
		message = "Storm the stockade!"
	elif telchines.behind(at):
		var there := list.filter(army.at_the_lair)
		for s: Squad in there:
			_attack_freely(s)
			s.target = telchines.wall()
			s.path = world.march_route(s.plane_pos(), army._beside(s, s.target))
		message = "Storm the lair!" if there else "No way there on foot: carry them by ship to its beach"
	elif b.has("foreign") and b["type"] in World.FORTS:
		if not world.war:
			message = "You are at peace with %s. Declare war first" % world.rival
		else:
			for s in list:
				_attack_freely(s)
				s.target = b
				s.path = world.march_route(s.plane_pos(), army._beside(s, b))
			message = "Break the %s!" % hud.name_of(b["type"]).get_slice(" (", 0).to_lower()
	elif b.has("foreign") and b["type"] == "warehouse":
		if not world.war:
			message = "You are at peace with %s. Declare war first" % world.rival
		else:
			for s in list:
				_attack_freely(s)
				if Conquest.walls(b):
					s.target = b
				s.path = world.march_route(s.plane_pos(), world.gate(b))
			message = "Storm the harbour of %s!" % world.islands[b["island"]]["name"]
			if conquest.home(b["island"]):
				message += " But %s is their main island: it can't be taken yet" % world.islands[b["island"]]["name"]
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
	elif world.ground(Tile.from_plane(at)) < 0:
		message = "Soldiers can't walk on water: right-click one of your ships to go aboard"
	else:
		var mid := Vector2.ZERO
		var wide := 0.0
		for s in list:
			mid += s.plane_pos() / list.size()
			wide += s.width() + 0.7
		var ahead := (at - mid).normalized() if at.distance_to(mid) > 0.5 else list[0].look()
		var right := Vector2(-ahead.y, ahead.x)
		_march(Army.line_up(list, at - right * wide * 0.5, at + right * wide * 0.5), true)
		return
	hud.update_info()


func _attack_freely(s: Squad) -> void:
	Sounds.ui("draw")
	s.ordered = false
	s.leader = null
	s.facing = NAN
	if s.order != "charge":
		s.order = "free"


## The squads go to their places on a line (Army.line_up). `as_wide`: as wide as they stood, for none was drawn.
func _march(places: Array, as_wide := false) -> void:
	for p: Array in places:
		if as_wide:
			p[3] = (p[0] as Squad).abreast
	if places:
		Sounds.ui("boots")
	message = "" if army.march_to(places) else "No way there on foot: carry them by ship to another island"
	hud.update_info()
	hud.update_details()


## While the right button is held and moves on, the line it draws, with every man's place.
func _draw_line() -> void:
	if line_from == Vector2.INF:
		return
	var now := get_viewport().get_mouse_position()
	marks.plan = []
	if now.distance_to(line_from) < 14.0 or line_at == Vector3.INF:
		return
	var p := terrain_at(now)
	var list := _my_squads()
	if p != Vector3.INF and list:
		marks.plan = Army.line_up(list, Vector2(line_at.x, line_at.z), Vector2(p.x, p.z))


## An order from the battle menu or its key.
func give_order(order: String) -> void:
	var list := _my_squads()
	if list.is_empty():
		message = "Pick soldiers first: click them, or drag a box round them"
	elif order == "follow":
		if own_squads().size() <= list.size():
			message = "There is no other squad to follow"
		else:
			set_tool("follow")
			return
	else:
		if tool == "follow":
			set_tool("")
		message = army.command(list, order)
		if message == "":
			Sounds.ui("draw" if order in ["charge", "free"] else "boots")
	hud.update_info()
	hud.update_details()


func give_form(form: String) -> void:
	var list := _my_squads()
	if list.is_empty():
		message = "Pick soldiers first: click them, or drag a box round them"
	elif not list.any(func(s: Squad) -> bool: return Squad.can_form(s.kind, form)):
		message = "A shield wall needs men with shields" if form == "wall" else "A war machine has no formation"
	else:
		army.form_up(list, form)
		Sounds.ui("ready")
		message = ""
	hud.update_info()
	hud.update_details()


func toggle_fire() -> void:
	var bows := _my_squads().filter(func(s: Squad) -> bool: return s.ranged())
	var shoot := bows.all(func(s: Squad) -> bool: return not s.fire)
	for s: Squad in bows:
		s.fire = shoot
	message = "" if bows else "Only archers and war machines shoot"
	hud.update_info()
	hud.update_details()


func _set_leader() -> void:
	var s := squad_at_mouse()
	if s == null or s.is_enemy():
		message = "Click one of your other squads"
		return
	message = army.command(_my_squads(), "follow", s)
	set_tool("")
	hud.update_details()


## A click on a squad's card in the battle menu.
func pick_squad(s: Squad, out: bool) -> void:
	if out:
		selected_squads.erase(s)
	else:
		selected_squads.assign([s])
	_selection_changed()


## All soldiers of yours on the island of those that are picked.
func pick_army() -> void:
	var list := _my_squads()
	var land_of := func(p: Vector2) -> int:
		var g := world.ground(Tile.from_plane(p))
		return g if g >= 0 else world.nearest_island(p)
	var isle: int = land_of.call(list[0].plane_pos()) if list else current_island()
	selected_squads.assign(own_squads().filter(func(s: Squad) -> bool: return land_of.call(s.plane_pos()) == isle))
	_selection_changed()


## Sandbox: Telchines come at the soldiers that are picked, about as many as they are.
func practice_fight() -> void:
	var list := _my_squads()
	if list.is_empty():
		return
	var mid := list[0].plane_pos()
	var spot := Vector2.INF
	var turns := 99
	for far: float in [16.0, 12.0, 20.0]:
		for k in 16:  # in front of them if it can be, but where the way is straight
			var p := mid + list[0].look().rotated((k + 1) / 2 * (1 if k % 2 else -1) * TAU / 16.0) * far
			var way_ := PackedVector2Array() if world.occupant.has(Tile.from_plane(p)) else world.march_route(p, mid)
			if way_ and way_.size() < turns:
				spot = p
				turns = way_.size()
	if spot == Vector2.INF:
		message = "No open ground near them for a fight"
		hud.update_info()
		return
	var way := (mid - spot).normalized()
	for k in maxi(2, list.size()):
		var p := spot + way.orthogonal() * ((k % 4) - 1.5) * 3.0 - way * (k / 4) * 2.5
		if world.march_route(p, mid).is_empty():
			p = spot
		var foe := _make_squad("raiders" if k % 3 else "guards", p, "pirates")
		foe.turn_to(way, true)
		foe.path = world.march_route(p, mid, true)
	message = "The Telchines are coming!"
	hud.update_info()


## Squads sent aboard a ship go on once it lies close enough.
func _board_waiting() -> void:
	for s in army.squads.duplicate():
		if not s.has_meta("board") or s.aboard:
			continue
		var ship: Ship = s.get_meta("board")
		if not is_instance_valid(ship) or not fleet.ships.has(ship):
			s.remove_meta("board")
		elif army.embark(ship, [s]) == 1:
			s.remove_meta("board")
			selected_squads.erase(s)
			Sounds.at("planks", ship.position)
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
	if n:
		Sounds.at("planks", s.position)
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
	var bar := fleet._health_bar(Vector2(1.1, 0.12), 1.45, side != "player")  # its strength over its head, like a ship's hull
	s.add_child(bar)
	s.set_meta("bar", bar)
	_dress(s)
	_update_squad_bar(s)
	return s


## The colour of whoever holds something: "player", "rival", "pirates"; see-through for nobody.
func colour_of(who: String) -> Color:
	match who:
		"player": return Net.COLOURS[world.colour][1]
		"rival": return Net.COLOURS[world.rival_colour][1]
		"pirates": return Color("3a3236")
	return Color(0, 0, 0, 0)


## Both players in their colours: soldiers, the bars over what is the other's.
func recolour() -> void:
	for s in army.squads:
		_dress(s)
	fleet.repaint()
	for s in fleet.ships:
		if s.remote and s.bar:
			(s.bar.material_override as StandardMaterial3D).albedo_color = colour_of("rival")
	hud.players.refresh()


func _dress(s: Squad) -> void:
	if s.side == "pirates":
		return
	var dye := Net.livery(world.rival_colour if s.side == "rival" else world.colour)
	if dye:
		s.set_livery(dye[0], dye[1])
	elif s.livery:
		s.undress()
	if s.side == "rival" and s.has_meta("bar"):
		((s.get_meta("bar") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = colour_of("rival")


func _update_squad_bar(s: Squad) -> void:
	var bar: MeshInstance3D = s.get_meta("bar")
	var share := clampf(s.hp / s.max_hp(), 0.0, 1.0)
	bar.visible = share < 1.0 or s.fighting or s in selected_squads
	bar.scale.x = maxf(share, 0.02)


## Archers on the walls let fly: an arrow or two from the top of the building.
func _on_shot(b: Dictionary, s: Node3D) -> void:
	if not b.has("node") or (s is Squad and s.aboard):
		return
	var node: Node3D = b["node"]
	var high: float = b.get("high", 1.6)
	for c in node.get_children() if not b.has("high") else []:
		if c is MeshInstance3D and c.mesh:
			high = maxf(high, c.mesh.get_aabb().end.y * 0.8)
	var p := Tile.center(b["tiles"])
	for k in 2:
		var to: Vector2 = (s.plane_pos() - p).normalized() * 0.5 + Vector2.from_angle(randf() * TAU) * 0.4
		var from := Vector3(p.x + to.x, node.position.y + high, p.y + to.y)
		if s is Squad:
			s.shot_at(from)
		else:
			var fx: Node3D = Squad.BattleFx.of(squad_root)
			if fx:
				fx.arrow(from, s.position + Vector3(randf_range(-0.5, 0.5), 0.5, randf_range(-0.8, 0.8)), false)


## The other player's archers shoot on his computer. Here we only see it.
func _their_archers() -> void:
	if not conquest.can_fight():
		return
	for b: Dictionary in conquest.targets():
		if not conquest.stands(b):
			continue
		var g: Dictionary = Conquest.guard() if b["type"] == "warehouse" else world.types[b["type"]]["guard"]
		var far: float = g["range"]
		var best: Node3D = null
		for s in army.squads:
			if s.side == "player" and not s.remote and s.aboard == null and s.hp > 0.0 and army._dist(s, b) <= far:
				best = s
		if best == null:
			for s in fleet.own_ships():
				if s.plane_pos().distance_to(world.gate(b)) - 3.0 <= g.get("ships", far):
					best = s
		if best:
			_on_shot(b, best)


func _on_squad_removed(s: Squad) -> void:
	if Net.on() and s.hp <= 0.0:
		Net.here.tell_dead(s)
	selected_squads.erase(s)
	if s.hp > 0.0 and s.aboard == null:  # they got away: gone among the bushes, or aboard
		var t := s.create_tween().set_parallel()
		for m in s.men:
			t.tween_property(m, "scale", Vector3.ONE * 0.05, 0.5)
		t.chain().tween_callback(s.queue_free)
	else:
		s.queue_free()
	hud.rebuild_actions()
	hud.update_details()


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
	if b["type"] in World.FORTS or b["type"] == "warehouse":
		var look := fort_look(b["type"], h, b.get("rot", 0), int(b.get("tier", 1)))
		return Models.building(def["model"], look[0], look[1], b.get("rot", 0) >= Tile.TURNS, world.plot_size(b["type"]))
	return Models.building(def["model"], b.get("tier", 1), _variant(h), mirrored(b["type"], h, b.get("rot", 0)), world.plot_size(b["type"]))


## How a wall, gate, tower or harbour looks: [tier, variant] for Models.building. Over 10: as on the Jade isles. The variant
## says which neighbours it joins; a gate that stands alone goes by how it was turned.
func fort_look(id: String, h: Vector2i, rot_: int, tier := 1) -> Array:
	var side := 10 if world.region(world.island.get(h, -1)) == "east" and (id != "warehouse" or tier > 1) else 0
	if id not in ["wall", "gate"]:
		return [tier + side, 0]
	var joins := world.joins(h)
	if id == "gate":
		joins = 5 if joins in [1, 4, 5] or (joins not in [2, 8, 10] and rot_ % 2) else 10
	return [tier + side, joins if id == "gate" else joins + 16 * posmod(hash(h * 7 + Vector2i(5, 3)), 4)]  # no two stretches side by side quite the same


var _walls_due := {}  # tiles whose piece of wall may join other neighbours now

func _join_walls() -> void:
	for h: Vector2i in _walls_due:
		var b: Dictionary = world.occupant.get(h, {})
		if b and b["type"] in ["wall", "gate"] and b.has("node"):
			b["node"].queue_free()
			_add_view(b)
	_walls_due.clear()


## A wall or a tower of ours has been broken down.
func _on_broken(b: Dictionary) -> void:
	var p := Tile.center(b["tiles"])
	Sounds.at("gate", Vector3(p.x, 0, p.y))
	var fx: Node3D = Squad.BattleFx.of(squad_root)
	if fx:
		var y := TerrainChunk.height_at(world, p)
		fx.dust(Vector3(p.x, y + 0.3, p.y), 9, 0.3)
		fx.splinters(Vector3(p.x, y + 0.8, p.y), Vector2(0, 1), y, 9)
	world.remove_at(b["tiles"][0])
	if b.has("node"):
		b["node"].queue_free()
	if is_same(b, selected):
		_select_none()
	if b["type"] != "wall":
		message = "The enemy has broken a %s on %s!" % [hud.name_of(b["type"]).get_slice(" (", 0).to_lower(), world.islands[b["island"]]["name"]]
		hud.update_info()


## Whether a building is shown turned over: as the player turned it (F), and of the houses every other one the other way.
func mirrored(id: String, h: Vector2i, rot: int) -> bool:
	return (rot >= Tile.TURNS) != (world.is_house(id) and Models.look_at(h)[1])


## Which look a building gets, fixed by where it stands so neighbours differ (see Models.look_at).
func _variant(h: Vector2i) -> int:
	var args := OS.get_cmdline_user_args()
	if "--variant" in args:  # debug: show one look
		return int(args[args.find("--variant") + 1])
	return Models.look_at(h)[0]


## The 3D node for a building: its model and a worker. Roads and fields are drawn by the terrain.
func _add_view(b: Dictionary) -> void:
	if b["type"] == "house" and int(b.get("tier", 1)) >= World.VILLA and not b.has("villa"):
		_villas_new.append_array(world.join_villas())
		_villas_due = true  # its neighbours are drawn anew with the next frame
	var m := _model_of(b)
	if m.is_empty():
		return
	var node := Node3D.new()
	if not m.has("middle") and b["type"] not in ["wall", "gate"]:  # a villa looks to the front whichever way its houses were turned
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
		var w := Worker.make(work, hash(b["tiles"][0]), world.region(b["island"]) == "east")
		w.position = m["spot"]
		node.add_child(w)
		b["worker"] = w
	var smokes := []
	for v: Array in m.get("vents", []):
		var smoke := Smoke.over(v, hash(b["tiles"][0]) % 1000 + smokes.size())
		node.add_child(smoke)
		smokes.append(smoke)
	if smokes:
		node.set_meta("smokes", smokes)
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
	for o: Dictionary in world.posts:
		if o.has("kind"):  # Places
			continue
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
	var w := Worker.make("haul" if c["back"] else "walk", hash(c["home"]["tiles"][0]), world.region(c["home"]["island"]) == "east")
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
	sounds.risen()
	if b.has("node"):
		b["node"].queue_free()
	_villas_due = true
	_add_view(b)


var _plants_wait := false
var _looked := []  # mouse, camera and land when the tile under the mouse was last worked out
var _villas_due := false  # houses were built, moved up or pulled down: look which stand together now
var _villas_new := []      # houses found to stand in another villa than before, still to be drawn


## Tier 3 houses side by side become one villa, drawn anew when a house joins or leaves (see World.join_villas).
func _join_villas() -> void:
	var changed := _villas_new + world.join_villas()
	_villas_new = []
	for b: Dictionary in changed:
		if not is_same(world.occupant.get(b["tiles"][0]), b):  # pulled down since it was found
			continue
		_on_changed(b["tiles"])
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
		if b.has("node") and b["node"].has_meta("smokes"):
			for smoke: Smoke in b["node"].get_meta("smokes"):
				smoke.burn(_fire_lit(b))
	signs.update()


## Whether something burns in a building: a workshop at work, even a slow one, a house somebody lives in, any other always.
func _fire_lit(b: Dictionary) -> bool:
	if b.has("foreign"):
		return b.get("lit", false)
	if world.is_house(b["type"]):
		return b.get("residents", 0.0) > 0.0
	if not world.types[b["type"]].has("produce"):
		return true
	var status: String = b.get("status", "")
	return (status == "Working" or status.begins_with("Short of workers")) and economy.speed(b) > 0.0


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


func dedicate(temple: Dictionary, god: String) -> void:
	temple["god"] = god
	hud.rebuild_actions()
	hud.update_details()


func _refresh_preview() -> void:
	preview.refresh()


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


# --- two players (net.gd) ----------------------------------------------------------

## The island we began on, also as the one who joined.
func my_start() -> int:
	var i := world.second if world.second >= 0 and world.owner(world.home) == "rival" else world.home
	var mine := range(world.islands.size()).filter(world.is_mine)
	return i if i in mine or mine.is_empty() else mine[0]  # it may have been given up


## The second player has picked their island: it is made ready.
func make_room_for_two(i: int) -> void:
	world.set_second(i)  # this game began for one: that island gets its mines now
	world.gen += 1
	for ch: TerrainChunk in chunks.values():
		if ch.tiles.any(func(h: Vector2i) -> bool: return world.island.get(h, -1) == i):
			ch.wild = Wild.grow(world, ch.tiles)
			ch.rebuild()


## What the guest's computer needs to make the same islands, and his own game if he was here before. As World.next.
func invitation(name_: String) -> Dictionary:
	return {"map": world.map, "coast": world.coast, "home": world.home, "second": world.second, "sandbox": economy.sandbox, "telchines": economy.telchines,
		"gold": world.start_gold, "name": name_, "guest": world.guest_state, "colour": world.rival_colour, "rival_colour": world.colour}


## The start of the one who joins: his own game as the host kept it, or a new town on the island he picked.
func _come_as_guest(state: String) -> void:
	world.rival = Net.here.other if is_instance_valid(Net.here) else world.rival
	var d: Dictionary = Net.open_state(state) if state else {}
	if d and SaveGame.fits(d, world):
		_take_up(d)
		var home := my_start()
		for b in world.buildings:
			if b["type"] == "warehouse":
				home = b["island"]
				break
		rig.set_view(world.harbours[home] + Vector2(7, 12), 40.0)
		return
	world.claim_island(world.home, "rival")
	world.claim_island(world.second)
	economy.isle(world.second).stock = economy.isle(world.home).stock.duplicate()
	economy.isles.erase(world.home)
	rig.set_view(world.harbours[world.second] + Vector2(7, 12), 40.0)
	hud.update_stats()


## The whole game as plain data, for the host to keep.
func packed() -> Dictionary:
	var d := SaveGame.pack(world, economy, fleet.ships, army)
	d["played"] = played
	return d


func _end_multiplayer() -> void:
	if is_instance_valid(Net.here) and Net.here.state != Net.OFF and Net.here.state != Net.LOADING:
		Net.here.stop()


var _new_foreign: Array[Dictionary] = []

func put_foreign(id: String, tiles: Array[Vector2i], known: Dictionary) -> void:
	var b := world.add_foreign(id, tiles, known)
	if b.has("villa"):
		_new_foreign.append(b)
	_add_view(b)
	light_foreign(b)


func drop_foreign(b: Dictionary) -> void:
	if b["type"] in World.FORTS:
		conquest.heard.erase(b["tiles"][0])
	world.remove_foreign(b)
	if b.has("node"):
		b["node"].queue_free()
	if is_same(b, selected):
		_select_none()


## All that came with the last word stands: villas look at their neighbours again.
func finish_foreign() -> void:
	var again := {}
	for b in _new_foreign:
		for o: Dictionary in world.villa(b):
			again[o["tiles"][0]] = o
	_new_foreign.clear()
	for o: Dictionary in again.values():
		if is_same(world.occupant.get(o["tiles"][0]), o):
			if o.has("node"):
				o["node"].queue_free()
			_add_view(o)
			light_foreign(o)


## Whether they work there and something burns, as the other player's computer says.
func light_foreign(b: Dictionary) -> void:
	if b.has("worker"):
		b["worker"].active = b.get("lit", false)
	if b.has("node") and b["node"].has_meta("smokes"):
		for smoke: Smoke in b["node"].get_meta("smokes"):
			smoke.burn(b.get("lit", false))


## Gives a harbour walls and archers.
func fortify(b: Dictionary) -> void:
	var price := Conquest.cost(world.region(b["island"]))
	message = "" if Conquest.fortified(b) else economy.cost_problem_of(price, b["island"])
	if message == "" and not Conquest.fortified(b):
		economy.pay_cost(price, b["island"])
		b["tier"] = 2
		b.erase("hp")
		b.erase("down")
		world.gen += 1
		_on_upgraded(b)
		message = "The harbour of %s is fortified" % world.islands[b["island"]]["name"]
	hud.update_info()
	hud.update_stats()
	hud.rebuild_actions()
	hud.update_details()


const TAKEN_ALONG := ["tier", "residents", "progress", "god", "rot", "held", "villa"]

## An island of ours has been taken: town and stores go to the other player as they stand.
func give_island(i: int) -> void:
	var here := world.buildings.filter(func(b: Dictionary) -> bool: return b["island"] == i)
	var rows := []
	for b: Dictionary in here:
		var row := {"type": b["type"], "tiles": b["tiles"].duplicate()}
		for k: String in TAKEN_ALONG:
			if b.has(k):
				row[k] = b[k].duplicate(true) if b[k] is Dictionary else b[k]
		if b.has("owner"):
			row["farm"] = b["owner"]["tiles"][0]
		rows.append(row)
	var stock := economy.isle(i).stock.duplicate()
	lose_island(i)
	_leave_island(i)
	message = "%s has taken %s!" % [world.rival, world.islands[i]["name"]]
	hud.update_info()
	hud.update_stats()
	if is_instance_valid(Net.here):
		Net.here.tell_taken(i, rows, stock)


## Its stores are gone, and its soldiers belong to another island of ours.
func _leave_island(i: int) -> void:
	economy.isles.erase(i)
	var home := range(world.islands.size()).find_custom(world.is_mine)
	for s in army.squads:
		if s.home == i and not s.remote:
			s.home = maxi(home, 0)


## Whether an island of ours goes with this building.
func last_harbour(b: Dictionary) -> bool:
	return b["type"] == "warehouse" and world.is_mine(b["island"]) and world.of_type(b["island"], "warehouse").size() == 1


## Pulling down the last harbour gives the island up: first the player is asked.
func _ask_give_up(b: Dictionary) -> void:
	var i: int = b["island"]
	var name_: String = world.islands[i]["name"]
	var elsewhere := range(world.islands.size()).any(func(k: int) -> bool: return k != i and world.is_mine(k) and world.of_type(k, "warehouse").size() > 0)
	if not elsewhere and not economy.sandbox:  # with no island left there would be nothing to go on with
		message = "%s is your only island, so its harbour must stay. Use Move to put it elsewhere" % name_
		hud.update_info()
		return
	var n := 0
	var people := 0.0
	for o in world.buildings:
		if o["island"] == i and o["type"] not in World.ROADS and not world.types[o["type"]].has("module_of"):
			n += 1
			people += o.get("residents", 0.0)
	var goods := 0.0
	for good: String in economy.isle(i).stock:
		goods += economy.isle(i).stock[good]
	hud.ask.ask("Give up %s?" % name_, "This is its last harbour. Without it you lose the island: everything on it is gone, and anyone may settle it. Your ships and soldiers stay yours.",
		[["house", str(n), "buildings"], ["person1", str(roundi(people)), "people"], ["warehouse", str(roundi(goods)), "goods"]],
		"Give up the island", "Keep it", func() -> void:
			if is_same(world.occupant.get(b["tiles"][0]), b) and last_harbour(b):  # it still stands and is ours
				give_up_island(i))


## An island of ours becomes nobody's, with nothing left on it.
func give_up_island(i: int) -> void:
	_clear_island(i)
	world.claim_island(i, "")
	_leave_island(i)
	message = "You have given up %s" % world.islands[i]["name"]
	_refresh_preview()
	hud.update_info()
	hud.update_stats()
	hud.rebuild_actions()


## An island of the other player's is ours now.
func take_island(i: int, rows: Array, stock: Dictionary) -> void:
	for b in world.foreign.duplicate():
		if b["island"] == i:
			drop_foreign(b)
	world.claim_island(i)
	var made := {}
	for row: Dictionary in rows:
		var tiles: Array[Vector2i] = []
		tiles.assign(row["tiles"])
		if not world.types.has(row["type"]) or tiles.any(func(h: Vector2i) -> bool: return world.occupant.has(h)):
			continue
		var b := world.add(row["type"], tiles, false)
		for k: String in TAKEN_ALONG:
			if row.has(k):
				b[k] = row[k]
		if Conquest.fortified(b):  # its walls are in ruins
			b["hp"] = 0.0
			b["down"] = true
		if world.is_house(b["type"]):
			economy._reach(int(b["tier"]))
		made[tiles[0]] = b
	for row: Dictionary in rows:
		if row.has("farm") and made.has(row["farm"]) and made.has(row["tiles"][0]):
			made[row["tiles"][0]]["owner"] = made[row["farm"]]
	world.gen += 1
	economy.isle(i).stock = stock
	for b: Dictionary in made.values():
		_add_view(b)
	_villas_due = true
	Sounds.ui("win")
	message = "%s is yours!" % world.islands[i]["name"]
	hud.update_info()
	hud.update_stats()
	hud.rebuild_actions()


## Both had claimed it, and it is the host's: what stood there is gone.
func lose_island(i: int) -> void:
	_clear_island(i)
	world.claim_island(i, "rival")
	message = "%s was quicker on %s" % [world.rival, world.islands[i]["name"]]
	hud.update_info()


func _clear_island(i: int) -> void:
	for b in world.buildings.duplicate():
		if b["island"] == i:
			world.remove_at(b["tiles"][0])
			shipyard.scrap(b)
			if b.has("node"):
				b["node"].queue_free()
			if is_same(b, selected):
				_select_none()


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
		SaveGame.write_soon(world, economy, fleet.ships, SaveGame.AUTOSAVE_PATH, army, _autosave_about)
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
	var err := SaveGame.write(world, economy, fleet.ships, path, army, _head())
	if err.is_empty():
		_saved_at = Time.get_ticks_msec()
	message = err if err else "Game saved"
	hud.update_info()
	return err


## Picks up the game from a save: the one told, or else the newest that can be read and fits this map.
func load_game(path := "") -> void:
	_end_multiplayer()
	_settle_autosave()
	var why := ""  # what is wrong with the first one that can't be loaded
	for p: String in [path] if path else SaveGame.all():
		var d := SaveGame.read(p)
		if not d.is_empty() and not SaveGame.fits(d, world):
			var next := SaveGame.way_to(p, d)
			if next:
				go_to(next)
				return
		elif not d.is_empty():
			_take_up(d)
			_saved_at = Time.get_ticks_msec()
			message = "Game loaded" if why.is_empty() else "%s. Loaded the one before it" % why
			hud.update_info()
			return
		if why.is_empty():
			var version = SaveGame.head(p).get("version")
			var damaged := d.is_empty() and (version == null or SaveGame._readable(version))
			why = ("%s is damaged" if damaged else "%s is from an older version") % ("That save" if path else "The newest save")
	message = "%s and can't be loaded" % why if why else "No save found"
	hud.update_info()


## Starts over: on the islands there are, or with `map` ({} is the fixed map) on others. gold: what the settlers bring,
## -1 for what the rules sheet says; level: how strong the Telchines are (Telchines.LEVELS), -1 as usual; home: the island to start on.
func new_game(sandbox: bool, map := world.map, gold := -1, level := -1, home := 0) -> void:
	_end_multiplayer()
	if map != world.map or home != world.home or world.second >= 0 or (map.is_empty() and world.coast < 2):
		go_to({"map": map, "sandbox": sandbox, "gold": gold, "telchines": level, "home": home})
		return
	_take_up(_fresh.duplicate(true))
	_set_rules(sandbox, gold, level)
	_saved_at = -1
	rig.set_view(world.harbours[home] + Vector2(7, 12), 40.0)
	hud.store_panel.shut()
	hud.production.visible = false
	hud.trade.visible = false
	hud.bar.settle.shut = false
	hud.bar.open = true
	hud.bar._mark()
	message = ""  # the settling screen says what to do
	hud.update_info()
	hud.update_stats()


## How a new game is to be played (the Rules step of game_setup.gd).
func _set_rules(sandbox: bool, gold: int, level: int) -> void:
	economy.sandbox = sandbox
	economy.telchines = Telchines.usual(sandbox) if level < 0 else level
	if gold >= 0:
		economy.gold = gold
	world.start_gold = gold
	hud.sandbox_button.set_pressed_no_signal(sandbox)
	hud.update_info()
	hud.update_stats()


## News of something out in the world: a click on it goes there.
func tell_of(text: String, at: Vector2) -> void:
	news_from = [text, at]
	message = text
	hud.update_info()


## The town in a few words: for the game menu and the list of saves.
func about() -> Dictionary:
	var homes := {}  # island -> houses
	var living := 0.0
	for b in world.buildings:
		if world.is_house(b["type"]) and world.is_mine(b["island"]):
			homes[b["island"]] = homes.get(b["island"], 0) + 1
			living += b.get("residents", 0.0)
	var i: int = my_start() if homes.is_empty() else homes.keys().reduce(func(a: int, b: int) -> int: return b if homes[b] > homes[a] else a)
	return {"title": world.islands[i]["name"], "people": int(living), "gold": int(economy.gold), "tier": maxi(economy.reached, economy.reached_east),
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


## Back to the home screen.
func go_home() -> void:
	_end_multiplayer()
	_settle_autosave()
	World.next = {}
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(HomeScreen.SCENE)


func leave() -> void:
	_end_multiplayer()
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
	army.time = played
	autosave_clock = 0.0
	for b in world.buildings:
		if b.has("node"):
			b["node"].queue_free()
	for b in world.foreign:
		if b.has("node"):
			b["node"].queue_free()
	for s in fleet.ships:
		s.queue_free()
	fleet.ships.clear()
	for s in army.squads:
		s.queue_free()
	army.squads.clear()
	BattleFx.clear()
	selected_squads.clear()
	_select_none()
	SaveGame.restore(d, world, economy)
	SaveGame.restore_training(d, army, world)
	world.prepare_walking()
	world.kinds()  # for the first autosave
	world.land.reset()
	_dirty_tiles.clear()
	_dirty_chunks.clear()
	preview._ground_at.clear()
	for b in world.standing():
		_add_view(b)
	for b in world.foreign:
		light_foreign(b)
	for ch in chunks.values():
		ch.rebuild()
	for row in d["ships"]:
		var s := fleet._spawn_ship(Vector2i(row["hex"][0], row["hex"][1]), row.get("kind", "trade"))
		s.hp = row.get("hp", s.hp)
		s.stops = []
		for idx in row["stops"]:
			if idx is String or idx is Array:  # a place of others
				s.stops.append(market.unpacked(idx))
			else:
				s.stops.append(world.buildings[int(idx)] if idx >= 0 and idx < world.buildings.size() else {})
		s.take_plans(row.get("plans", []))
		s.take_transfers(row.get("transfers", {}))  # saves from before every stop had its own plan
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
		s.spared = row.get("spared", 0.0)
		s.fetch = row.get("fetch", false)
	for row in d.get("squads", []):
		if row["kind"] == "raiders":  # from a raid on a harbour, in a very old save: nobody raids them any more
			continue
		var q := _make_squad(row["kind"], Vector2(row["pos"][0], row["pos"][1]), row["side"])
		q.might = row.get("might", 1.0)
		q.hp = row["hp"]
		q.home = int(row["home"])
		q.title = row["title"]
		if row.get("post") is Array:
			q.post = Vector2(row["post"][0], row["post"][1])
		q.order = row.get("order", "free")
		q.form = row.get("form", "line")
		q.abreast = int(row.get("abreast", 0))
		q.fire = row.get("fire", true)
		if row.get("facing") != null:
			q.facing = float(row["facing"])
			q.turn_to(Vector2(sin(q.facing), cos(q.facing)), true)
		var on := int(row.get("aboard", -1))
		if on >= 0 and on < fleet.ships.size():
			q.aboard = fleet.ships[on]
			q.visible = false
			fleet.ships[on].troops.append(q)
		q.lose_men()
	for k in d["ships"].size():  # ships on the same route share it again
		var first := int(d["ships"][k].get("with", k))
		if first >= 0 and first < k:
			fleet.ships[k].stops = fleet.ships[first].stops
			fleet.ships[k].plans = fleet.ships[first].plans
	supply.forget()
	for k in d["ships"].size():  # escorts point at other saved ships
		var e: int = int(d["ships"][k].get("escort", -1))
		if e >= 0 and e < fleet.ships.size():
			fleet.ships[k].escort = fleet.ships[e]
	for b in SaveGame.settle_east(d, world, economy) + SaveGame.root_trees(world):
		if b.has("node"):
			b["node"].queue_free()
	for s in fleet.ships:
		fleet._sail(s)
	telchines.take_up()
	places.show()
	set_tool("")  # what was in hand or lit up under the mouse belonged to the other game
	hud.sandbox_button.set_pressed_no_signal(economy.sandbox)
	hud.update_stats()
