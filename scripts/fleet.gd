extends RefCounted
## The ships in the running game and the player's hand on them: which are selected, orders, routes and their stops,
## escorts, ships built, arriving and lost, their marks and courses on the water, the quays they lie at, and the colonies
## founded from their holds. How ships move and look for a way is in ship.gd and sea.gd.
## Use it with `const Fleet := preload("res://scripts/fleet.gd")`.

const Sounds := preload("res://scripts/sounds.gd")
const BuildPreview := preload("res://scripts/build_preview.gd")
const COLONY_LOAD := 10.0          # wood or bamboo poles a ship must carry to found a colony (gold comes from the treasury)
const Conquest := preload("res://scripts/conquest.gd")
const ShipView := preload("res://scripts/ship_view.gd")
const FLEET_GAP := 6.6  # how far apart ships stop that were sent off together
const SHIP_DOTS := 0.9  # from one dot of a course to the next
const SQUAD_DOTS := 0.6
const SHIP_RING := Color(1.0, 0.85, 0.3, 0.85)
const COURSE := Color(1.0, 0.95, 0.8, 0.7)
const GOTO_MARK := Color(0.85, 0.35, 0.2, 0.9)

var game: Node  # main.gd
var world: World
var economy: Economy
var sea: Sea
var army: Army
var ships: Array[Ship] = []
var selected_ship: Ship = null
var picked: Array[Ship] = []  # the ships picked together with selected_ship, itself included; read it through _my_ships()
var colony_ship: Ship = null       # founding a colony: the harbour is placed from this ship's hold
var ship_marks := MeshInstance3D.new()  # the selected ship's ring and where it is bound
var courses := MultiMeshInstance3D.new()  # ... and the dots of its way there
var _courses_for := []  # the ways those dots were laid for
var _quays := []      # [harbour, where ships lie at it], kept until a building changes
var _quays_gen := -1


func setup(g: Node) -> void:
	game = g
	world = g.world
	economy = g.economy
	sea = g.sea
	army = g.army
	var om: Material = g.preview.overlay.material_override
	ship_marks.mesh = ImmediateMesh.new()
	ship_marks.material_override = om
	game.add_child(ship_marks)
	var disc := ImmediateMesh.new()  # 1 wide; how big each dot is stands in its transform
	disc.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_ring(disc, Vector2.ZERO, 1.0, 1.0, COURSE, 0.0, 8)
	disc.surface_end()
	courses.multimesh = MultiMesh.new()
	courses.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	courses.multimesh.mesh = disc
	courses.material_override = om
	game.add_child(courses)


func own_ships() -> Array:
	return ships.filter(func(s: Ship) -> bool: return not s.is_enemy())


## Gold a minute for all of them.
func upkeep() -> float:
	return own_ships().reduce(func(sum: float, s: Ship) -> float: return sum + Ship.upkeep(s.kind), 0.0)


## The player's selected ships, the one the panel is about first.
func _my_ships() -> Array[Ship]:
	var out: Array[Ship] = []
	if not is_instance_valid(selected_ship) or selected_ship.is_enemy():
		return out
	out.append(selected_ship)
	if selected_ship in picked:
		for s in picked:
			if is_instance_valid(s) and s != selected_ship and ships.has(s):
				out.append(s)
	return out


# --- colonies -------------------------------------------------------------------

## The island a ship lies off, if it isn't yours (free or held by the Telchines), or -1.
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


## What a ship builds the harbour of an island from: what they build with there if it has enough of that, else the other.
func colony_good(s: Ship, isle: int) -> String:
	var goods := ["poles", "wood"] if world.region(isle) == "east" else ["wood", "poles"]
	return goods[1] if s.cargo.get(goods[0], 0.0) < COLONY_LOAD and s.cargo.get(goods[1], 0.0) >= COLONY_LOAD else goods[0]


func settle_cost(t: Dictionary) -> Dictionary:
	var cost: Dictionary = world.types["warehouse"]["cost"]
	return {"gold": cost.get("gold", 0), colony_good(t["ship"], t["island"]): COLONY_LOAD} if t["ship"] else cost


## Why it can't be paid for yet ("" if it can).
func settle_problem(t: Dictionary) -> String:
	if t["ship"] == null:
		return economy.cost_problem("warehouse", t["island"])
	if economy.sandbox:
		return ""
	if economy.gold < world.types["warehouse"]["cost"].get("gold", 0):
		return "Not enough gold"
	if t["ship"].cargo.get(colony_good(t["ship"], t["island"]), 0.0) < COLONY_LOAD:
		return "The ship needs %d wood or bamboo poles in its hold to build the harbour" % COLONY_LOAD
	return ""


## Start placing the colony's harbour from this ship's hold.
func found_colony(s: Ship) -> void:
	var i := colony_island(s)
	if i < 0 or world.owner(i) != "":
		return
	game.set_tool("warehouse")
	colony_ship = s
	game.message = "Place the harbour on the coast of %s, near the ship" % world.islands[i]["name"]
	game.hud.update_info()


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
	colony_ship.unload(colony_good(colony_ship, isle), COLONY_LOAD)
	economy.first_poles(isle)


## Every harbour with room for a ship and where ships lie at it: [[building, spot], ...]. Kept until a building changes:
## looking for them anew with every question made a click on a harbour slow.
func quays() -> Array:
	if _quays_gen != world.gen:
		_quays_gen = world.gen
		_quays.clear()
		for b in world.buildings:
			if b["type"] == "warehouse":
				var tile := sea.dock(b)
				if tile != Vector2i.MAX:
					_quays.append([b, Tile.to_plane(tile)])
	return _quays


## The harbour of yours a ship lies at (its quay within reach), or {}.
func harbour_at(s: Ship) -> Dictionary:
	var at := s.plane_pos()
	for q: Array in quays():
		if world.is_mine(q[0]["island"]) and q[1].distance_to(at) < 4.0:
			return q[0]
	return {}


## Whether a ship of yours lies still at one of your harbours, ready to be loaded by hand. One that only calls there on
## its route is not.
func moored(s: Variant) -> bool:
	return is_instance_valid(s) and ships.has(s) and not s.is_enemy() and s.path.is_empty() and s.wait <= 0.0 and not harbour_at(s).is_empty()


# --- ships -----------------------------------------------------------------

func ship_at_mouse() -> Ship:
	var p: Vector3 = game.rig.ground_at(game.get_viewport().get_mouse_position())
	if p == Vector3.INF:
		return null
	for s in ships:
		if s.plane_pos().distance_to(Vector2(p.x, p.z)) < (4.0 if s.kind == "kraken" else 2.6):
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


## A ship no shipwright of ours built, on the sea with its view: the Telchines' or the other player's.
func _make_ship(kind: String, at: Vector2, remote := false) -> Ship:
	var s := Ship.new()
	s.remote = remote
	s.set_kind(kind)
	s.position = Vector3(at.x, 0, at.y)
	ships.append(s)
	_dress(s)
	return s


## The view of a ship: model and health bar.
func _dress(s: Ship) -> void:
	var bar := _health_bar(Vector2(2.6, 0.24), {"kraken": 5.0, "junk": 4.9}.get(s.kind, 4.0), s.is_enemy())
	_view(s)
	s.add_child(bar)
	s.bar = bar
	s.game_speed = game.speed
	game.add_child(s)
	_update_bar(s)


## What one sees of it.
func _view(s: Ship) -> void:
	if s.kind == "kraken":
		var m := MeshInstance3D.new()
		m.mesh = Models.ship(s.kind)
		s.add_child(m)
	else:
		var view := ShipView.new()
		s.add_child(view)
		s.set_meta("view", view)
		view.setup(s, ship_colour(s))


## The colour of whoever sails it. The first of the colours is the soldiers' own red.
func ship_colour(s: Ship) -> Color:
	if s.kind == "pirate":
		return Color("4a3a40")
	return game.colour_of("rival" if s.remote else "player")


## The players have other colours.
func repaint() -> void:
	for s in ships:
		if s.has_meta("view"):
			s.get_meta("view").paint(ship_colour(s))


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
	var share := clampf(s.hp / s.full(), 0.0, 1.0)
	s.bar.visible = share < 1.0 or s.is_wild() or (s.remote and world.war)
	s.bar.scale.x = maxf(share, 0.02)


## Sunk ships keel over and go under; ships that sail away just vanish.
func _on_ship_removed(s: Ship) -> void:
	army.lost_with(s)
	var news: String = game.message  # that it was sunk: putting the tool away would wipe it
	if s == colony_ship:
		game.set_tool("")
	if s == selected_ship:
		var rest := _my_ships()
		rest.erase(s)
		game._select_none()
		if rest:  # another one of them takes the lead
			picked = rest
			selected_ship = rest[0]
			game._selection_changed()
	if game.message != news:
		game.message = news
		game.hud.update_info()
	if s.hp > 0:
		s.queue_free()
		return
	Sounds.at("wreck", s.position)
	s.bar.visible = false
	s.game_speed = 0.0
	var tw: Tween = game.create_tween()
	tw.tween_property(s, "rotation:x", 1.2, 2.0)
	tw.parallel().tween_property(s, "position:y", -2.5, 2.5)
	tw.tween_callback(s.queue_free)


func build_ship(yard: Dictionary, kind := "trade") -> void:
	var why: String = game.shipyard.problem(yard, kind)
	game.message = why
	if why.is_empty() and game.shipyard.order(yard, kind) and not economy.sandbox:
		game.message = "%s ordered" % Ship.KINDS[kind]["name"]
	game._show_slip(yard)
	game.hud.update_info()
	game.hud.update_stats()
	game.hud.update_details()


func cancel_ship(yard: Dictionary, k: int) -> void:
	game.shipyard.cancel(yard, k)
	game.message = "Order cancelled: its price is back" if not economy.sandbox else ""
	game._show_slip(yard)
	game.hud.update_info()
	game.hud.update_stats()
	game.hud.update_details()


## A finished ship goes into the water. The key for the next ship goes to this one.
func _launch(yard: Dictionary, kind: String) -> Ship:
	var s := _spawn_ship(sea.dock(yard), kind)
	game._turn_of["ship"] = own_ships().size() - 2
	Sounds.at("launch", s.position)
	return s


func route_ok(s: Ship) -> bool:
	return s.stops.all(stands)


## Whether a stop is a harbour of ours, or a place of others that is there.
func stands(b: Dictionary) -> bool:
	return not b.is_empty() and (game.market.stands(b) if b.has("market") else world.still_here(b))


## Send the ship toward the spot it was ordered to, else its current stop (idle when the route is incomplete).
func _sail(s: Ship) -> void:
	s.path = PackedVector2Array()
	if s.goto != Vector2.INF:
		s.path = sea.route(s.plane_pos(), s.goto)
	elif route_ok(s):
		s.path = sea.to_dock(s.plane_pos(), s.stops[s.leg])


## A quay or a pier was built over a ship, or shuts it in: it is moved to open water beside it (user, 2026-12-23: "my ship
## got stuck in the harbour"). Asked when something was built and after loading.
func free_ships() -> void:
	if _freed == world.gen:
		return
	_freed = world.gen
	for s in ships:
		if s.remote or s.is_enemy() or sea.is_free(s.plane_pos()):
			continue
		var at := s.plane_pos()
		var to := Vector2.INF
		var b := harbour_at(s)
		if b:  # to where ships lie at this harbour
			to = Tile.to_plane(sea.dock(b))
		if to == Vector2.INF or not sea.is_free(to):
			to = sea.free_spot(at)
		if to == Vector2.INF:
			continue
		s.position = Vector3(to.x, s.position.y, to.y)
		if s.goto != Vector2.INF and (s.goto.distance_to(at) < 3.0 or not sea.is_free(s.goto)):
			s.goto = to
		if not s.path.is_empty() or (s.goto == Vector2.INF and s.wait <= 0.0):
			_sail(s)


var _freed := -1


## Right click with ships selected: the first sails to that spot, the others to open water round it.
func order_ships(p: Vector3) -> void:
	var list := _my_ships()
	order_ship(list[0], p)
	if game.message or p == Vector3.INF:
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
		if game.message:  # that spot can't be reached: next to the first, then
			order_ship(list[k], p)


## Right click with a ship selected: sail to that spot on the sea, or to a harbour's quay. It leaves its route
## and any escort and anchors there until sent on or put back on its route.
func order_ship(s: Ship, p: Vector3) -> void:
	if p == Vector3.INF:
		return
	var at := Vector2(p.x, p.z)
	var b: Dictionary = world.occupant.get(Tile.from_plane(at), {})
	var quay: bool = b.get("type") == "warehouse" and sea.has_dock(b)
	var post := world.outpost_at(at) if b.is_empty() and not sea.is_sea(at) else {}
	var lair: bool = post.get("kind") == "lair"
	if post.has("kind"):  # a rock without a pier: off its beach, where soldiers go ashore
		at = sea.free_spot(post["center"] + Vector2(0, post["half"].y + 3.0))
	elif post:  # the pier of a neutral
		b = game.market.stop(post["name"])
		quay = not b.is_empty()
	if quay and b.has("foreign") and s.stats()["attack"] > 0:  # a warship sent at the other player's harbour
		if not world.war:
			game.message = "You are at peace with %s. Declare war first" % world.rival
			game.hud.update_info()
			return
		s.assault = b if Conquest.walls(b) else {}
	else:
		s.assault = game.telchines.wall() if lair and s.stats()["attack"] > 0 and game.telchines.stands() else {}
	if quay:
		at = Tile.to_plane(sea.dock(b))
	elif not sea.is_sea(at):
		game.message = "Ships sail only on the open sea"
		game.hud.update_info()
		return
	var path := sea.to_dock(s.plane_pos(), b) if quay else sea.route(s.plane_pos(), at)
	if path.is_empty():
		game.message = "No way there by sea"
		game.hud.update_info()
		return
	s.goto = at
	s.fetch = lair and not game.telchines.loot().is_empty()
	s.escort = null
	s.wait = 0.0
	s.path = path
	game.message = ""
	game.hud.update_info()
	game.hud.rebuild_actions()
	game.hud.update_details()


## The selected ship: a gold ring round it, its course dotted across the water, and a terracotta ring where
## a right-click order sends it. The rings are redrawn every frame, the dots when one of them is passed.
func _draw_ship_marks() -> void:
	_lay_courses()
	var im: ImmediateMesh = ship_marks.mesh
	im.clear_surfaces()
	var marked := false
	var squads: Array[Squad] = game.selected_squads
	for q in squads:  # soldiers: the march dotted, a ring on the building they storm; battle_marks.gd has the rest
		if not is_instance_valid(q) or q.aboard:
			continue
		var storms: bool = q.target is Dictionary and (q.target.has("foreign") or q.target["type"] == "lair" or world.buildings.has(q.target))
		if q.side == "player" and not storms:
			continue
		if not marked:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			marked = true
		var y := q.position.y + 0.05
		if q.side != "player":
			_ring(im, q.plane_pos(), 0.95, 0.09, BuildPreview.BAD_COLOR, y)
		if storms:
			var tp: Vector2 = game.army._pos(q.target)
			_ring(im, tp, 2.2, 0.1, GOTO_MARK, TerrainChunk.height_at(world, tp) + 0.06)
	for b: Dictionary in game.conquest.theirs + _besieged():  # the ring round a harbour they fight for
		if b.get("foes", 0) or b.get("siege", 0.0) > 0.0:
			if not marked:
				im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				marked = true
			var c := world.gate(b)
			_ring(im, c, Conquest.RING, 0.16, GOTO_MARK if b.has("foreign") else BuildPreview.BAD_COLOR, TerrainChunk.height_at(world, c) + 0.25, 64)
	for o: Dictionary in game.places.sites("lighthouse"):  # and round a lighthouse that is being taken
		var st: Dictionary = game.places.state(o)
		if st["bar"] > 0.0:
			if not marked:
				im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				marked = true
			_ring(im, o["center"], float(game.places.rule("lighthouse_ring", 8.0)), 0.16, GOTO_MARK if st["by"] == "player" else BuildPreview.BAD_COLOR, o["high"] + 0.25, 64)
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


## Our harbours that are fought for.
func _besieged() -> Array:
	return game.conquest.ours.filter(func(b: Dictionary) -> bool: return b.get("foes", 0))


func _draw_ship_mark(im: ImmediateMesh, s: Ship) -> void:
	var r: float = 4.2 if s.kind == "kraken" else ShipView.ShipModels.KINDS[s.kind]["ring"]
	_ring(im, s.plane_pos(), r, 0.12, SHIP_RING if not s.is_enemy() else BuildPreview.BAD_COLOR)
	if s.goto != Vector2.INF and not s.is_enemy():
		var pulse := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.006)
		_ring(im, s.goto, 0.7 * pulse, 0.12, GOTO_MARK)
		_ring(im, s.goto, 0.16, 0.16, GOTO_MARK)


## The dots along the way of everything selected. They lie still, counted back from the end of the way, and are only
## laid again when one has been passed or the way is another: a long course has hundreds.
func _lay_courses() -> void:
	var ways := []  # [where it is now, its path, from dot to dot, first dot, size, on land]
	var now := []
	var squads: Array[Squad] = game.selected_squads
	for q in squads:
		if is_instance_valid(q) and not q.aboard and not q.path.is_empty():
			ways.append([q.plane_pos(), q.path, SQUAD_DOTS, 1.2, 0.11, true])
	if ships.has(selected_ship):
		for s in _my_ships():
			if not s.path.is_empty():
				ways.append([s.plane_pos(), s.path, SHIP_DOTS, 3.3, 0.2, false])
	for w: Array in ways:
		var long := 0.0
		var from: Vector2 = w[0]
		for p: Vector2 in w[1]:
			long += from.distance_to(p)
			from = p
		w.append(long)
		now.append_array([hash(w[1]), int((long - w[3]) / w[2] + 0.5)])
	if now == _courses_for:
		return
	_courses_for = now
	var dots: Array[Transform3D] = []
	for w: Array in ways:
		var from: Vector2 = w[0]
		var size := Basis.from_scale(Vector3(w[4], 1.0, w[4]))
		var first := fmod(w[6] + w[2] * 0.5, w[2])  # the last one lies half a gap before the end
		var walked: float = first + ceilf((w[3] - first) / w[2]) * w[2]
		for p: Vector2 in w[1]:
			var leg := from.distance_to(p)
			while walked < leg:
				var c := from.lerp(p, walked / leg)
				dots.append(Transform3D(size, Vector3(c.x, 0.06 + (TerrainChunk.height_at(world, c) if w[5] else 0.0), c.y)))
				walked += w[2]
			walked -= leg
			from = p
	var mm := courses.multimesh
	mm.instance_count = dots.size()
	for k in dots.size():
		mm.set_instance_transform(k, dots[k])


## A flat ring on the water (a filled disc when the width reaches the middle).
func _ring(im: ImmediateMesh, c: Vector2, r: float, w: float, col: Color, y := 0.06, n := 24) -> void:
	if r <= 0.3:
		n = 8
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
	s.fetch = false
	_sail(s)
	game.hud.rebuild_actions()
	game.hud.update_details()


func anchor(s: Ship) -> void:
	s.goto = s.plane_pos()
	s.fetch = false
	s.escort = null
	s.path = PackedVector2Array()
	game.hud.rebuild_actions()
	game.hud.update_details()


func _on_ship_arrived(s: Ship) -> void:
	if s.goto != Vector2.INF or not route_ok(s) or s.fighting or s.escort:  # an order, a chase or escort leg, not a stop
		return
	if s.stops[s.leg].has("market"):
		game.market.visit(s, s.leg)
		return
	economy.trade(s, s.leg)
	s.wait = Ship.LOAD_TIME
	Sounds.cargo(s)


func _on_ship_departed(s: Ship) -> void:
	for k in range(1, s.stops.size() + 1):  # past those where nobody trades now
		var next := (s.leg + k) % s.stops.size()
		if not s.stops[next].has("market") or game.market.shut(s.stops[next]).is_empty():
			if k == s.stops.size() and s.stops.any(func(b: Dictionary) -> bool: return b.has("market")):
				s.wait = 5.0  # all others are shut: it lies here and asks again
				return
			s.leg = next
			break
	_sail(s)


## Warships: the next click on one of your ships sets the ship to guard.
func pick_escort() -> void:
	game.set_tool("escort")
	game.message = "Click one of your ships to escort it"
	game.hud.update_info()


func _set_escort() -> void:
	var s := ship_at_mouse()
	if s == null or s.is_enemy() or s == selected_ship or selected_ship == null:
		game.message = "Click one of your other ships"
		return
	selected_ship.escort = s
	selected_ship.goto = Vector2.INF
	game.set_tool("")
	game.hud.rebuild_actions()
	game.hud.update_details()


func stop_escort(s: Ship) -> void:
	s.escort = null
	_sail(s)
	game.hud.rebuild_actions()
	game.hud.update_details()


## Start picking stop k of the selected ship: the next click on a harbour sets it.
func pick_stop(k: int) -> void:
	game.set_tool("stop%d" % k)
	game.message = "Click a harbour for stop %d" % (k + 1)
	game.hud.update_info()


func _set_stop(k: int) -> void:
	var b: Dictionary = world.occupant.get(game.hover, {})
	if b.get("type") != "warehouse":
		game.message = "That's not a harbour"
		return
	if selected_ship == null:
		return
	var s := selected_ship
	s.stops[k] = b
	if s.goto == Vector2.INF and s.wait <= 0.0 and not s.fighting and not s.escort:
		if s.path.is_empty():
			s.leg = 0
			_sail(s)
		elif s.leg == k:  # on its way to the stop that is another harbour now
			_sail(s)
	game.set_tool("")
	game.hud.update_details()


# Ships on the same route share its stops and plans: they hold the very same two arrays, so a change to one is a change
# to all.

## The ships that sail the route of this one, itself first.
func mates(s: Ship) -> Array:
	return [s] + ships.filter(func(o: Ship) -> bool: return o != s and is_same(o.stops, s.stops))


## A ship joins the route of another. It starts at the stop after the one the other is bound for, so that they don't
## sail side by side, and sets off if the other is under way.
func join_route(s: Ship, other: Ship) -> void:
	s.stops = other.stops
	s.plans = other.plans
	s.stuck.clear()
	s.wait = 0.0
	s.leg = (other.leg + 1) % s.stops.size()
	s.escort = null
	if on_route(other):
		s.goto = Vector2.INF
		_sail(s)
	else:
		s.goto = s.plane_pos()
		s.path = PackedVector2Array()
	game.hud.rebuild_actions()


func add_stop(s: Ship, harbour := {}) -> void:
	s.add_stop(harbour)
	game.hud.rebuild_actions()
	game.hud.update_details()


func remove_stop(s: Ship, k := s.stops.size() - 1) -> void:
	if s.stops.size() <= 2:
		return
	var all := mates(s)
	var bound := all.filter(func(o: Ship) -> bool: return k == o.leg and o.wait <= 0.0 and o.goto == Vector2.INF and not o.fighting and not o.escort)
	s.remove_stop(k)
	for o: Ship in all:
		if o != s:
			o.stop_gone(k)
	for o: Ship in bound:
		_sail(o)
	game.hud.rebuild_actions()
	game.hud.update_details()


## A stop of the route planned on the trading screen. A ship already on its way goes on, to the new harbour if it was
## bound for the old one; any other waits where it is for "Set sail", so that it doesn't leave half planned.
func plan_stop(s: Ship, k: int, harbour: Dictionary) -> void:
	var all := mates(s)
	var under_way := all.filter(on_route)
	s.stops[k] = harbour
	for o: Ship in all:
		o.stuck.clear()
		if o not in under_way:
			if o.goto == Vector2.INF:
				o.goto = o.plane_pos()
				o.path = PackedVector2Array()
		elif o.leg == k and o.wait <= 0.0 and not o.fighting:
			_sail(o)
	game.hud.rebuild_actions()


## Off on its route, whatever it was told to do before.
func set_sail(s: Ship) -> void:
	s.escort = null
	resume_route(s)


## Whether it sails its route now, and is not anchored, sent elsewhere or guarding another ship.
func on_route(s: Ship) -> bool:
	return route_ok(s) and s.goto == Vector2.INF and s.escort == null


## Takes the ship off its route; it stays where it is. Others on the same route keep it.
func clear_route(s: Ship) -> void:
	if s.goto == Vector2.INF:
		s.path = PackedVector2Array()
	s.stops = [{}, {}]
	s.plans = [Ship.new_plan(), Ship.new_plan()]
	s.stuck.clear()
	s.leg = 0
	s.wait = 0.0
	game.hud.rebuild_actions()


## What is wrong with a trade route, in a few words ("" if nothing).
func route_problem(s: Ship) -> String:
	if s.stops.all(func(b: Dictionary) -> bool: return b.is_empty()):
		return "No route yet"
	for k in s.stops.size():
		if not stands(s.stops[k]):
			return "Choose harbour %d" % (k + 1)
		if s.stops[k].has("market") and game.market.shut(s.stops[k]):
			return game.market.shut(s.stops[k])
	if not s.plans.any(func(p: Dictionary) -> bool: return not p["aboard"].is_empty()):
		return "Nothing to carry yet"
	for p: Dictionary in s.plans:
		for g: String in p["aboard"]:
			if not s.lands(g):
				return "Never unloaded: %s" % game.hud.nice(g).to_lower()
	for g: String in s.stuck:
		if s.stops[s.stuck[g]].has("market"):
			return "%s has enough %s for now" % [stop_name(s, s.stuck[g]), game.hud.nice(g).to_lower()]
		return "No room for %s on %s" % [game.hud.nice(g).to_lower(), stop_name(s, s.stuck[g])]
	if s.forecast().any(func(one: Dictionary) -> bool: return not one["short"].is_empty()):
		return "The hold is too small for all of it"
	return ""


func stop_name(s: Ship, k: int) -> String:
	var b: Dictionary = s.stops[k]
	if not stands(b):
		return "not set"
	if b.has("market"):
		return game.market.name_of(b)
	return world.islands[b["island"]]["name"]


func _berth(s: Ship) -> String:
	var b := harbour_at(s)
	if b.is_empty() and game.market.post_at(s):
		return "At the pier of %s" % game.market.post_at(s)
	return "At anchor" if b.is_empty() else "In harbour on %s" % world.islands[b["island"]]["name"]


func ship_status(s: Ship) -> String:
	if s.remote and not s.is_wild():
		return "Fighting!" if s.fighting else "Under way" if s.path else "At anchor"
	if s.is_enemy():
		return "Fighting!" if s.fighting else "After a trading ship" if s.hunts else "Lurking at sea"
	if s.fighting:
		return "Fighting!"
	if s.escort and ships.has(s.escort):
		return "Escorting a ship"
	if s.goto != Vector2.INF:
		return ("Sailing to the marked spot" if not s.path.is_empty() else _berth(s)) + ("  ·  route paused" if route_ok(s) else "")
	if not route_ok(s):
		return _berth(s)
	if s.wait > 0.0:
		return ("Trading at " if s.stops[s.leg].has("market") else "Loading at ") + stop_name(s, s.leg)
	return "Sailing to " + stop_name(s, s.leg)
