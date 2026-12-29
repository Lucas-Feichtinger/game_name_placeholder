extends RefCounted
## What lies out at sea for whoever comes first (user, 2026-12-24: "I want more neutral objectives on the map", "i like the
## shipwreck, and old lighthouse"; plans/neutral-places.md): old lighthouses that soldiers take and that make their holder's
## ships faster, and shipwrecks whose cargo the first ship to come by takes aboard.
## Where the sites lie is the map maker's business (World.SITES, Archipelago). How they stand is kept in World.places, so it is
## saved with the world: {"sites": name -> {owner, by, bar}, "wrecks": [{id, x, z, good, n, left}], "clock", "next"}. The owners are
## "player" and "rival" as with islands. With two players the host's computer decides and tells the other one how it is.
## Use it with `const Places := preload("res://scripts/places.gd")`.

const Sounds := preload("res://scripts/sounds.gd")
const Net := preload("res://scripts/net.gd")
const Texts := preload("res://scripts/texts.gd")
const Telchines := preload("res://scripts/telchines.gd")
const FROM_COAST := 12.0  # a wreck lies at least so far out from every coast, ...
const FROM_EDGE := 24.0   # ... from the edge of the map ...
const FROM_SHIPS := 45.0  # ... and from every ship and the other wreck
const BASICS := {1: "wood", 2: "poros"}  # what each tier builds with, besides what its people need
const FIRE := Vector3(0, 6.3, -2.5)      # on the plain tower that stands in while there is no model of the lighthouse
const OTHER := {"player": "rival", "rival": "player", "": ""}

signal news(text: String)

static var _rules := World.rules()

var game: Node
var world: World
var economy: Economy
var their_wish := ""     # the good the other player would like to find in a wreck
var tell := Callable()   # over the line, set by Net
var _asked := {}         # [wreck, ship]: what we asked the host for and he has not answered yet
var _heard := false      # the host has told once how things stand
var _told := []
var _shown := {}         # name of a site or number of a wreck -> its node


func _init(g: Node) -> void:
	game = g
	world = g.world
	economy = g.economy


static func rule(key: String, first: Variant) -> Variant:
	return _rules.get_value("places", key, first)


# --- sites ---------------------------------------------------------------------------------

## The outposts of a kind of World.SITES, or all of them.
func sites(kind := "") -> Array:
	return world.posts.filter(func(o: Dictionary) -> bool: return o.has("kind") and kind in ["", o["kind"]])


## How a site stands: whose it is, who is taking it and how far they are (0 to 1).
func state(o: Dictionary) -> Dictionary:
	return world.places.get_or_add("sites", {}).get_or_add(o["name"], {"owner": "", "by": "", "bar": 0.0})


## How much faster the player's ships sail for the lighthouses they hold.
func sail() -> float:
	return float(rule("lighthouse_speed", 1.15)) if sites("lighthouse").any(func(o: Dictionary) -> bool: return state(o)["owner"] == "player") else 1.0


## The sides that have soldiers in the ring round a site.
func inside(o: Dictionary) -> Array:
	var out := {}
	for s: Squad in game.army.squads:
		if s.hp > 0.0 and s.aboard == null and s.plane_pos().distance_to(o["center"]) <= float(rule("lighthouse_ring", 8.0)):
			out[s.side] = true
	return out.keys()


## A second of the fight for a lighthouse: one side alone in the ring takes it. From another player only in war.
func _contest(o: Dictionary, dt: float) -> void:
	var st := state(o)
	var there := inside(o)
	if there.size() > 1:
		return
	var step := dt / maxf(1.0, float(rule("lighthouse_seconds", 60.0)))
	var by: String = there[0] if there else ""
	if by not in ["player", "rival"] or by == st["owner"] or (st["owner"] != "" and not game.conquest.can_fight()):
		st["bar"] = maxf(0.0, st["bar"] - step)
		if st["bar"] <= 0.0:
			st["by"] = ""
		return
	if st["by"] != by:
		st["by"] = by
		st["bar"] = 0.0
		_say_attack(o, st)
	st["bar"] += step
	if st["bar"] >= 0.9999:
		st.merge({"owner": by, "by": "", "bar": 0.0}, true)
		_say_owner(o, st)


func _say_attack(o: Dictionary, st: Dictionary) -> void:
	if st["owner"] == "player" and st["by"] == "rival":
		news.emit("%s is taking your lighthouse %s!" % [world.rival, o["name"]])


func _say_owner(o: Dictionary, st: Dictionary) -> void:
	news.emit("The fire of %s burns again: all your ships sail faster" % o["name"] if st["owner"] == "player" else "%s holds the lighthouse %s now" % [world.rival, o["name"]])


## What the hover cards say of a site: [what it is and gives, who holds it, how to win it].
func about(o: Dictionary) -> Array:
	if o["kind"] == "lair":
		return game.telchines.about()
	var st := state(o)
	var who: String = {"player": "It is yours", "rival": "%s holds it" % world.rival}.get(st["owner"], "Nobody holds it")
	if st["bar"] > 0.0:
		who += ", %s taking it: %d%%" % ["you are" if st["by"] == "player" else world.rival + " is", roundi(st["bar"] * 100.0)]
	var how: String = {"player": "It stays yours without a guard.", "rival": Texts.ui("site_theirs")[1]}.get(st["owner"], Texts.ui("site_free")[1])
	return [Texts.ui("site_lighthouse")[1], who + ".", how]


# --- shipwrecks ----------------------------------------------------------------------------

func wrecks() -> Array:
	return world.places.get_or_add("wrecks", [])


## Wrecks go under and new ones come, once somebody has a ship.
func _drift(dt: float) -> void:
	for w: Dictionary in wrecks().duplicate():
		w["left"] -= dt
		if w["left"] <= 0.0:
			wrecks().erase(w)
			news.emit("The shipwreck has gone under")
	if not game.fleet.ships.any(func(s: Ship) -> bool: return s.remote or not s.is_enemy()):
		return
	var pause := func() -> float: return float(rule("wreck_every", 900.0)) * randf_range(0.75, 1.25)
	if not world.places.has("clock"):
		world.places["clock"] = pause.call()
	world.places["clock"] -= dt
	if world.places["clock"] <= 0.0:
		world.places["clock"] = pause.call()
		if wrecks().size() < int(rule("wreck_most", 2)):
			strand()


## A new wreck somewhere in open sea. Returns it, {} if there was no place.
func strand() -> Dictionary:
	var at := _open_sea()
	if at == Vector2.INF:
		return {}
	var n := int(world.places.get("next", 0))
	world.places["next"] = n + 1
	var most: Array = rule("wreck_goods", [10, 20])
	var w := {"id": n, "x": at.x, "z": at.y, "good": their_wish if their_wish and n % 2 else wish(),  # the players' turn about
		"n": float(randi_range(int(most[0]), int(most[1]))), "left": float(rule("wreck_seconds", 600.0))}
	wrecks().append(w)
	_say_wreck(w)
	return w


func _say_wreck(w: Dictionary) -> void:
	Sounds.ui("map")
	news.emit("A shipwreck drifts out at sea with %d %s: click it on the small map, and send a ship" % [w["n"], Texts.good_name(w["good"]).to_lower()])


func _open_sea() -> Vector2:
	var size := world.plane_size()
	if world.fields.is_empty() or size.x < FROM_EDGE * 2.0 or size.y < FROM_EDGE * 2.0:  # a small test map
		return Vector2.INF
	for k in 400:
		var p := Tile.to_plane(Tile.from_plane(Vector2(randf_range(FROM_EDGE, size.x - FROM_EDGE), randf_range(FROM_EDGE, size.y - FROM_EDGE))))
		if world.field_at("coast", p) <= -FROM_COAST and game.sea.is_free(p) \
				and game.fleet.ships.all(func(s: Ship) -> bool: return s.plane_pos().distance_to(p) > FROM_SHIPS) \
				and wrecks().all(func(w: Dictionary) -> bool: return place_of(w).distance_to(p) > FROM_SHIPS):
			return p
	return Vector2.INF


static func place_of(w: Dictionary) -> Vector2:
	return Vector2(w["x"], w["z"])


## A good the player could do with: one their tiers use already, sooner one they have little of.
func wish() -> String:
	var goods := {}
	for t: int in economy.tiers:
		var side := "east" if t > 10 else "west"
		if t % 10 > economy.reached_in(side) or not range(world.islands.size()).any(func(i: int) -> bool: return world.is_mine(i) and world.region(i) == side):
			continue
		if BASICS.has(t):
			goods[BASICS[t]] = 0.0
		for g: String in economy.tiers[t]["needs"]:
			if not economy.tiers[t]["needs"][g].get("service", false):
				goods[g] = 0.0
	if goods.is_empty():
		return BASICS[1]
	var sum := 0.0
	for g: String in goods:
		for i: int in economy.isles:
			goods[g] += economy.isles[i].stock.get(g, 0.0)
		goods[g] = 1.0 / (goods[g] + 5.0)
		sum += goods[g]
	var pick := randf() * sum
	for g: String in goods:
		pick -= goods[g]
		if pick <= 0.0:
			return g
	return goods.keys()[-1]


## Our ships by a wreck take what they have room for. One on a route leaves alone what its route brings nowhere, or that
## would lie in its hold for good.
func _fetch() -> void:
	for w: Dictionary in wrecks().duplicate():
		for s: Ship in game.fleet.own_ships():
			var room := s.room(w["good"])
			if room < 1.0 or s.hp <= 0.0 or s.plane_pos().distance_to(place_of(w)) > float(rule("wreck_reach", 4.0)) or (game.fleet.on_route(s) and not s.lands(w["good"])):
				continue
			if keeps():
				_aboard(s, w["good"], take(w["id"], room))
			elif tell.is_valid() and not _asked.has([w["id"], s.nid]):
				_asked[[w["id"], s.nid]] = true
				tell.call(["wreck", w["id"], s.nid, room])


## Takes up to so much out of a wreck; one that is empty is gone. Returns how much it was.
func take(id: int, room: float) -> float:
	for w: Dictionary in wrecks():
		if w["id"] == id:
			var n := minf(room, w["n"])
			w["n"] -= n
			if w["n"] < 0.5:
				wrecks().erase(w)
			return n
	return 0.0


func _aboard(s: Ship, good: String, n: float) -> void:
	n = s.load(good, n)
	if n > 0.0:
		news.emit("The %s has taken %d %s from the shipwreck" % [s.title, n, Texts.good_name(good).to_lower()])
		if s == game.fleet.selected_ship:
			game.hud.update_details()


# --- two players ---------------------------------------------------------------------------

## Whether this computer decides: alone, or as the host.
func keeps() -> bool:
	return not is_instance_valid(Net.here) or Net.here.is_host or Net.here.state not in [Net.LOADING, Net.ON, Net.LOST]


## To the host: the other's ship takes a wreck's cargo. The answer goes back to it.
func asked(id: int, ship: int, room: float) -> void:
	var good := ""
	for w: Dictionary in wrecks():
		if w["id"] == id:
			good = w["good"]
	var n := take(id, room)
	if n > 0.0:
		news.emit("%s has taken cargo from the shipwreck" % world.rival)
	tell.call(["cargo", id, ship, good, n])


func answered(id: int, ship: int, good: String, n: float) -> void:
	_asked.erase([id, ship])
	for s: Ship in game.fleet.own_ships():
		if s.nid == ship:
			_aboard(s, good, n)


## To the guest: how the host says it stands, seen from his side.
func hear(their_sites: Dictionary, their_wrecks: Array) -> void:
	for o: Dictionary in sites("lair"):
		if their_sites.has(o["name"]):
			game.telchines.hear(their_sites[o["name"]], _heard)
	for o: Dictionary in sites("lighthouse"):
		var st := state(o)
		var was := st.duplicate()
		var now: Dictionary = their_sites.get(o["name"], {"owner": "", "by": "", "bar": 0.0})
		st.merge({"owner": OTHER[now["owner"]], "by": OTHER[now["by"]], "bar": now["bar"]}, true)
		if _heard and st["owner"] != was["owner"] and st["owner"] != "":
			_say_owner(o, st)
		elif _heard and st["by"] != was["by"]:
			_say_attack(o, st)
	var had := wrecks().map(func(w: Dictionary) -> int: return w["id"])
	if wrecks().any(func(w: Dictionary) -> bool: return w["left"] < 5.0 and their_wrecks.all(func(n: Dictionary) -> bool: return n["id"] != w["id"])):
		news.emit("The shipwreck has gone under")
	world.places["wrecks"] = their_wrecks
	if _heard:
		for w: Dictionary in their_wrecks:
			if w["id"] not in had:
				_say_wreck(w)
	_heard = true
	show()


func forget() -> void:
	tell = Callable()
	their_wish = ""
	_asked = {}
	_heard = false
	_told = []


# --- each second, and what is seen ---------------------------------------------------------------

func tick(dt := 1.0) -> void:
	if keeps():
		for o: Dictionary in sites("lighthouse"):
			_contest(o, dt)
		_drift(dt)
	else:
		for w: Dictionary in wrecks():
			w["left"] = maxf(0.0, w["left"] - dt)
	_fetch()
	if keeps() and tell.is_valid():
		var now := [{}, wrecks()]
		var same_sites := {}  # without what only runs down, which he counts himself
		for o: Dictionary in sites():
			now[0][o["name"]] = game.telchines.says() if o["kind"] == "lair" else state(o)
			same_sites[o["name"]] = now[0][o["name"]].duplicate()
			same_sites[o["name"]].erase("back")
		var same := [same_sites, wrecks().map(func(w: Dictionary) -> Array: return [w["id"], w["n"]])]
		if same != _told:
			_told = same.duplicate(true)
			tell.call(["places", now[0], now[1]])
	show()


## Puts everything into the picture as it stands: after each second and after loading.
func show() -> void:
	var there := {}
	for o: Dictionary in sites():
		there[o["name"]] = true
		if not _shown.has(o["name"]):
			_shown[o["name"]] = _site_node(o)
			game.building_root.add_child(_shown[o["name"]])
		var lit: bool = game.telchines.alive() if o["kind"] == "lair" else state(o)["owner"] != ""
		for part: Node in _shown[o["name"]].get_children():
			if part is Smoke:
				part.burn(lit)
			elif part.name == "Flame":
				part.visible = lit
			elif part.name == "Gate":
				part.visible = game.telchines.stands()
			elif part.name == "Breach":
				part.visible = not game.telchines.stands()
			elif part.name == "Loot":
				_lay_out(part, game.telchines.state()["loot"].keys())
	for w: Dictionary in wrecks():
		there[w["id"]] = true
		if not _shown.has(w["id"]):
			_shown[w["id"]] = _wreck_node(w)
			game.building_root.add_child(_shown[w["id"]])
		_shown[w["id"]].position = Vector3(w["x"], 0.0, w["z"])
	for key: Variant in _shown.keys():
		if not there.has(key):
			_shown[key].queue_free()
			_shown.erase(key)


## Where the model of a site stands: a little over the ground, as Kythera's does.
static func _stand(o: Dictionary) -> Vector3:
	return Vector3(o["center"].x, o["high"] + 0.13, o["center"].y)


## Where the fire of a site burns, in the world.
func fire_at(o: Dictionary) -> Vector3:
	return _stand(o) + (World.post_model(o).get("FIRE", FIRE) as Vector3)


## Just over the goods on its beach, in the world: where their signs belong.
func loot_at(o: Dictionary) -> Vector3:
	var at := _beach(o)
	return Vector3(o["center"].x + at.x + 0.45, TerrainChunk.height_at(world, o["center"] + at) + 1.0, o["center"].y + at.y - 0.4)


## Where the first pile lies, from the middle of the rock: outside the gate, where one sees it.
static func _beach(o: Dictionary) -> Vector2:
	var at: Vector3 = World.post_model(o)["LOOT"]
	return Vector2(at.x, at.z + 2.8)


## The goods on the beach of the lair, a pile of each. Laid anew when others lie there.
func _lay_out(beach: Node3D, goods: Array) -> void:
	if beach.get_meta("goods", []) == goods:
		return
	beach.set_meta("goods", goods.duplicate())
	for c in beach.get_children():
		c.queue_free()
	for k in goods.size():
		var pile := MeshInstance3D.new()
		pile.mesh = Net.ShipView.ShipModels.pile(goods[k])
		pile.position = Vector3((k % 4 - 1.0) * 0.95, 0.0, 0.85 * (k / 4))
		pile.rotation.y = 0.5 * (k % 3) - 0.4
		beach.add_child(pile)


## A site as it stands on its rock, with a flame that is lit while somebody holds it. One without a model stays bare, but
## for a plain tower where a lighthouse belongs.
func _site_node(o: Dictionary) -> Node3D:
	var node := Node3D.new()
	node.name = o["name"]
	node.position = _stand(o)
	var model := MeshInstance3D.new()
	if World.post_model(o):
		model.mesh = Models.building(o["model"])["mesh"]
	elif o["kind"] == "lighthouse":
		var tower := CylinderMesh.new()
		tower.top_radius = 1.3
		tower.bottom_radius = 2.2
		tower.height = FIRE.y
		tower.radial_segments = 8
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color("aca595")
		tower.material = stone
		model.mesh = tower
		model.position = Vector3(FIRE.x, FIRE.y * 0.5, FIRE.z)
	node.add_child(model)
	var known := World.post_model(o)
	if o["kind"] == "lighthouse" or known.has("FIRE"):
		var at: Vector3 = fire_at(o) - node.position
		var green: bool = o["kind"] == "lair"
		for k in 2:
			node.add_child(Smoke.over([at + Vector3(0.12 * k, 0.15, 0.0), "verdigris" if green else "wood"], k))
		var flame := Node3D.new()
		flame.name = "Flame"
		flame.position = at
		for one: Array in [[0.36, 0.95, Color("2f9a5c")], [0.22, 0.62, Color("b4f08a")]] if green else [[0.42, 1.1, Color("f07a2a")], [0.26, 0.75, Color("ffd25e")]]:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = one[0]
			cone.height = one[1]
			cone.radial_segments = 6
			var hot := StandardMaterial3D.new()
			hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hot.albedo_color = one[2]
			cone.material = hot
			var tongue := MeshInstance3D.new()
			tongue.mesh = cone
			tongue.position = Vector3(0.0, one[1] * 0.5, 0.42 - one[0])
			tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flame.add_child(tongue)
		node.add_child(flame)
	if known.has("LOOT"):
		for broken: bool in [false, true]:
			var gate := MeshInstance3D.new()
			gate.name = "Breach" if broken else "Gate"
			gate.mesh = Telchines.gate_mesh(broken)
			node.add_child(gate)
		var beach := Node3D.new()
		beach.name = "Loot"
		var at := _beach(o)
		beach.position = Vector3(at.x, TerrainChunk.height_at(world, o["center"] + at) - node.position.y, at.y)
		node.add_child(beach)
	return node


## A trading ship on its side, half under water, that the swell rocks.
func _wreck_node(w: Dictionary) -> Node3D:
	var node := Node3D.new()
	node.rotation.y = fposmod(int(w["id"]) * 2.4, TAU)
	var hull := MeshInstance3D.new()
	hull.mesh = Models.ship("wreck")
	hull.scale = Vector3.ONE * 1.3
	node.add_child(hull)
	node.ready.connect(func() -> void:
		var swell := hull.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		swell.tween_property(hull, "rotation:z", 0.05, 2.6)
		swell.tween_property(hull, "rotation:z", -0.05, 2.6))
	return node
