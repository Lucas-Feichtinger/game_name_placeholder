class_name Worker
extends Node3D
## A small Greek figure next to a building, animated by the kind of work it does: a belted chiton, a head with
## hair (a beard or a bun on some), two arms that swing at the shoulder and two legs in sandals that swing at
## the hip. The right hand holds the tool or load.
## Kinds: chop, hammer, dig, harvest, stir, carry, pray, wave, write, exercise, sweep;
## walk and haul (a carrier on its way, empty or with a load) are moved by the game.

const SKIN := [Color("d9a47a"), Color("c48a5e"), Color("e0b088")]
const TUNICS := [Color("e8e0c8"), Color("b5532f"), Color("5f7fa8"), Color("6d8a3a"), Color("c9a03a")]
const HAIR := [Color("3a2a1e"), Color("1e1a18"), Color("6a4a2a"), Color("8a8478")]
const SANDAL := Color("6b4a2b")
const TOOLS := {
	"chop": ["axe", Color("8d8a82")], "hammer": ["hammer", Color("5a5a5a")], "dig": ["pick", Color("8d8a82")],
	"harvest": ["sickle", Color("c9c3b5")], "stir": ["pole", Models.WOOD], "carry": ["crate", Models.WOOD], "haul": ["sack", Color("d8c79a")],
	"write": ["scroll", Color("e9d9b0")], "sweep": ["pole", Color("c9a86a")],
}
const HIP := 0.22       # hip height: the legs hang from here, the upper body bends here
const SHOULDER := 0.19  # shoulder height above the hip
const ARM := 0.18       # shoulder to hand
const P := PixelArt.Surf.PLAIN
const BESIDE := 3.0     # how far outside the picture a figure still moves: its shadow may fall into it

static var _meshes := {}  # look key -> Mesh, so a town of figures shares a few meshes
static var _sides: Array[Plane] = []  # the four sides of the picture, looked up once a frame for all figures
static var _sides_at := -1            # the frame they were looked up in

var kind := "carry"
var active := true:
	set(v):
		if v != active:
			active = v
			set_process(true)  # an idle figure sleeps, see _process
var _t := randf() * 10.0
var _body := Node3D.new()  # the whole figure: bobs and jumps
var _hip := Node3D.new()   # the upper body, pivots at the hip (bending)
var _arm := Node3D.new()   # right arm with the tool, pivots at the shoulder
var _arm2 := Node3D.new()  # left arm
var _legs: Array[Node3D] = []
var _home := Vector3.ZERO


static func make(kind_: String, look: int) -> Worker:
	var w := Worker.new()
	w.kind = kind_
	look = absi(look)
	var tunic: Color = TUNICS[look % TUNICS.size()]
	var skin: Color = SKIN[(look / 5) % SKIN.size()]
	var hair: Color = HAIR[(look / 7) % HAIR.size()]
	var style := (look / 11) % 3  # 0 short hair, 1 beard, 2 bun and a long chiton
	var cloak: Color = TUNICS[(look / 3 + 2) % TUNICS.size()].darkened(0.1) if (look / 13) % 3 == 0 else Color(0, 0, 0, 0)
	w._assemble(skin, tunic, hair, style, cloak)
	return w


## A soldier of a squad kind (hoplites, archers, raiders, guards); i varies the face and the shield emblem.
## Hoplites: red chiton, a bronze Corinthian helmet with a horsehair crest, bronze greaves, a round aspis on the
## left arm and a long spear. Archers: an ochre or green tunic, a pointed cap, a bow and a quiver on the back.
## Pirates: dark tunics, headscarves, a curved kopis and a small wicker shield.
static func soldier(kind_: String, i: int) -> Worker:
	var w := Worker.new()
	w.kind = "stand"
	w.active = false
	var skin: Color = SKIN[(i * 7 + 1) % SKIN.size()]
	var hair: Color = HAIR[(i * 3) % 3]
	var gear := kind_
	match kind_:
		"hoplites":
			w._assemble(skin, Color("9a2e24"), hair, 1 if i % 3 == 0 else 0, Color(0, 0, 0, 0))
		"archers":
			w._assemble(skin, [Color("c9a03a"), Color("6d8a3a")][i % 2], hair, i % 2, Color(0, 0, 0, 0))
		"warriors", "crossbowcart", "trebuchet":  # the Jade isles: a topknot in a red band, hide armour; crews carry nothing
			gear = "warriors" if kind_ == "warriors" else "crew"
			w._assemble(skin, [Color("4a6a5c"), Color("7a4038"), Color("5a5648")][i % 3], Color("1e1a18"), 1 if i % 4 == 0 else 0, Color(0, 0, 0, 0))
		_:
			gear = "pirate"
			w._assemble(skin, [Color("3a3438"), Color("5a2a24"), Color("2e3a44")][i % 3], hair, 1, Color(0, 0, 0, 0))
	var key := "gear_%s_%d" % [gear, i % 4]
	w._hip.add_child(_mesh(_cached(key + "_head", _build_headgear.bind(gear, i % 4))))
	if gear != "crew":
		w._arm.add_child(_mesh(_cached(gear + "_weapon", _build_weapon.bind(gear))))
	if gear not in ["warriors", "crew"]:
		w._arm2.add_child(_mesh(_cached(key + "_off", _build_offhand.bind(gear, i % 4))))
	if gear == "hoplites":
		for leg in w._legs:
			leg.add_child(_mesh(_cached("greave", func(b: Models.Builder) -> void:
				b.cyl(0.026, 0.1, Vector3(0, -HIP + 0.03, 0.003), Color("b08a3a"), 0.024, 8, P))))
	w.set_meta("gear", gear)
	return w


const BRONZE := Color("b98d3e")


## Helmet and crest, cap, or headscarf, in the hip's frame over the head.
static func _build_headgear(b: Models.Builder, gear: String, v: int) -> void:
	var head := Vector3(0, SHOULDER + 0.085, 0)
	match gear:
		"hoplites":  # a Corinthian helmet: a bronze bowl down over the cheeks, a dark eye slit, a crest front to back
			b.ball(0.07, head + Vector3(0, 0.012, -0.004), BRONZE, 1.15, 12, P)
			b.box(Vector3(0.09, 0.016, 0.02), head + Vector3(0, 0.008, 0.062), Color("2a1e18"), 0.0, P)
			b.box(Vector3(0.016, 0.05, 0.02), head + Vector3(0, -0.02, 0.064), BRONZE.darkened(0.15), 0.0, P)  # the nose guard
			var crest: Color = [Color("b8302a"), Color("1e1a18"), Color("b8302a"), Color("e8e0c8")][v]
			b.box(Vector3(0.024, 0.06, 0.15), head + Vector3(0, 0.1, -0.02), crest, 0.0, P)
			b.box(Vector3(0.02, 0.02, 0.06), head + Vector3(0, 0.065, -0.11), crest.darkened(0.15), 0.0, P)  # the tail down the back
		"archers":  # a soft pointed cap
			b.ball(0.064, head + Vector3(0, 0.025, -0.01), Color("7a4a2a"), 0.8, 10, P)
			b.cyl(0.04, 0.07, head + Vector3(0, 0.06, -0.02), Color("7a4a2a"), 0.0, 8, P)
			b.box(Vector3(0.05, 0.16, 0.05), Vector3(-0.03, SHOULDER - 0.04, -0.07), Color("6a4a2e"), 0.0, P)  # the quiver
			for k in 3:
				b.box(Vector3(0.008, 0.05, 0.008), Vector3(-0.045 + k * 0.015, SHOULDER + 0.06, -0.07), Color("e8e0c8"), 0.0, P)
		"warriors", "crew":
			b.ball(0.028, head + Vector3(0, 0.085, -0.02), Color("1e1a18"), 1.2, 8, P)
			b.cyl(0.064, 0.016, head + Vector3(0, 0.028, -0.004), Color("a8322a"), -1.0, 10, P)
			if gear == "warriors":  # rows of hide plates over the robe
				for k in 3:
					b.cyl(0.075 - k * 0.003, 0.034, Vector3(0, 0.05 + k * 0.042, 0), Color("6a4030").lightened(0.08 * (k % 2)), -1.0, 10, P)
		"pirate":  # a knotted headscarf
			var scarf: Color = [Color("a8322a"), Color("1e1a18"), Color("c9a03a"), Color("3a5a8a")][v]
			b.ball(0.064, head + Vector3(0, 0.022, -0.01), scarf, 0.75, 10, P)
			b.box(Vector3(0.02, 0.05, 0.02), head + Vector3(0.03, -0.01, -0.07), scarf.darkened(0.2), 0.0, P)


## What the right hand holds: a spear, an arrow, or a curved kopis.
static func _build_weapon(b: Models.Builder, gear: String) -> void:
	var h := -ARM
	match gear:
		"hoplites":  # held at the balance: the shaft runs down behind the hand and well up in front of it
			b.box(Vector3(0.016, 0.82, 0.016), Vector3(0, h + 0.18, 0.025), Models.WOOD, 0.0, P)
			b.box(Vector3(0.024, 0.07, 0.01), Vector3(0, h + 0.62, 0.025), Color("d8d2c4"), 0.0, P)  # the iron point
			b.box(Vector3(0.018, 0.04, 0.018), Vector3(0, h - 0.24, 0.025), BRONZE, 0.0, P)  # the butt spike
		"archers":
			b.box(Vector3(0.008, 0.2, 0.008), Vector3(0, h + 0.02, 0.03), Color("c9a86a"), 0.0, P)
		"warriors":  # the ji: a spear point and a cross blade on one long shaft
			b.box(Vector3(0.016, 0.8, 0.016), Vector3(0, h + 0.17, 0.025), Models.WOOD, 0.0, P)
			b.box(Vector3(0.022, 0.09, 0.01), Vector3(0, h + 0.61, 0.025), Color("cfcabc"), 0.0, P)
			b.box(Vector3(0.012, 0.026, 0.12), Vector3(0, h + 0.53, 0.075), Color("cfcabc"), 0.0, P)
		"pirate":
			b.box(Vector3(0.018, 0.05, 0.018), Vector3(0, h - 0.01, 0.01), Color("4f3724"), 0.0, P)
			b.slab(Vector3(0.014, 0.2, 0.04), Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, h + 0.1, 0.035)), Color("c9c3b5"), P)


## What the left arm carries: the round aspis, a bow, or a wicker shield.
static func _build_offhand(b: Models.Builder, gear: String, v: int) -> void:
	var h := -ARM * 0.6
	match gear:
		"hoplites":  # a big round shield: bronze rim, a painted face and an emblem
			var face: Color = [Color("e8e0c8"), Color("b8302a"), Color("1e1a18"), BRONZE][v]
			var mark: Color = [Color("1e1a18"), Color("e8e0c8"), Color("c9a03a"), Color("9a2e24")][v]
			var f := Basis(Vector3.RIGHT, PI / 2)
			b.add(_disc(0.15, 0.03), Transform3D(f, Vector3(-0.03, h, 0.07)), BRONZE, P)
			b.add(_disc(0.125, 0.034), Transform3D(f, Vector3(-0.03, h, 0.072)), face, P)
			b.add(_disc(0.045, 0.038), Transform3D(f, Vector3(-0.03, h, 0.074)), mark, P)
		"archers":  # the bow: a curved stave in the left hand, the string straight
			for k in 7:
				var a := (k - 3) / 3.0
				b.box(Vector3(0.012, 0.06, 0.014), Vector3(0, -ARM + a * 0.17, 0.03 + (1.0 - a * a) * 0.05), Color("7a5232"), 0.0, P)
			b.box(Vector3(0.004, 0.36, 0.004), Vector3(0, -ARM, 0.03), Color("e8e0c8"), 0.0, P)
		"pirate":
			var f := Basis(Vector3.RIGHT, PI / 2)
			b.add(_disc(0.085, 0.025), Transform3D(f, Vector3(-0.03, h, 0.06)), Color("a8864e"), P)
			b.add(_disc(0.03, 0.03), Transform3D(f, Vector3(-0.03, h, 0.062)), Color("6a6258"), P)


static func _disc(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 14
	m.rings = 1
	return m


## A soldier struck down: he lies on his back where he fell.
func fall() -> void:
	kind = "fallen"
	active = true


func _assemble(skin: Color, tunic: Color, hair: Color, style: int, cloak: Color) -> void:
	var w := self
	var kind_ := kind
	w.add_child(w._body)
	for side in [-1, 1]:  # legs hang from the hip
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.032, HIP, 0)
		leg.add_child(_mesh(_cached("leg" + skin.to_html(), _build_leg.bind(skin))))
		w._body.add_child(leg)
		w._legs.append(leg)
	w._hip.position = Vector3(0, HIP, 0)
	w._body.add_child(w._hip)
	var key := "torso%s%s%s%d%s" % [tunic.to_html(), skin.to_html(), hair.to_html(), style, cloak.to_html()]
	w._hip.add_child(_mesh(_cached(key, _build_torso.bind(tunic, skin, hair, style, cloak))))
	if TOOLS.get(kind_, [""])[0] == "sack":
		w._hip.add_child(_mesh(_cached("sack", _build_sack.bind(TOOLS[kind_][1]))))
	for side in [-1, 1]:  # the right arm holds the tool
		var arm: Node3D = w._arm if side == 1 else w._arm2
		arm.position = Vector3(side * 0.085, SHOULDER - 0.02, 0)
		var tool: Array = TOOLS.get(kind_, []) if side == 1 and TOOLS.get(kind_, [""])[0] != "sack" else []
		arm.add_child(_mesh(_cached("arm%s%s%s" % [tunic.to_html(), skin.to_html(), tool], _build_arm.bind(tunic, skin, tool))))
		w._hip.add_child(arm)


## A leg in its hip's frame: a slim bare leg and a sandal.
static func _build_leg(b: Models.Builder, skin: Color) -> void:
	b.cyl(0.02, HIP - 0.02, Vector3(0, -HIP + 0.015, 0), skin, 0.024, 8, P)
	b.box(Vector3(0.04, 0.018, 0.07), Vector3(0, -HIP, 0.01), SANDAL, 0.0, P)


## The upper body in the hip's frame: a chiton (flared skirt to the knee, or the ankle with a bun), a waist and
## belt, a body broadening to the shoulders, a cloak over one shoulder on some, the neck, and a head with its face
## showing: eyes, a nose, and the hair as a cap over the top and back, a beard under the chin, or a bun.
static func _build_torso(b: Models.Builder, tunic: Color, skin: Color, hair: Color, style: int, cloak: Color) -> void:
	var hem := -0.15 if style == 2 else -0.09
	b.cyl(0.078, -hem + 0.02, Vector3(0, hem, 0), tunic.darkened(0.05), 0.058, 10, P)  # the skirt, flared
	b.cyl(0.058, SHOULDER - 0.03, Vector3(0, 0.02, 0), tunic, 0.07, 10, P)  # the body
	b.ball(0.07, Vector3(0, SHOULDER - 0.02, 0), tunic, 0.45, 10, P)  # round shoulders
	b.cyl(0.061, 0.018, Vector3(0, 0.03, 0), Color("6a4a2e"), -1.0, 10, P)  # belt
	if cloak.a > 0.0:  # a himation over the left shoulder and across the body
		b.slab(Vector3(0.05, 0.24, 0.15), Transform3D(Basis(Vector3.BACK, -0.55), Vector3(-0.02, 0.09, 0.0)), cloak, P)
		b.ball(0.045, Vector3(-0.055, SHOULDER - 0.015, 0), cloak, 0.7, 8, P)
	b.cyl(0.02, 0.04, Vector3(0, SHOULDER - 0.005, 0), skin, -1.0, 8, P)  # neck
	var head := Vector3(0, SHOULDER + 0.085, 0)
	b.ball(0.058, head, skin, 1.08, 12, P)
	for x in [-0.021, 0.021]:  # eyes
		b.box(Vector3(0.011, 0.011, 0.006), head + Vector3(x, 0.006, 0.054), Color("2a1e18"), 0.0, P)
	b.box(Vector3(0.012, 0.018, 0.012), head + Vector3(0, -0.012, 0.057), skin.darkened(0.12), 0.0, P)  # nose
	if hair.a == 0.0:  # a shaven head
		return
	b.ball(0.062, head + Vector3(0, 0.024, -0.02), hair, 0.72, 12, P)  # hair: a cap over the top and back
	b.ball(0.05, head + Vector3(0, -0.005, -0.03), hair, 1.0, 10, P)
	match style:
		1:  # a beard under the chin and along the jaw
			b.ball(0.04, head + Vector3(0, -0.04, 0.022), hair, 0.85, 10, P)
		2:  # a bun at the back and a headband
			b.ball(0.03, head + Vector3(0, 0.02, -0.065), hair, 1.0, 8, P)
			b.cyl(0.061, 0.012, head + Vector3(0, 0.025, -0.006), tunic.darkened(0.3), -1.0, 12, P)


## An arm in its shoulder's frame: a short sleeve, a slim bare forearm, a hand at the wrist, and the tool if any.
static func _build_arm(b: Models.Builder, tunic: Color, skin: Color, tool: Array) -> void:
	b.cyl(0.026, 0.07, Vector3(0, -0.07, 0), tunic, 0.03, 8, P)
	b.cyl(0.016, ARM - 0.07, Vector3(0, -ARM + 0.01, 0), skin, 0.02, 8, P)
	b.ball(0.021, Vector3(0, -ARM, 0.004), skin, 1.0, 8, P)
	if tool.is_empty():
		return
	var c: Color = tool[1]
	var h := -ARM  # the hand
	match tool[0]:
		"axe", "pick", "hammer":
			b.box(Vector3(0.022, 0.34, 0.022), Vector3(0, h - 0.08, 0.03), Models.WOOD, 0.0, P)
			b.box(Vector3(0.035, 0.065, 0.14 if tool[0] == "pick" else 0.085), Vector3(0, h + 0.22, 0.045), c, 0.0, P)
		"sickle":
			b.box(Vector3(0.02, 0.06, 0.02), Vector3(0, h - 0.04, 0.01), Models.WOOD, 0.0, P)
			b.box(Vector3(0.016, 0.04, 0.16), Vector3(0, h - 0.06, 0.09), c, 0.0, P)
		"pole":
			b.box(Vector3(0.022, 0.58, 0.022), Vector3(0, h - 0.24, 0.03), c, 0.0, P)
		"crate":
			b.box(Vector3(0.17, 0.13, 0.14), Vector3(0, h - 0.07, 0.09), c, 0.0, P)
		"scroll":
			b.box(Vector3(0.1, 0.032, 0.032), Vector3(0, h - 0.02, 0.04), c, 0.0, P)


## A full sack carried on the right shoulder (in the hip's frame), steadied by the raised hand.
static func _build_sack(b: Models.Builder, c: Color) -> void:
	b.ball(0.085, Vector3(0.07, SHOULDER + 0.06, -0.02), c, 0.75, 10, P)
	b.box(Vector3(0.03, 0.03, 0.03), Vector3(0.07, SHOULDER + 0.11, -0.02), c.darkened(0.2), 0.0, P)


static func _cached(key: String, build: Callable) -> Mesh:
	if not _meshes.has(key):
		var b := Models.Builder.new()
		build.call(b)
		_meshes[key] = b.commit()
	return _meshes[key]


static func _mesh(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.visibility_range_end = 200.0  # far away the figures are too small to see
	return mi


func _ready() -> void:
	_home = position


## Legs and the free arm in a walking stride at phase p; s is the swing.
func _stride(p: float, s := 0.55) -> void:
	_legs[0].rotation.x = sin(p) * s
	_legs[1].rotation.x = -sin(p) * s
	_arm2.rotation = Vector3(-sin(p) * s * 0.7, 0, -0.06)
	_body.position.y = absf(cos(p)) * 0.025
	_hip.rotation.y = sin(p) * 0.08  # a little sway


## Whether the figure is in the picture, or close enough beside it. Without a camera (tests) it always is.
func _in_picture() -> bool:
	if _sides_at != Engine.get_process_frames():
		_sides_at = Engine.get_process_frames()
		var cam := get_viewport().get_camera_3d()
		_sides.assign(cam.get_frustum().slice(2) if cam else [])  # without the near and the far plane
	var at := global_position
	for side in _sides:
		if side.distance_to(at) > BESIDE:
			return false
	return true


func _process(dt: float) -> void:
	if active:
		if not visible:
			return
		if CameraRig.away > 200.0:  # meshes already hidden past this
			return
		_t += dt
		if not _in_picture():
			return
	else:
		set_process(false)  # it takes its idle pose once, seen or not, and sleeps until there is work again
	var t := _t
	_body.rotation = Vector3.ZERO
	_body.position = Vector3.ZERO
	_hip.rotation = Vector3.ZERO
	for leg in _legs:
		leg.rotation = Vector3.ZERO
	_arm2.rotation = Vector3(0, 0, -0.06)
	if not active:
		_arm.rotation = Vector3(0, 0, 0.06)
		if kind in ["carry", "sweep"]:  # a pacer stops at its spot, facing out, not frozen mid-stride
			position = _home
			rotation.y = 0.0
		return
	match kind:
		"chop", "hammer":
			var s := 5.0 if kind == "chop" else 7.0
			_arm.rotation = Vector3(-1.2 - sin(t * s) * 1.2, 0, 0)
			_arm2.rotation = Vector3(-0.6 - sin(t * s) * 0.4, 0, 0)  # both hands on the haft
			_legs[0].rotation.x = -0.2  # feet apart
			_legs[1].rotation.x = 0.2
		"dig":
			_hip.rotation.x = 0.3 + sin(t * 3.0) * 0.15
			_arm.rotation = Vector3(-0.8 - sin(t * 3.0) * 0.9, 0, 0)
			_arm2.rotation = Vector3(-0.6 - sin(t * 3.0) * 0.6, 0, 0)
			_legs[0].rotation.x = -0.25
			_legs[1].rotation.x = 0.15
		"harvest":
			_hip.rotation.x = 0.55
			_arm.rotation = Vector3(-0.3, sin(t * 2.5) * 0.9, 0)
			_arm2.rotation = Vector3(-0.5, 0, -0.2)
			_legs[0].rotation.x = -0.3
		"stir":
			_arm.rotation = Vector3(-0.9 + sin(t * 2.0) * 0.2, 0, cos(t * 2.0) * 0.4)
			_arm2.rotation = Vector3(-0.8 + sin(t * 2.0) * 0.2, 0, -cos(t * 2.0) * 0.3)
		"carry", "sweep":  # pacing to and fro in front of the building
			var x := sin(t * 0.8) * 0.5
			position = _home + Vector3(x, 0, 0)  # in the building's frame, so it follows its rotation
			rotation.y = PI / 2 if cos(t * 0.8) > 0.0 else -PI / 2  # facing the way it walks
			_stride(t * 6.0, 0.45)
			_arm.rotation = Vector3(-0.5, 0, 0) if kind == "carry" else Vector3(-0.4 + sin(t * 6.0) * 0.4, 0, 0)
			if kind == "carry":
				_arm2.rotation = Vector3(-0.5, 0, 0)  # both hands under the crate
		"walk", "haul":
			_stride(t * 9.0)
			_arm.rotation = Vector3(sin(t * 9.0) * 0.45, 0, 0.08) if kind == "walk" else Vector3(-2.7, 0, 0.35)  # a hand up to the sack
		"pray":
			_arm.rotation = Vector3(-2.6 + sin(t) * 0.2, 0, 0.3)
			_arm2.rotation = Vector3(-2.6 + sin(t) * 0.2, 0, -0.3)
		"wave":
			_arm.rotation = Vector3(0, 0, 2.4 + sin(t * 4.0) * 0.4)
		"write":
			_hip.rotation.x = 0.25
			_arm.rotation = Vector3(-0.9, sin(t * 6.0) * 0.15, 0)
			_arm2.rotation = Vector3(-0.7, 0, 0)
		"march":  # in step, the spear upright or the bow carried
			_stride(t * 8.0, 0.5)
			_arm.rotation = Vector3(-0.25, 0, 0.08)
			if get_meta("gear", "") == "hoplites":
				_arm2.rotation = Vector3(-0.55, 0, -0.12)  # the shield stays up in front
		"thrust":  # spear overhand, or the kopis, jabbing forward; the shield up
			var jab := sin(t * 6.0 + position.x * 9.0)
			_arm.rotation = Vector3(-1.6 + jab * 0.35, 0, 0.1) if get_meta("gear", "") in ["hoplites", "warriors"] else Vector3(-1.3 - jab * 1.0, 0, 0.15)
			_arm2.rotation = Vector3(-0.8, 0, -0.15)
			_hip.rotation.x = 0.12 + jab * 0.05
			_legs[0].rotation.x = -0.35  # braced, one foot forward
			_legs[1].rotation.x = 0.25
		"shoot":  # bow arm out to the front, the right hand drawing back and loosing
			var draw := fmod(t + position.x * 3.0, 1.4) / 1.4
			_arm2.rotation = Vector3(-1.55, 0, -0.1)
			_arm.rotation = Vector3(-1.5 + draw * 0.3, 0, 0.5 - draw * 0.4)
			_legs[0].rotation.x = -0.25
			_legs[1].rotation.x = 0.2
		"fallen":
			_body.rotation.x = -1.5
			_body.position = Vector3(0, 0.05, -0.2)
			_arm.rotation = Vector3(-2.8, 0, 0.3)
		"exercise":
			_body.position.y = absf(sin(t * 4.0)) * 0.25
			_arm.rotation = Vector3(0, 0, 1.5 + sin(t * 8.0) * 1.0)
			_arm2.rotation = Vector3(0, 0, -1.5 - sin(t * 8.0) * 1.0)
			_legs[0].rotation.z = -absf(sin(t * 4.0)) * 0.3
			_legs[1].rotation.z = absf(sin(t * 4.0)) * 0.3
