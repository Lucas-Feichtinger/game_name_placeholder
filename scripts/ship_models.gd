extends RefCounted
## The ships (user, 2026-12-24: "i want ships to get new models, they should be nicely detailed ... bigger so they are
## easily visible"): hulls, sails open and furled, oars, wakes, and what lies on deck. Bow to +x, the water at y 0. Built
## from the pieces of the buildings. ship_view.gd puts them together and moves them.
## Use it with `const ShipModels := preload("res://scripts/ship_models.gd")`.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const T := preload("res://scripts/grown_things.gd")
const E := preload("res://scripts/grown_east.gd")
const Grown := preload("res://scripts/grown_ships.gd")
const Surf := PixelArt.Surf
const CELLS := 16
const STRAKES := 6

const PINE := [Color("4a3026"), Color("684430"), Color("875a3c"), Color("a3724c"), Color("bb8a60")]
const TAR := [Color("231e22"), Color("302a2c"), Color("3e3636"), Color("4e4442"), Color("5e5450")]
const CREAM := [Color("a0906f"), Color("c4b48e"), Color("dccca4"), Color("e6d8b4"), Color("ebe0c2")]
const FOAM := Color("d4e8e8")

## half: half its length, beam: half its width, keel: how deep, rail: how high amidships, bow and stern: how much higher the
## ends are; paint: the strakes from the keel up; deck: how far under the rail; mast: [x, height], yard: [half its width,
## height of the sail]; spots: where the slots of the hold stand on deck [x, z]; helm: where the helmsman stands; oars:
## [how many on a side, first x, last x]; ring: how wide the ring round it is when picked.
const KINDS := {
	"trade": {"half": 3.0, "beam": 0.56, "keel": -0.34, "rail": 0.42, "bow": 0.42, "stern": 0.62, "deck": 0.1, "mast": [0.3, 3.2], "yard": [1.25, 1.5],
		"spots": [[-0.42, 0.0], [-1.2, 0.0], [1.12, 0.0]], "helm": Vector2(-2.1, 0.0), "oars": [8, -1.7, 1.7], "ring": 3.2},
	"warship": {"half": 3.5, "beam": 0.6, "keel": -0.36, "rail": 0.46, "bow": 0.34, "stern": 0.86, "deck": 0.06, "mast": [0.35, 3.5], "yard": [1.35, 1.6],
		"spots": [[-0.75, 0.0]], "helm": Vector2(-2.45, 0.0), "oars": [11, -2.1, 2.1], "ring": 3.7},
	"gaulos": {"half": 2.9, "beam": 0.94, "keel": -0.42, "rail": 0.62, "bow": 0.46, "stern": 0.62, "deck": 0.2, "mast": [0.45, 3.5], "yard": [1.6, 1.75],
		"spots": [[-0.35, 0.4], [-0.35, -0.4], [-1.1, 0.4], [-1.1, -0.4], [1.3, 0.34], [1.3, -0.34]], "helm": Vector2(-2.2, 0.0), "ring": 3.2},
	"junk": {"half": 3.15, "beam": 1.0, "rail": 0.42, "deck": 0.17, "scale": 1.5,
		"spots": [[-0.75, 0.42], [-0.75, -0.42], [0.0, 0.42], [0.0, -0.42], [1.2, 0.42], [1.2, -0.42], [1.9, 0.34], [1.9, -0.34]], "helm": Vector2(-1.35, 0.0), "ring": 3.4},
	# the Telchines': their model, rowed by its own crew, is models/telchines_ship.gd
	"pirate": {"half": 2.9, "beam": 0.7, "rail": 0.4, "deck": 0.1, "scale": 1.5, "ring": 3.2},
}

static var _made := {}


## A mesh, built once. what: "hull", "sail", "furled", "oars1", "oars-1", "wake"; dye: the colour of whoever sails it.
static func part(kind: String, what: String, dye := Color.WHITE) -> ArrayMesh:
	var key := "%s %s %s" % [kind, what, dye.to_html()]
	if not _made.has(key):
		var b := Models.Builder.new()
		match what:
			"hull": _hull_of(b, kind, dye)
			"sail": _sail(b, kind, _ramp(dye))
			"furled": _furled(b, kind, _ramp(dye))
			"oars1": _oars(b, kind, 1.0)
			"oars-1": _oars(b, kind, -1.0)
			"wake": _wake(b, kind)
		_made[key] = b.commit()
	return _made[key]


static func _ramp(c: Color) -> Array:
	return [c.darkened(0.45), c.darkened(0.28), c.darkened(0.12), c, c.lightened(0.12)]


## The height of the deck.
static func deck_of(kind: String) -> float:
	return KINDS[kind]["rail"] - KINDS[kind]["deck"]


# --- hulls ------------------------------------------------------------------------------------

## A point of the skin: u along it (-1 stern, 1 bow), v from the keel to the rail, on side -1 or 1.
static func _skin(h: Dictionary, u: float, v: float, side: float, out := 0.0) -> Vector3:
	var a := absf(u)
	var wide: float = h["beam"] * pow(maxf(0.0, 1.0 - pow(a, 3.4 if u > 0.0 else 3.0)), 0.62)
	var low: float = h["keel"] + (0.3 - h["keel"]) * pow(a, 5.0)
	var top: float = h["rail"] + (h["bow"] * pow(a, 3.2) if u > 0.0 else h["stern"] * pow(a, 2.6))
	return Vector3(u * h["half"], lerpf(low, top, v), side * (wide * (0.28 + 0.72 * pow(sin(v * PI * 0.5), 0.75)) + 0.02 + out))


## The planked skin with its painted strakes, the rail, the deck.
static func _hull(b: Models.Builder, h: Dictionary, paint: Array, boards: Array, salt: int) -> void:
	var m := K.mass(-0.4, h["rail"] + 0.5)
	for k in CELLS:
		var u0 := -1.0 + 2.0 * k / CELLS
		var u1 := -1.0 + 2.0 * (k + 1) / CELLS
		for side: float in [-1.0, 1.0]:
			for s in STRAKES:
				var v0 := s / float(STRAKES)
				var v1 := (s + 1.0) / STRAKES
				var q := [_skin(h, u0, v0, side), _skin(h, u1, v0, side), _skin(h, u1, v1, side), _skin(h, u0, v1, side)]
				var ramp: Array = paint[s]
				P.face(b, q, K.shade(ramp, m, (q[0] as Vector3).y + 0.1, 0.0, salt + k * 7 + s, 0.22), Vector3(u0 * 0.3, 0.1, side), Surf.BOARDS if ramp in [PINE, TAR, K.WOOD] else Surf.PLASTER)
			var r0 := _skin(h, u0, 1.0, side)
			var r1 := _skin(h, u1, 1.0, side)
			P.face(b, [r0 - Vector3(0, 0.24, side * 0.03), r1 - Vector3(0, 0.24, side * 0.03), r1, r0], K.WOOD[1], Vector3(0, 0.2, -side), Surf.BOARDS)
			K.beam(b, r0, r1, 0.075, boards, salt + 90 + k, m)
		var d0 := _skin(h, u0, 1.0, 1.0) - Vector3(0, h["deck"], 0.03)
		var d1 := _skin(h, u1, 1.0, 1.0) - Vector3(0, h["deck"], 0.03)
		var level: float = h["rail"] - h["deck"]
		if absf(u0 + u1) < 1.4:  # flat where one stands
			d0.y = level
			d1.y = level
		var f := Vector3(1, 1, -1)
		P.face(b, [d0, d1, d1 * f, d0 * f], K.WOOD[3 if k % 2 else 2], Vector3.UP, Surf.BOARDS)
	K.beam(b, Vector3(-h["half"] * 0.86, h["keel"] + 0.02, 0), Vector3(h["half"] * 0.86, h["keel"] + 0.02, 0), 0.1, TAR, salt + 120)
	for x: float in [-0.62, -0.28, 0.1, 0.44, 0.7]:  # cross beams under the deck show at the sides
		for side: float in [-1.0, 1.0]:
			var at := _skin(h, x, 0.86, side)
			K.block(b, Transform3D(Basis(), at - Vector3(0, 0.05, 0)), Vector3(0.1, 0.1, 0.1), K.WOOD, salt + 122)


## A line of beams, thinner towards its end: stem and stern posts.
static func _post(b: Models.Builder, pts: Array, thick: float, thin: float, ramp: Array, salt: int) -> void:
	for i in pts.size() - 1:
		K.beam(b, pts[i], pts[i + 1], lerpf(thick, thin, float(i) / maxi(1, pts.size() - 2)), ramp, salt + i, K.mass(0.0, 2.2))


static func _eyes(b: Models.Builder, h: Dictionary, u: float, r: float, salt: int, ring := CREAM) -> void:
	for side: float in [-1.0, 1.0]:
		var at := _skin(h, u, 0.62, side, 0.025)
		var n := Vector3(0.34, 0.15, side)
		K.face_round(b, at, n, r, ring[4], salt, 9)
		K.face_round(b, at + n.normalized() * 0.012, n, r * 0.6, P.BLUE[1], salt + 1, 8)
		K.face_round(b, at + n.normalized() * 0.024, n, r * 0.28, K.HOLE, salt + 2, 6)


## The bronze ram on the waterline.
static func _ram(b: Models.Builder, h: Dictionary, long: float, salt: int, ramp: Array = T.BRONZE) -> void:
	var x: float = h["half"] * 0.9
	K.cyl(b, Vector3(x, 0.08, 0), Vector3(x + long, 0.05, 0), 0.17, 0.1, ramp, salt, K.mass(-0.2, 0.3), 7, null, ramp[4])
	for y: float in [-0.05, 0.05, 0.15]:  # three fins
		K.block(b, Transform3D(Basis(), Vector3(x + long, y - 0.02, 0)), Vector3(0.16, 0.05, 0.34), ramp, salt + 1)
	K.block(b, Transform3D(Basis(), Vector3(x + long + 0.02, -0.08, 0)), Vector3(0.12, 0.28, 0.06), ramp, salt + 2)


static func _steering(b: Models.Builder, h: Dictionary, salt: int) -> void:
	for side: float in [-1.0, 1.0]:
		var at := _skin(h, -0.78, 1.0, side, 0.06)
		K.beam(b, at + Vector3(0.28, 0.42, -side * 0.1), at + Vector3(-0.34, -0.74, side * 0.1), 0.065, K.WOOD, salt)
		var low := at + Vector3(-0.34, -0.74, side * 0.1)
		P.face(b, [low + Vector3(0.18, 0.44, 0), low + Vector3(-0.02, 0.5, 0), low + Vector3(-0.2, -0.02, 0), low + Vector3(0.08, -0.06, 0)], K.WOOD[3], Vector3(0, 0.1, side), Surf.BOARDS)


static func _mast(b: Models.Builder, h: Dictionary, salt: int, dye: Color) -> void:
	var x: float = h["mast"][0]
	var top := Vector3(x, h["mast"][1], 0)
	K.cyl(b, Vector3(x, h["rail"] - h["deck"] - 0.05, 0), top, 0.085, 0.05, K.WOOD, salt, K.mass(0.0, 3.4), 7, null, T.BRONZE[3])
	K.block(b, Transform3D(Basis(), Vector3(x, h["rail"] - h["deck"], 0)), Vector3(0.34, 0.14, 0.34), K.WOOD, salt + 1)
	K.beam(b, top - Vector3(0, 0.16, 0), Vector3(h["half"] * 0.94, h["rail"] + h["bow"] * 0.7, 0), 0.04, P.ROPE, salt + 2, K.mass(0, 3.4))
	K.beam(b, top - Vector3(0, 0.16, 0), Vector3(-h["half"] * 0.8, h["rail"] + h["stern"] * 0.4, 0), 0.04, P.ROPE, salt + 3, K.mass(0, 3.4))
	for side: float in [-1.0, 1.0]:
		K.beam(b, top - Vector3(0, 0.3, 0), _skin(h, x / h["half"] - 0.12, 1.0, side), 0.035, P.ROPE, salt + 4, K.mass(0, 3.4))
	var flag := _ramp(dye)  # a pennant in the owner's colour
	for n: float in [1.0, -1.0]:
		P.face(b, [top + Vector3(0, 0.02, 0.01 * n), top + Vector3(0, -0.2, 0.01 * n), top + Vector3(-0.36, -0.12, 0.05 + 0.01 * n)], flag[3], Vector3(0, 0.2, n), Surf.PLASTER)
		P.face(b, [top + Vector3(-0.36, -0.04, 0.05 + 0.01 * n), top + Vector3(-0.36, -0.13, 0.05 + 0.01 * n), top + Vector3(-0.72, -0.1, -0.03 + 0.01 * n)], flag[2], Vector3(0, 0.2, n), Surf.PLASTER)


## A box along the side the oars come out of, with a hole for each.
static func _outrigger(b: Models.Builder, h: Dictionary, ramp: Array, salt: int) -> void:
	var o: Array = h["oars"]
	for side: float in [-1.0, 1.0]:
		var z: float = side * (h["beam"] + 0.07)
		K.block(b, Transform3D(Basis(), Vector3((o[1] + o[2]) * 0.5, h["rail"] - 0.2, z)), Vector3(o[2] - o[1] + 0.36, 0.17, 0.16), ramp, salt, K.mass(0.0, 0.7))
		for i in o[0]:
			var x := lerpf(o[1], o[2], float(i) / (o[0] - 1))
			P.panel(b, Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI), Vector3(x, 0, z + side * 0.085)), -0.045, 0.045, h["rail"] - 0.16, h["rail"] - 0.08, 0.0, K.HOLE)


static func _awning(b: Models.Builder, x0: float, x1: float, wide: float, y: float, dye: Array, salt: int) -> void:
	for x: float in [x0 + 0.04, x1 - 0.04]:
		for side: float in [-1.0, 1.0]:
			K.beam(b, Vector3(x, y - 0.75, side * wide), Vector3(x, y - 0.04, side * wide), 0.045, K.WOOD, salt)
	for i in 5:
		var a := lerpf(x0, x1, i / 5.0)
		var c := lerpf(x0, x1, (i + 1) / 5.0)
		for side: float in [-1.0, 1.0]:
			P.face(b, [Vector3(a, y + 0.14, 0), Vector3(c, y + 0.14, 0), Vector3(c, y - 0.04, side * (wide + 0.1)), Vector3(a, y - 0.04, side * (wide + 0.1))], CREAM[4] if i % 2 else dye[3], Vector3(0, 1, side * 0.5), Surf.PLASTER)


static func _hull_of(b: Models.Builder, kind: String, dye: Color) -> void:
	var h: Dictionary = KINDS[kind]
	var own := _ramp(dye)
	match kind:
		"trade":  # the merchant trireme: pale planks, a stripe in the owner's colour, an awning at the stern
			_hull(b, h, [TAR, TAR, PINE, PINE, CREAM, own], K.WOOD, 10)
			_eyes(b, h, 0.8, 0.15, 200)
			_ram(b, h, 0.4, 204)
			_outrigger(b, h, K.WOOD, 210)
			_steering(b, h, 214)
			_mast(b, h, 218, dye)
			_awning(b, -2.42, -1.72, 0.3, 1.34, own, 226)
			var s := Vector3(-h["half"], h["rail"] + h["stern"], 0)
			for k in 3:  # the stern sweeps up into a fan
				_post(b, [s + Vector3(0.1, -0.2, 0), s + Vector3(-0.2 - 0.03 * k, 0.24, 0), s + Vector3(-0.14 + 0.06 * k, 0.62 - 0.05 * k, (k - 1) * 0.07), s + Vector3(0.2 + 0.1 * k, 0.86 - 0.16 * k, (k - 1) * 0.14)], 0.13, 0.06, PINE, 230 + k * 4)
			var f := Vector3(h["half"], h["rail"] + h["bow"], 0)
			_post(b, [f + Vector3(-0.1, -0.5, 0), f + Vector3(0.12, 0.0, 0), f + Vector3(0.08, 0.36, 0), f + Vector3(-0.12, 0.5, 0)], 0.15, 0.08, PINE, 244)
			K.lump(b, f + Vector3(-0.14, 0.42, 0), Vector3(0.1, 0.16, 0.1), T.BRONZE, 249, null, 7, 2)
			P.coil(b, Vector3(2.05, deck_of(kind) + 0.03, 0.0), 0.17, 250)
		"warship":  # long, low and dark, shields along the rail, a fighting deck over the bow
			_hull(b, h, [TAR, TAR, PINE, own, TAR, own], T.BRONZE, 10)
			_eyes(b, h, 0.83, 0.18, 200)
			_ram(b, h, 0.62, 204)
			_outrigger(b, h, PINE, 210)
			_steering(b, h, 214)
			_mast(b, h, 218, dye)
			for i in 9:
				var u := lerpf(-0.56, 0.6, i / 8.0)
				for side: float in [-1.0, 1.0]:
					T.shield(b, _skin(h, u, 1.0, side, 0.03) + Vector3(0, 0.05, 0), Vector3(0, 0.25, side), 0.19, [K.RED, CREAM, P.BLUE][i % 3], T.BRONZE[4], 260 + i * 3)
			var y := deck_of(kind)
			K.block(b, Transform3D(Basis(), Vector3(2.12, y + 0.02, 0)), Vector3(0.9, 0.34, 0.78), PINE, 290)
			for q: Array in [[1.7, -0.36], [1.7, 0.36], [2.54, -0.3], [2.54, 0.3], [2.12, -0.38], [2.12, 0.38]]:
				K.beam(b, Vector3(q[0], y + 0.34, q[1]), Vector3(q[0], y + 0.66, q[1]), 0.055, K.WOOD, 292)
			for side: float in [-1.0, 1.0]:
				K.beam(b, Vector3(1.68, y + 0.64, side * 0.37), Vector3(2.56, y + 0.64, side * 0.31), 0.055, own, 293)
			K.beam(b, Vector3(2.55, y + 0.64, -0.32), Vector3(2.55, y + 0.64, 0.32), 0.055, own, 294)
			var o := Vector3(2.1, y + 0.36, 0)  # a bolt thrower on it
			K.beam(b, o, o + Vector3(0, 0.26, 0), 0.08, K.WOOD, 296)
			K.beam(b, o + Vector3(-0.3, 0.26, 0), o + Vector3(0.36, 0.32, 0), 0.08, K.WOOD, 297)
			for side: float in [-1.0, 1.0]:
				K.beam(b, o + Vector3(0.24, 0.32, 0), o + Vector3(0.06, 0.32, side * 0.3), 0.055, T.BRONZE, 298)
			var s := Vector3(-h["half"], h["rail"] + h["stern"], 0)
			for k in 4:
				_post(b, [s + Vector3(0.14, -0.3, 0), s + Vector3(-0.24 - 0.03 * k, 0.2, 0), s + Vector3(-0.2 + 0.08 * k, 0.72 - 0.05 * k, (k - 1.5) * 0.08), s + Vector3(0.24 + 0.12 * k, 1.06 - 0.17 * k, (k - 1.5) * 0.16)], 0.14, 0.06, T.BRONZE if k % 2 else own, 300 + k * 4)
			var f := Vector3(h["half"], h["rail"] + h["bow"], 0)
			_post(b, [f + Vector3(-0.1, -0.44, 0), f + Vector3(0.16, 0.06, 0), f + Vector3(0.02, 0.4, 0), f + Vector3(-0.3, 0.42, 0)], 0.17, 0.1, own, 320)
			_awning(b, -2.8, -2.1, 0.32, 1.5, own, 326)
		"gaulos":  # the round merchant: a tub with a wattle rail, a deckhouse, and a goose's neck at the stern
			_hull(b, h, [TAR, TAR, PINE, PINE, own, CREAM], K.WOOD, 10)
			_eyes(b, h, 0.78, 0.17, 200)
			_steering(b, h, 214)
			_mast(b, h, 218, dye)
			for side: float in [-1.0, 1.0]:  # wattle along the middle
				for i in 9:
					var a := _skin(h, lerpf(-0.6, 0.62, i / 9.0), 1.0, side)
					var c := _skin(h, lerpf(-0.6, 0.62, (i + 1) / 9.0), 1.0, side)
					K.beam(b, a, a + Vector3(0, 0.2, 0), 0.055, K.WOOD, 230 + i)
					for r: float in [0.09, 0.17]:
						K.beam(b, a + Vector3(0, r, 0), c + Vector3(0, r, 0), 0.055, K.REED, 240 + i)
			var y := deck_of(kind)
			var r2: Array = P.room(b, -2.5, -1.62, -0.4, 0.4, y, y + 0.56, K.mass(0.0, 1.4), 256, CREAM, 0.0)
			P.door(b, r2[3][0], 0.4, 0.26, 0.42, 262, P.BLUE, false, y)
			P.window(b, r2[0][0], 0.44, y + 0.2, 0.18, 0.18, true, 264)
			P.window(b, r2[1][0], 0.44, y + 0.2, 0.18, 0.18, true, 265)
			P.gable(b, -2.5, -1.62, -0.4, 0.4, y + 0.56, 0.24, "x", 266, CREAM, K.TILE, 0.09, 2)
			var s := Vector3(-h["half"], h["rail"] + h["stern"], 0)
			_post(b, [s + Vector3(0.12, -0.4, 0), s + Vector3(-0.22, 0.08, 0), s + Vector3(-0.3, 0.5, 0), s + Vector3(-0.1, 0.86, 0), s + Vector3(0.2, 0.92, 0)], 0.2, 0.12, CREAM, 280)
			K.lump(b, s + Vector3(0.24, 0.82, 0), Vector3(0.16, 0.2, 0.11), CREAM, 285, null, 7, 3)  # the goose's head, its bill
			K.beam(b, s + Vector3(0.34, 0.92, 0), s + Vector3(0.56, 0.84, 0), 0.075, T.BRONZE, 286)
			for side: float in [-1.0, 1.0]:
				K.face_round(b, s + Vector3(0.28, 0.94, side * 0.105), Vector3(0, 0, side), 0.035, K.HOLE, 287, 5)
			var f := Vector3(h["half"], h["rail"] + h["bow"], 0)
			_post(b, [f + Vector3(-0.1, -0.5, 0), f + Vector3(0.14, 0.02, 0), f + Vector3(0.16, 0.3, 0)], 0.19, 0.14, PINE, 290)
			for i in 3:
				P.amphora(b, Vector3(2.02 + (i % 2) * 0.2, y + 0.04, -0.2 + i * 0.2), Vector3(0.1, 1, 0).normalized(), 294 + i * 5)
		"junk":
			Grown.junk(b)


# --- sails and oars: built round the mast (sails) and the rowing ports (oars) --------------------------

## What the sail of a kind shows: [stripes, ground, a sign on it].
static func _cloth(kind: String, dye: Array) -> Array:
	match kind:
		"warship": return [dye, dye, "sun"]
		"gaulos": return [dye, CREAM, "waves"]
	return [dye, CREAM, ""]


static func _yard_y(h: Dictionary) -> float:
	return h["mast"][1] - 0.42


## The square sail, full of wind: its belly to +x, its yard across. Origin at the foot of the mast.
static func _sail(b: Models.Builder, kind: String, dye: Array) -> void:
	var h: Dictionary = KINDS[kind]
	if not h.has("yard"):
		return
	var wide: float = h["yard"][0]
	var tall: float = h["yard"][1]
	var top := _yard_y(h)
	var m := K.mass(top - tall - 0.4, top + 0.2)
	var cloth := _cloth(kind, dye)
	var at := func(s: float, t: float) -> Vector3:  # s -1 to 1 across, t 0 at the yard, 1 at the foot
		return Vector3(0.1 + 0.52 * sin(t * PI * 0.62) * (1.0 - 0.55 * s * s), top - t * tall, s * wide * (1.0 - 0.1 * t))
	var cols := 10
	var rows := 6
	for i in cols:
		for r in rows:
			var q := [at.call(-1.0 + 2.0 * i / cols, float(r) / rows), at.call(-1.0 + 2.0 * (i + 1) / cols, float(r) / rows), at.call(-1.0 + 2.0 * (i + 1) / cols, (r + 1.0) / rows), at.call(-1.0 + 2.0 * i / cols, (r + 1.0) / rows)]
			var striped: bool = i in [2, 3, 6, 7] if kind != "gaulos" else r in [1, 4]
			if kind == "warship":
				striped = r in [0, 5]
			var ramp: Array = cloth[0] if striped else cloth[1]
			if kind == "warship" and striped:
				ramp = CREAM
			var col := K.shade(ramp, m, (q[2] as Vector3).y + 0.3, 0.3, 40 + i * 3 + r * 17, 0.16)
			var n := Vector3(1, 0.25, ((q[0] as Vector3).z + (q[1] as Vector3).z) * 0.35)
			P.face(b, q, col, n, Surf.PLASTER)
			P.face(b, q.map(func(p: Vector3) -> Vector3: return p - Vector3(0.025, 0, 0)), col.darkened(0.1), -n + Vector3(0, 0.5, 0), Surf.PLASTER)
	for side: float in [1.0, -1.0]:  # its sign, on both faces
		var c: Vector3 = at.call(0.0, 0.5) + Vector3(0.05 if side > 0 else -0.06, 0, 0)
		var n := Vector3(side, 0.15, 0)
		match cloth[2]:
			"sun":
				for k in 8:
					var a := k * TAU / 8.0
					var d := Vector3(0, sin(a), cos(a))
					var e := Vector3(0, cos(a), -sin(a)) * 0.07
					P.face(b, [c + d * 0.26 - e, c + d * 0.26 + e, c + d * 0.52], T.BRONZE[4], n, Surf.PLASTER)
				K.face_round(b, c, n, 0.24, T.BRONZE[4], 90, 10)
	K.cyl(b, Vector3(0.06, top + 0.04, -wide - 0.16), Vector3(0.06, top + 0.04, wide + 0.16), 0.055, 0.055, K.WOOD, 94, null, 6, K.WOOD[3], K.WOOD[3])
	for i in 5:  # the brails that haul it up
		var s := -0.8 + i * 0.4
		for r in 3:
			K.beam(b, at.call(s, r / 3.0) + Vector3(0.03, 0, 0), at.call(s, (r + 1) / 3.0) + Vector3(0.03, 0, 0), 0.03, P.ROPE, 96)
	for side: float in [-1.0, 1.0]:
		K.beam(b, Vector3(0.0, h["mast"][1] - 0.06, 0), Vector3(0.06, top + 0.06, side * (wide + 0.08)), 0.035, P.ROPE, 98)
		K.beam(b, at.call(side, 1.0), Vector3(-0.5, h["rail"] + 0.1, side * h["beam"]), 0.035, P.ROPE, 99)


## The same sail rolled up under its yard: the ship lies still.
static func _furled(b: Models.Builder, kind: String, dye: Array) -> void:
	var h: Dictionary = KINDS[kind]
	if not h.has("yard"):
		return
	var wide: float = h["yard"][0]
	var top := _yard_y(h)
	var cloth := _cloth(kind, dye)
	K.cyl(b, Vector3(0.06, top + 0.06, -wide - 0.16), Vector3(0.06, top + 0.06, wide + 0.16), 0.055, 0.055, K.WOOD, 94, null, 6, K.WOOD[3], K.WOOD[3])
	for i in 8:
		var z0 := lerpf(-wide, wide, i / 8.0)
		var z1 := lerpf(-wide, wide, (i + 1) / 8.0)
		var r0 := 0.09 + 0.07 * (1.0 - pow(absf(z0 / wide), 2.0))
		var r1 := 0.09 + 0.07 * (1.0 - pow(absf(z1 / wide), 2.0))
		var striped := i % 2 == 0 if kind != "warship" else i in [0, 7]
		K.cyl(b, Vector3(0.06, top - 0.09, z0), Vector3(0.06, top - 0.09, z1), r0, r1, cloth[0] if striped else cloth[1], 100 + i, K.mass(top - 0.4, top + 0.1), 7)
		K.cyl(b, Vector3(0.06, top - 0.08, z1 - 0.02), Vector3(0.06, top - 0.08, z1 + 0.02), r1 + 0.03, r1 + 0.03, P.ROPE, 110 + i, null, 7)
	for side: float in [-1.0, 1.0]:
		K.beam(b, Vector3(0.0, h["mast"][1] - 0.06, 0), Vector3(0.06, top + 0.06, side * (wide + 0.08)), 0.035, P.ROPE, 98)


static func _oars(b: Models.Builder, kind: String, side: float) -> void:
	var h: Dictionary = KINDS[kind]
	if not h.has("oars"):
		return
	var o: Array = h["oars"]
	for i in o[0]:
		var x := lerpf(o[1], o[2], float(i) / (o[0] - 1))
		var tip := Vector3(x - 0.1, -0.3, side * 1.0)
		K.beam(b, Vector3(x, 0.0, 0.0), tip, 0.05, K.WOOD, 10 + i, K.mass(-0.6, 0.2))
		P.face(b, [tip + Vector3(-0.07, 0.03, -side * 0.02), tip + Vector3(0.07, 0.03, -side * 0.02), tip + Vector3(0.08, -0.05, side * 0.3), tip + Vector3(-0.08, -0.05, side * 0.3)], CREAM[3], Vector3(0, 1, side * 0.3), Surf.BOARDS)


## White water at the bow and behind.
static func _wake(b: Models.Builder, kind: String) -> void:
	var h: Dictionary = KINDS[kind]
	var l: float = h["half"]
	var w: float = h["beam"]
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var x := l * 0.86 - i * 0.42
			var z := side * (0.16 + (w + 0.24) * pow((i + 0.4) / 4.4, 0.6))
			P.face(b, [Vector3(x + 0.2, 0.05, z - side * 0.09), Vector3(x + 0.14, 0.05, z + side * 0.03), Vector3(x - 0.24, 0.05, z + side * 0.13), Vector3(x - 0.2, 0.05, z + side * 0.02)], FOAM, Vector3.UP)
		for i in 6:
			var x := -l * 0.95 - i * 0.5
			var z := side * (0.2 + i * 0.16)
			if K.rnd(i, 7 + int(side)) < 0.85:
				P.face(b, [Vector3(x, 0.05, z - 0.05), Vector3(x, 0.05, z + 0.05), Vector3(x - 0.36, 0.05, z + side * 0.13 + 0.03), Vector3(x - 0.36, 0.05, z + side * 0.13 - 0.03)], FOAM, Vector3.UP)
	for i in 4:
		var z := (K.rnd(i, 3) - 0.5) * 0.5
		var x := -l * 1.02 - i * 0.44
		P.face(b, [Vector3(x, 0.05, z - 0.06), Vector3(x, 0.05, z + 0.06), Vector3(x - 0.3, 0.05, z + 0.02), Vector3(x - 0.3, 0.05, z - 0.02)], FOAM, Vector3.UP)


# --- the hold on deck ---------------------------------------------------------------------------

const HOW := {  # how a good is packed; crates for the rest
	"jars": ["wine", "oil", "olives", "pottery", "ceramics", "salt", "lacquer", "murex", "purple"],
	"logs": ["wood", "bamboo", "poles"],
	"blocks": ["poros", "limestone", "marble", "rammed_earth"],
	"ore": ["copper_ore", "clay", "tin", "loam", "jade_stone"],
	"sacks": ["grain", "flour", "rice", "charcoal", "flax", "leaves", "cocoons", "wool", "herbs"],
	"rolls": ["linen", "chitons", "silk", "sails", "hides", "parchment", "diagrammata"],
	"bars": ["copper", "bronze"],
	"baskets": ["fish", "bread", "grapes", "incense", "pearls"],
	"statue": ["statues", "jade"],
}


## A slot of the hold full of a good, about 0.7 long and 0.6 wide, standing at y 0.
static func pile(g: String) -> ArrayMesh:
	var key := "pile " + g
	if not _made.has(key):
		var b := Models.Builder.new()
		var how := "crates"
		for k: String in HOW:
			if g in HOW[k]:
				how = k
		var salt := absi(hash(g)) % 900
		match how:
			"jars":
				for i in 5:
					P.amphora(b, Vector3(-0.24 + (i % 3) * 0.23 + (i / 3) * 0.11, 0, -0.13 + (i / 3) * 0.25), Vector3(0.06, 1, 0.03).normalized(), salt + i * 5)
			"logs":
				for i in 5:
					var z := -0.2 + (i % 3) * 0.19 + (i / 3) * 0.1
					if g == "wood":
						K.trunk(b, Vector3(-0.42, 0.1 + (i / 3) * 0.16, z), Vector3(0.42, 0.1 + (i / 3) * 0.16, z), 0.095, salt + i, K.mass(-0.2, 0.5), 2, 6)
					else:
						E.cane(b, Vector3(-0.48, 0.08 + (i / 3) * 0.14, z), Vector3(0.48, 0.08 + (i / 3) * 0.14, z), 0.075, E.RAW if g == "bamboo" else E.DRY, salt + i * 3, 3)
			"blocks":
				var ramp: Array = T.MARBLE if g == "marble" else E.RAMMED[1] if g == "rammed_earth" else P.WHITE
				for q: Array in [[-0.2, 0.0, -0.12], [0.16, 0.0, 0.1], [-0.16, 0.0, 0.17], [0.0, 0.22, 0.0]]:
					K.block(b, Transform3D(Basis(Vector3.UP, q[0]), Vector3(q[0], q[1], q[2])), Vector3(0.36, 0.22, 0.27), ramp, salt + int(q[0] * 20), K.mass(-0.2, 0.6))
			"ore":
				var ramp: Array = {"copper_ore": T.ORE, "clay": T.RED_EARTH, "tin": T.TIN, "loam": E.LOAM, "jade_stone": E.JADE}[g]
				K.block(b, Transform3D(), Vector3(0.7, 0.2, 0.54), K.WOOD, salt)
				K.lump(b, Vector3(0, 0.17, 0), Vector3(0.31, 0.22, 0.23), ramp, salt + 1, null, 8, 3)
			"sacks":
				var ramp: Array = T.COAL if g == "charcoal" else T.WOOL if g in ["wool", "cocoons"] else K.SACK
				for q: Array in [[-0.2, 0.0, -0.12], [0.18, 0.0, -0.1], [0.0, 0.0, 0.16], [0.0, 0.2, 0.0]]:
					K.lump(b, Vector3(q[0], q[1], q[2]), Vector3(0.2, 0.25, 0.16), ramp, salt + int(q[0] * 20) + int(q[1] * 9), null, 7, 3)
			"rolls":
				var dye: Array = {"silk": P.BLUE, "chitons": P.OCHRE, "hides": T.LOAF, "sails": CREAM}.get(g, P.WHITE)
				for i in 6:
					var z := -0.18 + (i % 3) * 0.18 + (i / 3) * 0.09
					K.cyl(b, Vector3(-0.32, 0.09 + (i / 3) * 0.15, z), Vector3(0.32, 0.09 + (i / 3) * 0.15, z), 0.09, 0.09, dye if i % 2 == 0 else P.WHITE, salt + i, K.mass(-0.2, 0.4), 7, P.WHITE[3], P.WHITE[3])
			"bars":
				var ramp: Array = T.BRONZE if g == "bronze" else [Color("7a3a26"), Color("9a4e30"), Color("b8643c"), Color("cc7c4e"), Color("dc9668")]
				for i in 9:
					K.block(b, Transform3D(Basis(Vector3.UP, 0.05 * (i % 2)), Vector3(-0.22 + (i % 3) * 0.22, (i / 3) * 0.09, 0.02 * (i / 3))), Vector3(0.19, 0.085, 0.46), ramp, salt + i, K.mass(-0.2, 0.4))
			"baskets":
				var fill: Array = {"fish": T.FISHES[0], "bread": T.LOAF, "grapes": T.PURPLE, "incense": E.GOLD}.get(g, P.WHITE)
				for q: Array in [[-0.2, -0.12], [0.2, -0.1], [0.0, 0.16]]:
					P.basket(b, Vector3(q[0], 0, q[1]), 0.18, fill, salt + int(q[0] * 20))
			"statue":
				T.statue(b, Vector3(-0.12, 0.08, 0), 0.8, E.JADE if g == "jade" else T.MARBLE, null, salt, false)
				K.block(b, Transform3D(), Vector3(0.5, 0.08, 0.4), K.WOOD, salt + 9)
				P.crate(b, Vector3(0.24, 0, 0.1), 0.24, 0.2, salt + 10)
			_:
				P.crate(b, Vector3(-0.18, 0, 0.02), 0.34, 0.08, salt)
				P.crate(b, Vector3(0.2, 0, -0.06), 0.3, -0.12, salt + 3)
				P.crate(b, Vector3(-0.02, 0.34, 0.0), 0.26, 0.3, salt + 6)
		_made[key] = b.commit()
	return _made[key]


## The shields of the squad in slot k, hung over the rail.
static func shields(kind: String, k: int) -> ArrayMesh:
	var key := "shields %s %d" % [kind, k]
	if not _made.has(key):
		var b := Models.Builder.new()
		var h: Dictionary = KINDS[kind]
		var spot: Array = h["spots"][k]
		for side: float in ([-1.0, 1.0] if spot[1] == 0.0 else [signf(spot[1])]):
			for i in 3:
				T.shield(b, _skin(h, (spot[0] + (i - 1) * 0.26) / h["half"], 1.0, side, 0.05) + Vector3(0, 0.02, 0), Vector3(0, 0.25, side), 0.14, [K.RED, CREAM, P.BLUE][(i + k) % 3], T.BRONZE[4], 400 + i * 3)
		_made[key] = b.commit()
	return _made[key]


## A war machine under a cloth, its wheels showing.
static func covered() -> ArrayMesh:
	if not _made.has("covered"):
		var b := Models.Builder.new()
		for x: float in [-0.26, 0.26]:
			for side: float in [-1.0, 1.0]:
				K.cyl(b, Vector3(x, 0.15, side * 0.24), Vector3(x, 0.15, side * 0.3), 0.15, 0.15, K.WOOD, 1, null, 9, K.WOOD[3], K.WOOD[3])
		K.lump(b, Vector3(0, 0.14, 0), Vector3(0.48, 0.5, 0.27), CREAM, 4, null, 9, 3)
		K.beam(b, Vector3(-0.2, 0.4, 0), Vector3(0.6, 0.74, 0), 0.08, K.WOOD, 6)
		_made["covered"] = b.commit()
	return _made["covered"]
