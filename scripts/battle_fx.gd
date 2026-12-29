extends Node3D
## What flies about in a battle: blood, dust, sparks, splinters, arrows that stick where they land, bolts and stones; and
## the fallen, who stay lying for a while. Everything that flies is told once where it begins and how, and the graphics card
## does the rest (shaders/battle.gdshader), so it costs nothing afterwards. All times are Rig.clock: a pause stops them.
## Anything may be told ahead of time: the blood of an arrow that is still in the air.
## Use it with `const BattleFx := preload("res://scripts/battle_fx.gd")`: a class_name would only be known after the editor
## has scanned the project, and play.bat starts without it.

const Rig := preload("res://scripts/rig.gd")
const K := preload("res://scripts/grown_kit.gd")
const Sounds := preload("res://scripts/sounds.gd")
const BITS := 900       # so many at once; the oldest make room
const STAINS := 260
const ARROWS := 320
const STONES := 24
const LIE := 50.0       # seconds the fallen and their blood stay
const BODIES := 90      # and how many of them at most
const FAR := Transform3D(Basis(Vector3.ZERO, Vector3(-99999, 0, 0), Vector3.ZERO), Vector3(0, -500, 0))
const BLOOD := [Color("a01812"), Color("7c100e"), Color("c02a1c")]
const DUST := [Color("c8b48c"), Color("b09c74"), Color("dccaa4")]
const SPARK := [Color("fff2b0"), Color("ffcf5a"), Color("ffffff")]
const CHIPS := [Color("a47f52"), Color("82603f"), Color("c49f6a")]
const GRIT := [Color("8b857f"), Color("aaa08c"), Color("6a6670")]

static var blood := true  # Settings: "blood"
static var _here: Node3D = null

var _bits: MultiMesh
var _stains: MultiMesh
var _arrows: MultiMesh
var _stones: MultiMesh
var _next := {}
var _mats: Array[ShaderMaterial] = []
var _bodies: Array = []  # [who lies there, since when]


## The one for the squads under this node, made when it is first needed.
static func of(root: Node) -> Node3D:
	if root == null:
		return null
	if not is_instance_valid(_here) or _here.is_queued_for_deletion() or _here.get_parent() != root:
		_here = new()
		_here._setup()
		root.add_child(_here)
	return _here


## A new game: nobody lies about any more.
static func clear() -> void:
	if is_instance_valid(_here):
		for e: Array in _here._bodies:
			if is_instance_valid(e[0]):
				e[0].queue_free()
		_here.queue_free()
	_here = null


func _setup() -> void:
	name = "BattleFx"
	top_level = true
	var b := Models.Builder.new()
	K.block(b, Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), Vector3.ONE, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE], 1, null, 0.0)
	_bits = _many(b, BITS, 0)
	b = Models.Builder.new()
	for i in 11:  # a pool: no two edges alike
		var p := func(k: int) -> Vector3: return Vector3(sin(k * TAU / 11.0), 0, cos(k * TAU / 11.0)) * (0.72 + 0.28 * K.rnd(k % 11, 5))
		K.piece(b, [Vector3.ZERO, p.call(i), p.call(i + 1)], Color.WHITE, Vector3.UP)
	_stains = _many(b, STAINS, 1)
	b = Models.Builder.new()
	var white := [Color("b8b0a0"), Color("d8d2c4"), Color("e8e4d8"), Color("efece2"), Color("efece2")]
	K.beam(b, Vector3(0, 0, -0.17), Vector3(0, 0, 0.15), 0.024, K.WOOD, 1)
	K.beam(b, Vector3(0, 0, 0.14), Vector3(0, 0, 0.2), 0.034, K.METAL, 2)
	K.beam(b, Vector3(0, 0, -0.19), Vector3(0, 0, -0.11), 0.045, white, 3)
	_arrows = _many(b, ARROWS, 2)
	b = Models.Builder.new()
	K.rock(b, Vector3(0, -0.12, 0), Vector3(0.13, 0.13, 0.13), 72)
	_stones = _many(b, STONES, 3)


func _many(b: Models.Builder, n: int, what: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.verts
	arrays[Mesh.ARRAY_NORMAL] = b.normals
	arrays[Mesh.ARRAY_COLOR] = b.colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, FAR)
		mm.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-4000, -50, -4000), Vector3(8000, 200, 8000))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if what >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/battle.gdshader")
	mat.set_shader_parameter("what", what)
	node.material_override = mat
	_mats.append(mat)
	add_child(node)
	return mm


func _put(mm: MultiMesh, x: Transform3D, col := Color.WHITE) -> void:
	var i: int = _next.get(mm, 0)
	mm.set_instance_transform(i, x)
	mm.set_instance_color(i, col)
	_next[mm] = (i + 1) % mm.instance_count


func _process(_dt: float) -> void:
	for m in _mats:
		m.set_shader_parameter("clock", Rig.clock)
	while _bodies and (Rig.clock - _bodies[0][1] > LIE + 6.0 or not is_instance_valid(_bodies[0][0])):
		var e: Array = _bodies.pop_front()
		if is_instance_valid(e[0]):
			e[0].queue_free()
	for e: Array in _bodies:  # they are lying in the order they fell
		if Rig.clock - e[1] < LIE:
			break
		if not is_instance_valid(e[0]) or e.size() > 2:
			continue
		if e[0] is Worker:
			e[0].sink()
		e.append(true)


## Somebody (or a wreck) stays lying here; the oldest go when there are too many.
func lay(who: Node3D) -> void:
	_bodies.append([who, Rig.clock])
	if _bodies.size() > BODIES:
		var e: Array = _bodies.pop_front()
		if is_instance_valid(e[0]):
			e[0].queue_free()


## `n` bits flying from a place along `way`, spread by `wide`, falling, and lying a while on the ground at `floor_`.
func burst(at: Vector3, way: Vector3, n: int, wide: float, size: float, life: float, cols: Array, floor_: float, when := 0.0, weight := 6.0, grow := 0.0) -> void:
	for i in n:
		var v := way + Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)) * wide
		var s := size * randf_range(0.7, 1.25)
		_put(_bits, Transform3D(Basis(v, Vector3(maxf(when, Rig.clock), life * randf_range(0.7, 1.2), weight), Vector3(floor_, s, s * grow)), at), cols[randi() % cols.size()])


## Blood from a wound at `at`, struck along `way`.
func bleed(at: Vector3, way: Vector2, floor_: float, deadly: bool, when := 0.0) -> void:
	if not blood:
		return
	burst(at, Vector3(way.x * 0.9, 1.1, way.y * 0.9), 11 if deadly else 5, 0.75, 0.045, 2.2 if deadly else 1.4, BLOOD, floor_, when)
	for i in 3 if deadly else 1:  # drops on the ground
		var p := at + Vector3(way.x, 0, way.y) * randf_range(0.1, 0.45) + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
		stain(Vector3(p.x, floor_, p.z), randf_range(0.035, 0.075), 0.1, maxf(when, Rig.clock) + 0.35)


## A pool of blood that spreads to `size` within `over` seconds.
func stain(at: Vector3, size: float, over: float, when: float) -> void:
	if blood:
		_put(_stains, Transform3D(Basis(Vector3(size, over, randf() * TAU), Vector3(when, LIE, 0), Vector3.ZERO), at + Vector3(0, 0.018, 0)), BLOOD[randi() % 2])


func dust(at: Vector3, n := 1, size := 0.09, when := 0.0) -> void:
	burst(at + Vector3(0, 0.05, 0), Vector3(0, 0.35, 0), n, 0.3, size, 0.7, DUST, at.y, when, 0.4, 1.2)


func sparks(at: Vector3, way: Vector2, floor_: float) -> void:
	burst(at, Vector3(way.x, 1.0, way.y), 5, 1.4, 0.032, 0.3, SPARK, floor_, 0.0, 5.0)
	Sounds.at("clash", at)


func splinters(at: Vector3, way: Vector2, floor_: float, n := 5) -> void:
	burst(at, Vector3(-way.x, 1.2, -way.y), n, 0.9, 0.05, 1.6, CHIPS, floor_)
	dust(at - Vector3(0, 0.1, 0), 1)


## An arrow (big: a bolt) from here to there; when it lands. `stays`: whether it stands in the ground afterwards.
func arrow(from: Vector3, to: Vector3, stays: bool, big := 1.0, speed := 11.0) -> float:
	var secs := maxf(from.distance_to(to) / speed, 0.12)
	_put(_arrows, _flight(from, to, secs, from.distance_to(to) * (0.13 if big < 1.5 else 0.03), LIE * 0.5 if stays else 0.0, big))
	Sounds.at("bow" if big < 1.5 else "bolt", from)
	if big > 1.5:
		Sounds.at("whirr", from.lerp(to, 0.5), Rig.clock + 0.1)
	if stays:
		Sounds.at("arrow", to, Rig.clock + secs)
	return Rig.clock + secs


## A stone from the sling; when it lands, with dust and grit, and `chips` if it hits a wall.
func stone(from: Vector3, to: Vector3, floor_: float, chips: bool) -> float:
	var secs := 0.55 + from.distance_to(to) / 12.0
	_put(_stones, _flight(from, to, secs, 1.2 + from.distance_to(to) * 0.16, 0.0 if chips else LIE * 0.5, 1.0))
	var t := Rig.clock + secs
	burst(to, Vector3(0, 2.0, 0), 14, 1.6, 0.075, 2.0, GRIT if not chips else CHIPS + GRIT, floor_, t)
	dust(to, 9, 0.17, t)
	Sounds.at("stone", to, t)
	return t


static func _flight(from: Vector3, to: Vector3, secs: float, high: float, stays: float, size: float) -> Transform3D:
	return Transform3D(Basis(to, Vector3(Rig.clock, secs, high), Vector3(stays, size, randf() * TAU)), from)
