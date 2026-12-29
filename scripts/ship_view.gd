extends Node3D
## What one sees of a ship: its hull, the sail, which is braced round toward the wind and rolled up while the ship lies
## still, oars that row, white water, a helmsman, and on deck what it carries (user, 2026-12-24: "showing for example on
## their model if troops are on board"): every slot of the hold a pile of its good, every squad three of its men with their shields on the rail, a machine
## under a cloth. It looks at its ship itself. Use it with `const ShipView := preload("res://scripts/ship_view.gd")`.

const ShipModels := preload("res://scripts/ship_models.gd")
const Rig := preload("res://scripts/rig.gd")
const BRACE := 0.95     # how far the yard is turned out of its place at most
const LOOK := 0.4       # seconds between two looks at the hold
const DEEP := 0.13      # how much lower a full ship lies
const MEN := 3          # of a squad on deck

var ship: Ship
var dye := Color.WHITE
var _hull := MeshInstance3D.new()
var _sail := MeshInstance3D.new()
var _oars: Array[MeshInstance3D] = []
var _wake := MeshInstance3D.new()
var _deck := Node3D.new()
var _wait := 0.0
var _shown := []
var _under_way := true
var _berth := Vector3.ZERO  # how far beside its place it lies, so that its bow stays clear of a quay


func setup(s: Ship, colour: Color) -> void:
	ship = s
	dye = colour
	var h: Dictionary = ShipModels.KINDS[s.kind]
	_hull.scale = Vector3.ONE * float(h.get("scale", 1.0))
	add_child(_hull)
	if h.has("mast"):
		_sail.position.x = h["mast"][0]
		add_child(_sail)
	if h.has("oars"):
		for side: int in [1, -1]:
			var o := MeshInstance3D.new()
			o.mesh = ShipModels.part(s.kind, "oars%d" % side)
			o.position = Vector3(0, h["rail"] - 0.12, side * (h["beam"] + 0.12))
			add_child(o)
			_oars.append(o)
	_wake.mesh = ShipModels.part(s.kind, "wake")
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wake)
	add_child(_deck)
	if s.kind in ["trade", "warship"]:  # on the others he sits under a roof
		var at: Vector2 = h["helm"]
		var man := Worker.make("walk", absi(hash(s.title)) % 900)
		man.active = false
		man.position = Vector3(at.x, ShipModels.deck_of(s.kind), at.y)
		man.rotation.y = PI / 2
		man.scale = Vector3.ONE * 1.1
		add_child(man)
	paint(colour)
	_process(1.0)


## In another colour: the players may change theirs.
func paint(colour: Color) -> void:
	dye = colour
	if ship.kind == "pirate":
		_hull.mesh = Models.ship("raider" if ship.bare else "pirate")
		return
	_hull.mesh = ShipModels.part(ship.kind, "hull", dye if ship.kind != "junk" else Color.WHITE)
	_set_sail(_under_way)


func _set_sail(open: bool) -> void:
	_under_way = open
	if ShipModels.KINDS[ship.kind].has("mast"):
		_sail.mesh = ShipModels.part(ship.kind, "sail" if open else "furled", dye)
	for o in _oars:
		o.visible = open
	_wake.visible = open


func _process(dt: float) -> void:
	if not is_instance_valid(ship):
		return
	var going := not ship.path.is_empty() and ship.wait <= 0.0 and ship.hp > 0.0
	if going != _under_way:
		_set_sail(going)
		_berth = Vector3.ZERO if going else _beside_pier()
	var deep := Vector3(0, -DEEP * ship.load_share(), 0)  # a loaded ship lies lower in the water
	position = position.lerp(deep if going else deep + _berth, minf(1.0, dt * 1.5))
	_wake.position.y = -position.y
	if going:
		var t := Rig.clock * 3.4 + float(get_instance_id() % 97)
		for k in _oars.size():  # forward through the air, back through the water
			var side := 1.0 if k == 0 else -1.0
			_oars[k].rotation.x = -side * 0.2 * maxf(0.0, sin(t))
			_oars[k].position.x = -0.16 * cos(t)
	# the yard is braced so that the sail stands to the wind, and one sees it from where one looks
	var best := 0.0
	var seen := -1.0
	for k in 9:
		var a := lerpf(-BRACE, BRACE, k / 8.0)
		var v := absf(sin(ship.rotation.y + a)) - absf(a) * 0.12
		if v > seen + 0.001:
			seen = v
			best = a
	_sail.rotation.y = lerp_angle(_sail.rotation.y, best if going else 0.0, minf(1.0, dt * 1.6))
	_wait -= dt
	if _wait <= 0.0:
		_wait = LOOK
		_look()


## Ships are longer than the tile they lie on: beside a harbour's pier they stay a little further out, and off its posts.
func _beside_pier() -> Vector3:
	var game := ship.get_parent()
	if game == null or not "world" in game:
		return Vector3.ZERO
	var here := Tile.from_plane(ship.plane_pos())
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var b: Dictionary = game.world.occupant.get(here + way, {})
		if not b.has("tiles") or b["tiles"].size() != 14 or (here + way) not in [b["tiles"][12], b["tiles"][13]]:
			continue
		var out: Vector2i = b["tiles"][13] - b["tiles"][12]
		if out == way or out == -way:
			continue
		var off := Vector2(out) * (1.5 if here + way == b["tiles"][13] else 3.1) - Vector2(way) * (float(ShipModels.KINDS[ship.kind]["beam"]) - 0.4)
		return Vector3(off.x, 0, off.y).rotated(Vector3.UP, -ship.rotation.y)
	return Vector3.ZERO


## Lays the hold out on deck anew when something came aboard or went ashore.
func _look() -> void:
	var now := aboard(ship)
	if now == _shown:
		return
	_shown = now
	for c in _deck.get_children():
		_deck.remove_child(c)
		c.queue_free()
	var spots: Array = ShipModels.KINDS[ship.kind].get("spots", [])
	var y := ShipModels.deck_of(ship.kind)
	for k in mini(now.size(), spots.size()):
		var at := Vector3(spots[k][0], y, spots[k][1])
		var what: String = now[k]
		if not what.begins_with("squad "):
			_lay(ShipModels.pile(what), at, 0.8 if ship.kind == "gaulos" else 1.0)
			continue
		var kind := what.substr(6)
		if Squad.KINDS.get(kind, {}).has("machine"):
			_lay(ShipModels.covered(), at, 1.0)
			continue
		for i in MEN:
			var m := Worker.soldier(kind, i)
			m.dye(dye.lightened(0.18), Color("e6dfc8"))
			var apart: float = 0.4 if spots.size() < 4 else 0.3
			m.position = at + Vector3((i - 1) * apart, 0.0, 0.12 if i % 2 else -0.08)
			m.rotation.y = 0.45 * (i - 1) + (PI if spots[k][1] < 0.0 else 0.0)  # looking out over the rail
			m.scale = Vector3.ONE * 1.12
			_deck.add_child(m)
		if ship.kind in ["trade", "gaulos"]:  # and their shields along the rail
			_lay(ShipModels.shields(ship.kind, k), Vector3.ZERO, 1.0)


func _lay(mesh: ArrayMesh, at: Vector3, big: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.scale = Vector3.ONE * big
	_deck.add_child(m)


## What a ship has aboard, a name for every slot taken: "squad <kind>", or the good.
static func aboard(s: Ship) -> Array:
	if s.remote:
		return s.told
	var out := []
	for q: Variant in s.troops:
		if is_instance_valid(q):
			out.append("squad " + q.kind)
	for g: String in s.cargo:
		for k in ceili(s.cargo[g] / float(Ship.SLOT) - 0.001):
			out.append(g)
	return out
