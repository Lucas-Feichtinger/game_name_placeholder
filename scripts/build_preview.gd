extends RefCounted
## The placing preview: what is in hand as a ghost over the tiles it would take, green or red, the grid round the mouse,
## and the shade over the tiles a building reaches. It also turns and snaps what is in hand (game.origin, game.rot) and
## says why it can't go there. Input, tools and building itself are in main.gd, which calls refresh() after each change.
## Use it with `const BuildPreview := preload("res://scripts/build_preview.gd")`.

const OK_COLOR := Color(0.35, 0.9, 0.45, 0.45)
const BAD_COLOR := Color(1.0, 0.3, 0.25, 0.5)
const SELECT_COLOR := Color(1.0, 0.85, 0.3, 0.45)
const AREA_COLOR := Color(1.0, 1.0, 1.0, 0.12)
const OUTLINE_RANGE := 9                            # tiles round the mouse that get outlines while placing
const FREE_LINE := Color(1.0, 1.0, 1.0, 0.22)       # open ground
const TAKEN_LINE := Color(0.75, 0.25, 0.15, 0.75)   # a building stands here
const ROAD_LINE := Color(0.95, 0.75, 0.35, 0.6)     # a road
const BLOCKED_LINE := Color(0.15, 0.15, 0.2, 0.5)   # water, rock or river: never buildable
const HELP_COLOR := Color(0.45, 1.0, 0.4, 0.5)     # the houses a bakery, temple or the like in hand would help
const CLAIM_COLOR := Color(0.95, 0.8, 0.35, 0.28)  # shade over the forest or fields a producer works itself

const HoverCard := preload("res://scripts/hover_card.gd")

var game: Node  # main.gd
var world: World
var economy: Economy
var sea: Sea
var why_not := ""  # why what is in hand can't be put where the mouse is, or "" if it can
var helps := []       # the houses that what is in hand would help from here, [house, need] (Economy.would_help); signs.gd puts what they get over them
var help_said := ""   # ... in words
var plan_sum := ""  # the block of houses being dragged out: how many will be built and for how much
var overlay := MeshInstance3D.new()
var reach := MeshInstance3D.new()  # under it: the ground of the farms round the mouse, or of the selected building
var _reach_for := []  # what that was drawn for
var _ground_at := {}   # tile -> how high its four corners and its middle lie, for marks on it; until the ground changes
var ghost := Node3D.new()


func setup(g: Node) -> void:
	game = g
	world = g.world
	economy = g.economy
	sea = g.sea
	overlay.mesh = ImmediateMesh.new()
	var om := StandardMaterial3D.new()
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.vertex_color_use_as_albedo = true
	om.vertex_color_is_srgb = true
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	om.no_depth_test = true
	om.render_priority = 1
	overlay.material_override = om
	game.add_child(overlay)
	reach.mesh = ImmediateMesh.new()
	reach.material_override = om.duplicate()
	om.render_priority = 2  # what is in hand over the ground it gets
	game.add_child(reach)
	game.add_child(ghost)


func refresh() -> void:
	var hover: Vector2i = game.hover
	var tool: String = game.tool
	game.origin = hover
	why_not = ""
	helps = []
	help_said = ""
	if (world.types.get(tool, {}).get("requires") == "rock" or world.types.get(tool, {}).has("water")) and world.terrain.has(hover):
		var s := world.snap(tool, hover, game.rot >= Tile.TURNS)
		if s:
			game.origin = s[0]
			game.rot = s[1]
	if tool == "warehouse" and _by_the_sea(hover):
		var s := world.snap_quay(tool, hover, game.rot >= Tile.TURNS)  # the harbour moves up to the water and turns its quay to it by itself
		if s:
			game.origin = s[0]
			game.rot = s[1]
		else:
			var r := _harbour_rot(hover, -2.0, game.rot >= Tile.TURNS)
			if r >= 0:
				game.rot = r
	var im: ImmediateMesh = overlay.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var drew := false
	for c in ghost.get_children():
		c.queue_free()
	_draw_reach()
	if not game.selected.is_empty():
		for h: Vector2i in game.selected["tiles"]:
			_fill(im, h, SELECT_COLOR)
			drew = true
	if game.fleet.selected_ship:
		for b: Dictionary in game.fleet.selected_ship.stops:
			if not b.is_empty():
				for h: Vector2i in b["tiles"]:
					_fill(im, h, SELECT_COLOR)
					drew = true
	if world.terrain.has(hover) and tool != "" and tool not in game.PICKERS and not tool.begins_with("stop"):
		_outlines(im, hover)
	if world.terrain.has(hover) and tool != "" and not tool.begins_with("stop"):
		var tiles: Array[Vector2i] = [hover]
		var color := BAD_COLOR
		if tool in game.PICKERS:
			if world.occupant.has(hover):
				var b: Dictionary = world.occupant[hover]
				tiles = b["tiles"]
				if tool == "move":
					why_not = game.move_problem(b)
				elif tool == "upgrade":
					why_not = economy.upgrade_problem(b) if world.is_house(b["type"]) else "Only houses move up"
				if tool != "demolish" and why_not.is_empty():
					color = OK_COLOR
			elif tool != "demolish":
				color = Color(1, 1, 1, 0.18)
		elif tool in World.ROADS:
			var isle: int = world.island.get(hover, -1)
			if game.road_start == game.NO_HEX:
				color = OK_COLOR if world.road_ok(hover, isle) else BAD_COLOR
				game.message = "Click where the road starts"
			else:
				tiles = world.road_path(game.road_start, hover)
				var n: int = game._new_road(tiles)
				var cost := world.cost_of(tool, world.region(isle))
				var price := {}
				for g in cost:
					price[g] = n * cost[g]
				color = OK_COLOR if not tiles.is_empty() and economy.cost_problem_of(price, isle) == "" else BAD_COLOR
				var parts := price.keys().map(func(g): return "%d %s" % [price[g], g])
				game.message = ("%s: %d new tiles, %s" % [world.types[tool]["name"], n, ", ".join(parts)]) if not tiles.is_empty() else "No way through for a road"
				if tiles.is_empty():
					tiles = [hover]
				_fill(im, game.road_start, SELECT_COLOR)
		elif tool == "wall":
			var isle: int = world.island.get(hover, -1)
			if game.road_start == game.NO_HEX:
				why_not = economy.lock_problem("wall", world.region(isle)) if isle >= 0 else "Not on the water"
				color = OK_COLOR if why_not.is_empty() and world.wall_piece(hover, isle) != "Something is already built here" else BAD_COLOR
				game.message = "Click where the wall starts"
			else:
				var plan: Dictionary = game.wall_plan()
				why_not = plan["why"]
				for h: Vector2i in plan["bad"]:
					_fill(im, h, BAD_COLOR)
				tiles.assign(plan["tiles"].keys())
				color = OK_COLOR if plan["why"] == "" else BAD_COLOR
				var gates: int = plan["tiles"].values().count("gate")
				game.message = "City wall: %d tiles%s, %s" % [tiles.size(), " with %d gate%s" % [gates, "" if gates == 1 else "s"] if gates else "", ", ".join(plan["price"].keys().map(func(g: String) -> String: return "%d %s" % [plan["price"][g], g.replace("_", " ")]))] if tiles else plan["why"]
				_fill(im, game.road_start, SELECT_COLOR)
				if tiles.is_empty():
					tiles = [hover]
		elif game.house_from != game.NO_HEX:
			var plan: Array = game.house_plan()
			for p: Dictionary in plan:
				var plot := world.footprint(tool, p["at"], game.rot)
				for h in plot:
					_fill(im, h, OK_COLOR if p["why"].is_empty() else BAD_COLOR)
				if p["why"].is_empty():
					_ghost(tool, plot)
			tiles = [] as Array[Vector2i]
			var said := _plan_text(plan)
			plan_sum = said[0]
			game.message = said[1]
		else:
			tiles = world.footprint(tool, game.origin, game.rot)
			why_not = game._build_problem(tool, game.origin, game.rot)
			if why_not.is_empty():
				color = OK_COLOR
			var def: Dictionary = world.types[tool]
			if def.has("spots"):  # where such a mine can go on this island
				for s: Dictionary in world.spots_for(tool, world.island.get(hover, -1), true):
					for h: Vector2i in s["tiles"]:
						_fill(im, h, SELECT_COLOR)
			var r: int = def.get("area", {}).get("radius", def.get("reach", 0))
			if r:
				for h in Tile.within(Tile.from_plane(Tile.center(tiles)), r):
					_fill(im, h, AREA_COLOR)
				for h in world.claim({"type": tool, "tiles": tiles}):  # what it would get, after older neighbours
					_fill(im, h, CLAIM_COLOR)
			helps = economy.would_help(tool, world.island.get(tiles[0], -1), world.hub({"tiles": tiles}), game.moving)
			for p: Array in helps:
				for h: Vector2i in p[0]["tiles"]:
					_fill(im, h, HELP_COLOR)
			help_said = _help_text(tool)
			if game.moving:
				for h: Vector2i in game.moving["tiles"]:  # where it stands now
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


## "5 houses get +1 person, +1 gold", or that none here would.
func _help_text(tool: String) -> String:
	if not economy.tiers.values().any(func(t: Dictionary) -> bool: return t["needs"].get(tool, {}).get("service", false)):
		return ""
	if helps.is_empty():
		return "No house in reach gets anything new from it"
	var gets := {}
	for p: Array in helps:
		gets[HoverCard.gives(p[1])] = true
	return "%d house%s %s" % [helps.size(), " gets" if helps.size() == 1 else "s get", gets.keys()[0] if gets.size() == 1 and gets.keys()[0] else "a bonus from here"]


## ["6 houses, 12 wood", "2 don't fit  ·  Not enough wood for 3 more"]: what will be built, and what keeps the rest.
func _plan_text(plan: Array) -> Array:
	var n := plan.filter(func(p: Dictionary) -> bool: return p["why"].is_empty()).size()
	var price: Dictionary = game._times(world.cost_of(game.tool, world.region(world.island.get(game.house_from, -1))), n)
	var sum := "%d house%s, %s" % [n, "" if n == 1 else "s", "free" if economy.sandbox else ", ".join(price.keys().map(func(g: String) -> String: return "%d %s" % [price[g], g]))]
	var parts := PackedStringArray()
	var blocked := plan.filter(func(p: Dictionary) -> bool: return not p["fits"]).size()
	if blocked:
		parts.append("%d do%s fit" % [blocked, "esn't" if blocked == 1 else "n't"])
	var poor := plan.filter(func(p: Dictionary) -> bool: return p["fits"] and not p["why"].is_empty())
	if poor:
		parts.append("%s for %d more" % [poor[0]["why"], poor.size()])
	return [sum, "  ·  ".join(parts)]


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


## Whether a harbour could go anywhere round h: it needs both land and water, no further off than World.snap_quay looks
## and its plot reaches. Out at sea or inland this saves trying every place and turn.
func _by_the_sea(h: Vector2i) -> bool:
	var r := 0
	for p: Vector2i in world.types["warehouse"]["footprint"]:
		r = maxi(r, maxi(absi(p.x), absi(p.y)))
	var wet := false
	var dry := false
	for t in Tile.within(h, 5 + r) if world.terrain.has(h) else []:
		if world.terrain.get(t, World.T.DEEP) in World.WATER:
			wet = true
		else:
			dry = true
		if wet and dry:
			return true
	return false


## Shades the reach or the fields of the selected building, and those of the farms round the mouse while laying fields
## for them. A mesh of its own, drawn again only when a building or one of those changes: twelve farms are thousands of tiles.
func _draw_reach() -> void:
	var list := [] if game.selected.is_empty() or game.selected.has("foreign") else [game.selected]
	var parent: String = world.types.get(game.tool, {}).get("module_of", "")
	if parent and world.terrain.has(game.hover):
		for b in world.buildings:
			if b["type"] == parent and not is_same(b, game.selected) and Tile.distance(world.hub(b), game.hover) < 40:
				list.append(b)
	var now := [world.gen] + list.map(func(b: Dictionary) -> Vector2i: return b["tiles"][0])
	if now == _reach_for:
		return
	_reach_for = now
	var color_of := {}  # each tile once, however many of them reach it
	for b: Dictionary in list:
		var def: Dictionary = world.types[b["type"]]
		var r: int = def.get("area", {}).get("radius", def.get("reach", 0))
		for h in Tile.within(world.hub(b), r) if r else []:
			color_of.get_or_add(h, AREA_COLOR)
	for b: Dictionary in list:
		for h in world.claim(b):
			color_of[h] = AREA_COLOR.blend(CLAIM_COLOR)
	var im: ImmediateMesh = reach.mesh
	im.clear_surfaces()
	if color_of.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for h: Vector2i in color_of:
		_fill(im, h, color_of[h])
	im.surface_end()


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
	var y := _heights(h)
	const UP := 0.05
	for i in Tile.SIDES:
		var j := (i + 1) % Tile.SIDES
		var a0 := Tile.corner(c, i, 0.95)
		var a1 := Tile.corner(c, j, 0.95)
		var b0 := Tile.corner(c, i, 0.86)
		var b1 := Tile.corner(c, j, 0.86)
		for p: Vector3 in [Vector3(a0.x, y[i] + UP, a0.y), Vector3(a1.x, y[j] + UP, a1.y), Vector3(b1.x, y[j] + UP, b1.y),
				Vector3(a0.x, y[i] + UP, a0.y), Vector3(b1.x, y[j] + UP, b1.y), Vector3(b0.x, y[i] + UP, b0.y)]:
			im.surface_set_color(color)
			im.surface_add_vertex(p)


## How high the ground lies under a tile's four corners and its middle, for marks drawn on it.
func _heights(h: Vector2i) -> PackedFloat32Array:
	if not _ground_at.has(h):
		var out := PackedFloat32Array()
		for i in Tile.SIDES:
			out.append(maxf(TerrainChunk.height_at(world, Tile.corner(Tile.to_plane(h), i, 0.9)), 0.0))
		out.append(maxf(TerrainChunk.height(world, h), 0.0))
		_ground_at[h] = out
	return _ground_at[h]


func _fill(im: ImmediateMesh, h: Vector2i, color: Color) -> void:
	var c := Tile.to_plane(h)
	var y := _heights(h)
	const UP := 0.04
	for i in Tile.SIDES:
		var j := (i + 1) % Tile.SIDES
		var a := Tile.corner(c, i, 0.94)
		var b := Tile.corner(c, j, 0.94)
		for p: Vector3 in [Vector3(c.x, y[Tile.SIDES] + UP, c.y), Vector3(a.x, y[i] + UP, a.y), Vector3(b.x, y[j] + UP, b.y)]:
			im.surface_set_color(color)
			im.surface_add_vertex(p)


## A see-through copy of the building under the mouse while placing it.
func _ghost(id: String, tiles: Array[Vector2i]) -> void:
	var def: Dictionary = world.types[id]
	if not def.has("model"):
		return
	var mi := MeshInstance3D.new()
	if id in World.FORTS:
		var look: Array = game.fort_look(id, tiles[0], game.rot)
		mi.mesh = Models.building(def["model"], look[0], look[1], game.rot >= Tile.TURNS, world.plot_size(game.tool))["mesh"]
	else:
		mi.mesh = Models.building(def["model"], def.get("tier", 1), game._variant(tiles[0]), game.mirrored(id, tiles[0], game.rot), world.plot_size(game.tool))["mesh"]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 0.6)
	mi.material_override = mat
	if id not in ["wall", "gate"]:
		game._turn(mi, game.rot)
	game._stand(mi, id, tiles)
	ghost.add_child(mi)
