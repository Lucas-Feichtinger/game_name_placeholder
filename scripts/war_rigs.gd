extends RefCounted
## The war machines in the field: they roll, draw, shoot and break down. The skeletons are Rig's, the timber is
## grown_machines.gd's. Movements: ease, roll, shoot (LOOSE says when the bolt or stone leaves), broken.
## Use it with `const WarRigs := preload("res://scripts/war_rigs.gd")`.

const Rig := preload("res://scripts/rig.gd")
const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const E := preload("res://scripts/grown_east.gd")
const Machines := preload("res://scripts/grown_machines.gd")

const LOOSE := {"crossbowcart": 0.08, "trebuchet": 0.2}    # share of "shoot" gone by when it shoots
const MUZZLE := {"crossbowcart": Vector3(0, 0.72, 0.5), "trebuchet": Vector3(0, 2.75, 0.1)}  # where from
const AXLE := 1.32         # how high the trebuchet's arm turns
const LONG := 1.25         # from there to the sling
const SHORT := 0.6         # and to the ropes
const WHEELS := {"crossbowcart": [0.34, 0.294, 0.17], "trebuchet": [0.44, 0.392, 0.18]}  # how far out, how far along, radius

static var _rigs := {}
static var _meshes := {}


static func rig(kind: String) -> Rig:
	if not _rigs.has(kind):
		var w: Array = WHEELS[kind]
		var bones := [["body", -1, Vector3.ZERO, false]]
		for i in 4:
			bones.append(["wheel%d" % i, 0, Vector3(w[0] * (-1 if i % 2 else 1), w[2], w[1] * (-1 if i / 2 else 1)), false])
		if kind == "crossbowcart":
			for k in 2:
				var z := 0.4 - k * 0.22
				for s: String in ["r", "l"]:
					bones.append(["limb%d%s" % [k, s], 0, Vector3(0, 0.65, z), false])
					bones.append(["string%d%s" % [k, s], 0, Vector3(0, 0.67, 0), false])
			bones.append(["bolt", 0, Vector3(0, 0.7, 0), false])
			bones.append(["crank", 0, Vector3(0, 0.56, -0.44), false])
		else:
			bones.append(["arm", 0, Vector3(0, AXLE, 0), false])
			bones.append(["ropes", 5, Vector3(0, -SHORT, 0), true])
			bones.append(["sling", 5, Vector3(0, LONG, 0), true])
			bones.append(["stone", 7, Vector3(0, -0.56, 0), true])
		_rigs[kind] = Rig.new(bones)
		if kind == "crossbowcart":
			_bow_moves(_rigs[kind])
		else:
			_arm_moves(_rigs[kind])
	return _rigs[kind]


static func _wheels(turn: float) -> Dictionary:
	var out := {}
	for i in 4:
		out["wheel%d" % i] = Vector3(turn, 0, 0)
	return out


static func _roll(kind: String, r: Rig, held: Dictionary) -> void:
	var speed: float = Squad.KINDS[kind]["speed"]
	r.add("roll", TAU * WHEELS[kind][2] / speed, 48, true, func(t: float) -> Dictionary:
		var d := held.duplicate()
		d.merge(_wheels(t * TAU), true)
		d["body"] = [Vector3(sin(t * TAU) * 0.012, 0, sin(t * TAU * 2.0) * 0.012), Vector3(0, absf(sin(t * TAU)) * 0.012, 0)]
		return d)


# --- the crossbow ---------------------------------------------------------------------------

## How far the bows are drawn, 0 to 1; whether a bolt lies in the groove; how far the winch has turned.
static func _drawn(pull: float, bolt: float, wind := 0.0) -> Dictionary:
	var d := {"bolt": [Vector3.ZERO, Vector3.ZERO, bolt], "crank": Vector3(wind, 0, 0)}
	for k in 2:
		var z := 0.4 - k * 0.22
		for e: Array in [["r", -1.0], ["l", 1.0]]:
			var bend := lerpf(0.08, 0.42, pull)
			d["limb%d%s" % [k, e[0]]] = Vector3(0, bend * e[1], 0)
			var tip := Vector3(e[1] * 0.55 * cos(bend), 0, z - 0.55 * sin(bend))
			var nut := Vector3(0, 0, lerpf(z - 0.04, -0.2, pull))
			var to := nut - tip
			d["string%d%s" % [k, e[0]]] = [Vector3(0, atan2(to.x, to.z), 0), tip, 1.0]
	return d


static func _bow_moves(r: Rig) -> void:
	r.add("ease", 1.0, 2, true, func(_t: float) -> Dictionary: return _drawn(1.0, 1.0))
	_roll("crossbowcart", r, _drawn(0.0, 0.0))
	r.add("shoot", 4.2, 60, false, func(t: float) -> Dictionary:
		var gone: float = LOOSE["crossbowcart"]
		if t < gone:
			return _drawn(1.0, 1.0)
		var d := _drawn(smoothstep(0.35, 0.85, t), 1.0 if t > 0.92 else 0.0, clampf((t - 0.35) / 0.5, 0.0, 1.0) * 14.0)
		var kick := maxf(0.0, 1.0 - (t - gone) / 0.12)
		d["body"] = [Vector3(-0.09 * kick, 0, 0), Vector3(0, 0, -0.08 * kick)]
		return d)
	r.add("broken", 0.9, 16, false, func(t: float) -> Dictionary:
		var f := t * t
		var d := _drawn(0.0, 0.0)
		d["body"] = [Vector3(0.2 * f, 0, -0.34 * f), Vector3(0.0, -0.05 * f, 0)]
		d["wheel0"] = [Vector3(0, 0.3 * f, 1.35 * f), Vector3(0.22 * f, -0.02, 0.1 * f), 1.0]
		d["limb0l"] = Vector3(0.3 * f, 1.3 * f, -0.5 * f)
		d["limb1r"] = Vector3(0.2 * f, -1.1 * f, 0.6 * f)
		for s: String in ["string0r", "string0l", "string1r", "string1l"]:
			d[s] = [Vector3.ZERO, Vector3.ZERO, 0.0]
		return d)


# --- the trebuchet --------------------------------------------------------------------------

## The arm `lean` back from upright, the sling hanging or flying at `sling` (0: straight down, on over the back, up and
## round to the front), its stone in it or not.
static func _swing(lean: float, sling: float, stone: float) -> Dictionary:
	return {"arm": Vector3(-lean, 0, 0), "ropes": Vector3(clampf(lean - 1.0, -1.0, 1.0) * -0.12, 0, 0), "sling": Vector3(sling, 0, 0), "stone": [Vector3.ZERO, Vector3.ZERO, stone]}


static func _arm_moves(r: Rig) -> void:
	r.add("ease", 3.0, 16, true, func(t: float) -> Dictionary: return _swing(2.0, 0.1 + sin(t * TAU) * 0.04, 1.0))
	_roll("trebuchet", r, _swing(1.35, 0.0, 0.0))
	r.add("shoot", 5.2, 90, false, func(t: float) -> Dictionary:
		var keys := [[0.0, 2.0, 0.1], [0.1, 2.06, 0.1], [0.155, 1.3, 0.9], [0.2, 0.05, 2.7], [0.24, -0.5, 4.3], [0.3, -0.32, 6.0], [0.36, -0.42, 6.5], [0.45, -0.36, 6.2], [0.8, 2.0, 6.45], [1.0, 2.0, 0.1 + TAU]]
		for i in range(1, keys.size()):
			if t <= keys[i][0]:
				var a: Array = keys[i - 1]
				var c: Array = keys[i]
				var k: float = (t - a[0]) / (c[0] - a[0])
				if a[0] >= 0.24 or a[0] == 0.0:
					k = smoothstep(0.0, 1.0, k)
				var d := _swing(lerpf(a[1], c[1], k), lerpf(a[2], c[2], k), 1.0 if t < LOOSE["trebuchet"] or t > 0.92 else 0.0)
				var jolt := maxf(0.0, 1.0 - absf(t - 0.23) / 0.05)
				d["body"] = [Vector3(0.05 * jolt, 0, 0), Vector3(0, 0.03 * jolt, 0)]
				return d
		return _swing(2.0, 0.1, 1.0))
	r.add("broken", 1.2, 20, false, func(t: float) -> Dictionary:
		var f := t * t
		var d := _swing(lerpf(2.0, 1.9, f), lerpf(0.1, 1.3, f), 0.0)
		d["body"] = [Vector3(0.12 * f, 0, -0.5 * f), Vector3(-0.1 * f, 0.02 * f, 0)]
		d["wheel0"] = [Vector3(0, 0, 1.4 * f), Vector3(0.25 * f, 0.1 * f, 0.15 * f), 1.0]
		d["arm"] = [Vector3(-lerpf(2.0, 2.35, f), 0.5 * f, 0.3 * f), Vector3(0, -0.45 * f, 0), 1.0]
		return d)


# --- timber ---------------------------------------------------------------------------------

static func mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var b := Models.Builder.new()
		var r := rig(kind)
		for i in 4:
			r.put(b, "wheel%d" % i, func() -> void: Machines.wheel(b, Vector3.ZERO, WHEELS[kind][2], 10 + i))
		if kind == "crossbowcart":
			_crossbow(b, r)
		else:
			_trebuchet(b, r)
		_meshes[kind] = r.commit(b)
	return _meshes[kind]


static func _crossbow(b: Models.Builder, r: Rig) -> void:
	r.put(b, "body", func() -> void: Machines.crossbow(b, false))
	for k in 2:
		for e: Array in [["r", -1.0], ["l", 1.0]]:
			r.put(b, "limb%d%s" % [k, e[0]], func() -> void:
				K.beam(b, Vector3.ZERO, Vector3(0.3 * e[1], 0.01, 0.03), 0.068, E.LACQUER, 43 + k)
				K.beam(b, Vector3(0.3 * e[1], 0.01, 0.03), Vector3(0.55 * e[1], 0.02, 0.0), 0.052, E.LACQUER, 45 + k)
				K.beam(b, Vector3(0.28 * e[1], 0.01, 0.028), Vector3(0.34 * e[1], 0.012, 0.024), 0.08, E.GOLD, 46))
			r.put(b, "string%d%s" % [k, e[0]], func() -> void: K.beam(b, Vector3.ZERO, Vector3(0, 0, 0.6), 0.03, P.ROPE, 47))
	r.put(b, "bolt", func() -> void:
		K.beam(b, Vector3(0, 0, -0.2), Vector3(0, 0.02, 0.6), 0.042, E.DRY, 48)
		K.beam(b, Vector3(0, 0.02, 0.58), Vector3(0, 0.025, 0.7), 0.065, E.GOLD, 49)
		K.beam(b, Vector3(-0.05, 0.0, -0.14), Vector3(0.05, 0.0, -0.14), 0.04, E.LACQUER, 50))
	r.put(b, "crank", func() -> void:  # the winch the crew draws the bows with
		K.beam(b, Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0), 0.055, K.WOOD, 51)
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3(0.2 * s, -0.12, 0), Vector3(0.2 * s, 0.12, 0), 0.04, K.WOOD, 52)
			K.beam(b, Vector3(0.2 * s, 0, -0.12), Vector3(0.2 * s, 0, 0.12), 0.04, K.WOOD, 53))


static func _trebuchet(b: Models.Builder, r: Rig) -> void:
	r.put(b, "body", func() -> void: Machines.trebuchet(b, false, false))
	r.put(b, "arm", func() -> void:
		K.beam(b, Vector3(0, -SHORT, 0), Vector3(0, LONG, 0), 0.1, E.DRY, 63)
		for y: float in [-0.3, 0.3, 0.8]:
			K.block(b, Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), Vector3(0.14, 0.09, 0.14), E.LACQUER, 64)
		K.beam(b, Vector3(-0.28, -SHORT, 0), Vector3(0.28, -SHORT, 0), 0.075, K.WOOD, 65))
	r.put(b, "ropes", func() -> void:
		for i in 4:
			K.beam(b, Vector3(-0.24 + i * 0.16, 0, 0), Vector3(-0.33 + i * 0.22, -0.8, 0.1), 0.035, P.ROPE, 66 + i))
	r.put(b, "sling", func() -> void:
		for s: float in [-1.0, 1.0]:
			K.beam(b, Vector3.ZERO, Vector3(0.05 * s, -0.5, 0), 0.036, P.ROPE, 70)
		K.beam(b, Vector3(-0.08, -0.52, 0), Vector3(0.08, -0.52, 0), 0.07, K.BARK, 71))
	r.put(b, "stone", func() -> void: K.rock(b, Vector3(0, -0.05, 0), Vector3(0.12, 0.13, 0.12), 72))
