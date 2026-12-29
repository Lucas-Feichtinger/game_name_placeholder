extends RefCounted
## The people: their skeleton, how they move, and what they look like (user, 2026-12-23: "i want you to create new models
## for people, soldiers and war machines on the map, with animations, weapons and blood"). Worker puts them into the world.
## A person stands 0.64 tall and looks along +z, so his right hand is on the -x side. Limbs are thick and heads big for
## their height: at the game's zooms one picture pixel is 0.03 to 0.08.
## Use it with `const Figures := preload("res://scripts/figures.gd")`.

const Rig := preload("res://scripts/rig.gd")
const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")

const HIP := 0.285
const THIGH := 0.135
const SHIN := 0.15
const ARM := 0.105   # shoulder to elbow, elbow to hand
const NECK := 0.215  # over the hip
const SHOULDER := Vector3(0.1, 0.185, 0.0)

const GREY := [Color("7f7a8a"), Color("a7a3ab"), Color("cbc8c6"), Color("e8e6e0"), Color("ffffff")]  # for what takes a figure's own colour
const BRONZE := [Color("5e3c22"), Color("8a5c2c"), Color("b5823c"), Color("d6a850"), Color("ecca7c")]
const IRON := [Color("4a4c58"), Color("6e727c"), Color("9599a0"), Color("bcbfc2"), Color("dcdcd8")]
const LEATHER := [Color("3a2620"), Color("553628"), Color("724a32"), Color("8c5f3e"), Color("a5764e")]
const TAN := [Color("6e3f22"), Color("94582e"), Color("b87440"), Color("d29052"), Color("e4aa6c")]
const DARKHIDE := [Color("34201a"), Color("4c3024"), Color("66402c"), Color("7c5038"), Color("906046")]
const DARK := Color("241a1c")
# the Telchines, as their lair has them (models/grown/telchines_lair.gd)
const WET := [Color("56506e"), Color("868ca4"), Color("b0bac8"), Color("d2dce6"), Color("eaf2f8")]  # their skin, before its colour
const PATINA := [Color("28504c"), Color("36695f"), Color("488576"), Color("629f8c"), Color("86bba5")]
const KELP := [Color("1c2c2c"), Color("273f38"), Color("345444"), Color("48694a"), Color("667f50")]
const SHELL := [Color("8f7078"), Color("b8939a"), Color("d8b8b2"), Color("ead2c4"), Color("f4e6d6")]
const BONE := [Color("7d766c"), Color("9d9585"), Color("bab19d"), Color("cec6b0"), Color("dcd5c0")]
const GOLDEYE := Color("f6e27a")

static var rig: Rig
static var _meshes := {}


static func the_rig() -> Rig:
	if rig == null:
		rig = Rig.new([["root", -1, Vector3(0, HIP, 0), false], ["torso", 0, Vector3(0, 0.01, 0), false], ["head", 1, Vector3(0, NECK, 0), false],
			["ur", 1, SHOULDER * Vector3(-1, 1, 1), false], ["fr", 3, Vector3(0, -ARM, 0), false], ["ul", 1, SHOULDER, false], ["fl", 5, Vector3(0, -ARM, 0), false],
			["tr", 0, Vector3(-0.045, 0, 0), false], ["sr", 7, Vector3(0, -THIGH, 0), false], ["tl", 0, Vector3(0.045, 0, 0), false], ["sl", 9, Vector3(0, -THIGH, 0), false],
			["wr", 4, Vector3(0, -ARM, 0), true], ["wl", 6, Vector3(0, -ARM, 0), true], ["cape", 1, Vector3(0, 0.18, -0.07), false]])
		_moves(rig)
	return rig


# --- poses ----------------------------------------------------------------------------------

## An arm: how far it is raised to the front, away from the side, turned round the body, and the elbow bent.
static func _r(raise: float, out: float, bend: float, yaw := 0.0) -> Dictionary:
	return {"ur": Vector3(-raise, yaw, -out), "fr": Vector3(-bend, 0, 0)}


static func _l(raise: float, out: float, bend: float, yaw := 0.0) -> Dictionary:
	return {"ul": Vector3(-raise, yaw, out), "fl": Vector3(-bend, 0, 0)}


## Both legs: each thigh to the front, each knee bent. The body comes down as far as the legs are bent.
static func _legs(tr: float, sr: float, tl: float, sl: float, wide := 0.0, hop := 0.0) -> Dictionary:
	var deep := maxf(THIGH * cos(tr) + SHIN * cos(tr - sr), THIGH * cos(tl) + SHIN * cos(tl - sl))
	return {"tr": Vector3(-tr, 0, -wide), "sr": Vector3(sr, 0, 0), "tl": Vector3(-tl, 0, wide), "sl": Vector3(sl, 0, 0),
		"root": [Vector3.ZERO, Vector3(0, deep - HIP + hop, 0)]}


static func _with(parts: Array) -> Dictionary:
	var out := {}
	for p: Dictionary in parts:
		out.merge(p, true)
	return out


## Legs in a stride: `amp` how far they swing, `knee` how high the foot is lifted, `hop` off the ground in a run.
static func _gait(t: float, amp: float, knee: float, hop := 0.0) -> Dictionary:
	var p := t * TAU
	return _legs(sin(p) * amp, 0.12 + knee * maxf(0.0, cos(p)), -sin(p) * amp, 0.12 + knee * maxf(0.0, -cos(p)), 0.0, hop * absf(sin(p)))


static func _turned(d: Dictionary, root: Vector3, shift := Vector3.ZERO) -> Dictionary:
	var was: Variant = d.get("root", Vector3.ZERO)
	var r: Array = was if was is Array else [was, Vector3.ZERO]
	d["root"] = [r[0] + root, r[1] + shift]
	return d


const BRACED := [0.45, 0.35, -0.35, 0.3]  # the left foot behind


## How somebody with this weapon stands ready, the weapon to the front: "spear" with a shield, "sword" with one, "pole"
## in both hands, "bow".
static func _guard(arms: String, breath := 0.0) -> Dictionary:
	var legs := _legs(-0.3, 0.32, 0.42, 0.34 + breath * 0.05, 0.1)
	match arms:
		"spear":
			return _with([legs, {"torso": Vector3(0.12, 0.25, 0), "head": Vector3(0, -0.2, 0)}, _l(0.95, 0.2, 1.05, -0.3), _r(-0.35 + breath * 0.06, 0.35, 1.45),
				{"wr": Vector3(1.32 + breath * 0.03, 0.08, 0), "wl": Vector3(0, 0.12, 0), "cape": Vector3(-0.15, 0, 0)}])
		"sword":
			return _with([legs, {"torso": Vector3(0.18, 0.3, 0), "head": Vector3(0, -0.25, 0)}, _l(0.9, 0.25, 1.1, -0.3), _r(0.35 + breath * 0.08, 0.5, 1.5),
				{"wr": Vector3(0.35, 0, -0.35), "wl": Vector3(0, 0.1, 0)}])
		"pole":
			return _with([legs, {"torso": Vector3(0.1, -0.45, 0), "head": Vector3(0, 0.4, 0)}, _l(0.8, 0.0, 0.7, -0.5), _r(0.15 + breath * 0.05, 0.25, 1.5),
				{"wr": Vector3(1.18, 0.12, 0)}])
	return _with([_legs(0.1, 0.12, -0.12, 0.12, 0.08), {"torso": Vector3(0.05, 0, 0)}, _l(0.45, 0.15, 0.8), _r(0.2, 0.15, 0.6), {"wr": [Vector3(2.7, 0, 0), Vector3.ZERO, 1.0], "wl": Vector3(0.2, 0, 0)}])


## At ease: the weapon upright beside him, breathing, looking round.
static func _ease(arms: String, t: float) -> Dictionary:
	var br := sin(t * TAU * 2.0)
	var look := sin(t * TAU) * 0.55 * smoothstep(0.2, 0.6, absf(sin(t * TAU)))
	var d := _with([_legs(0.05, 0.08, -0.05, 0.08, 0.06), {"torso": Vector3(0.02 + br * 0.015, 0, sin(t * TAU) * 0.03), "head": Vector3(0.02, look, 0), "cape": Vector3(-0.06 + br * 0.03, 0, 0)}])
	match arms:
		"spear": d.merge(_with([_r(0.3, 0.3, 0.95), _l(0.25, 0.18, 1.0), {"wr": Vector3(0.04, 0, -0.06), "wl": Vector3(0, 0.35, 0)}]), true)
		"pole": d.merge(_with([_r(0.35, 0.3, 1.0), _l(0.0, 0.12, 0.2), {"wr": Vector3(0.03, 0, -0.05)}]), true)
		"sword": d.merge(_with([_r(-0.05, 0.18, 0.25), _l(0.2, 0.18, 0.9), {"wr": Vector3(2.5, 0, 0), "wl": Vector3(0, 0.35, 0)}]), true)
		"bow": d.merge(_with([_r(0.0, 0.15, 0.2), _l(0.25, 0.2, 0.5), {"wr": [Vector3(2.9, 0, 0), Vector3.ZERO, 1.0], "wl": Vector3(0.25, 0.4, 0)}]), true)
		_: d.merge(_with([_r(0.03 + br * 0.02, 0.12, 0.2), _l(0.03 + br * 0.02, 0.12, 0.2), {"wr": Vector3(0.3, 0, 0)}]), true)
	return d


## On the march (or, `fast`, at a run) with the weapon.
static func _march(arms: String, t: float, fast: bool) -> Dictionary:
	var s := sin(t * TAU)
	var d := _gait(t, 0.95 if fast else 0.6, 1.35 if fast else 0.75, 0.035 if fast else 0.0)
	d.merge({"torso": Vector3(0.3 if fast else 0.08, s * 0.16, 0), "head": Vector3(-0.2 if fast else 0.0, -s * 0.12, 0), "cape": Vector3(-0.75 + absf(s) * 0.25 if fast else -0.25 + absf(s) * 0.12, 0, 0)}, true)
	match arms:
		"spear": d.merge(_with([_r(0.1 - s * 0.1, 0.35, 1.5), _l(0.7, 0.2, 1.15, -0.2), {"wr": Vector3(0.95 if fast else 0.18, 0, -0.05), "wl": Vector3(0, 0.2, 0)}]), true)
		"pole": d.merge(_with([_r(0.1 - s * 0.1, 0.3, 1.4), _l(0.7 if fast else s * 0.5, 0.05, 0.9, -0.4 if fast else 0.0), {"wr": Vector3(0.8 if fast else 0.2, 0, -0.05)}]), true)
		"sword": d.merge(_with([_r(-s * 0.8, 0.25, 1.1), _l(0.55, 0.25, 1.15, -0.2), {"wr": Vector3(0.7 - s * 0.4, 0, -0.2), "wl": Vector3(0, 0.25, 0)}]), true)
		"bow": d.merge(_with([_r(-s * 0.7, 0.15, 0.9), _l(0.3 + s * 0.35, 0.15, 0.7), {"wr": [Vector3(2.2, 0, 0), Vector3.ZERO, 1.0], "wl": Vector3(0.9, 0.2, 0)}]), true)
		_: d.merge(_with([_r(-s * (0.95 if fast else 0.6), 0.1, 1.2 if fast else 0.35), _l(s * (0.95 if fast else 0.6), 0.1, 1.2 if fast else 0.35), {"wr": Vector3(0.4, 0, 0)}]), true)
	return d


## Running for his life: bent low, arms flying, the weapon trailing, now and then a look over the shoulder.
static func _moves(r: Rig) -> void:
	for arms: String in ["none", "spear", "sword", "pole", "bow"]:
		var a := "_" + arms
		r.add("ease" + a, 5.0, 30, true, func(t: float) -> Dictionary: return _ease(arms, t))
		r.add("walk" + a, 0.72, 16, true, func(t: float) -> Dictionary: return _march(arms, t, false))
		r.add("run" + a, 0.5, 14, true, func(t: float) -> Dictionary: return _march(arms, t, true))
		if arms != "none":
			r.add("guard" + a, 1.6, 12, true, func(t: float) -> Dictionary: return _guard(arms, sin(t * TAU)))
			_fighting(r, arms)
	# --- going down, whatever he carries
	var flat := -HIP + 0.075
	var limp := _with([_l(1.4, 1.1, 0.5), _r(1.9, 0.9, 0.4), {"wl": Vector3(-1.45, 0.4, 0), "wr": Vector3(1.55, -0.9, 0), "cape": Vector3(0.1, 0, 0)}])
	var knees := _with([_legs(0.25, 1.75, 0.05, 1.6, 0.12), {"torso": Vector3(0.45, 0.1, 0.05), "head": Vector3(0.5, 0, 0)}, _l(0.3, 0.2, 0.7), _r(0.6, 0.0, 1.7), {"wr": Vector3(1.9, 0.5, 0), "wl": Vector3(-0.5, 0.4, 0)}])
	r.add("die_back", 0.85, 18, false, func(t: float) -> Dictionary: return Rig.between([[0.0, _guard("sword")],
		[0.3, _turned(_with([_legs(0.5, 0.9, -0.1, 0.9, 0.1), {"torso": Vector3(-0.55, 0.2, 0), "head": Vector3(-0.6, 0, 0)}, _l(1.6, 0.9, 0.5), _r(1.9, 0.8, 0.4), {"wr": Vector3(-0.4, 0, -0.6), "wl": Vector3(-0.6, 0.6, 0)}]), Vector3(-0.45, 0, 0))],
		[0.72, _turned(_with([{"tr": Vector3(-0.5, 0, -0.25), "sr": Vector3(0.7, 0, 0), "tl": Vector3(-0.15, 0, 0.2), "sl": Vector3(0.25, 0, 0)}, limp]), Vector3(-1.62, 0.15, 0), Vector3(0, flat, -0.2))],
		[1.0, _turned(_with([{"tr": Vector3(-0.3, 0, -0.3), "sr": Vector3(0.45, 0, 0), "tl": Vector3(0.0, 0, 0.25), "sl": Vector3(0.05, 0, 0), "head": Vector3(-0.1, 0.6, 0)}, limp]), Vector3(-1.57, 0.15, 0), Vector3(0, flat - 0.015, -0.22))]], t))
	r.add("die_front", 1.25, 22, false, func(t: float) -> Dictionary: return Rig.between([[0.0, _guard("sword")], [0.3, knees], [0.52, _with([knees, {"torso": Vector3(0.65, 0.1, 0.1), "head": Vector3(0.7, 0.1, 0)}])],
		[0.82, _turned(_with([{"tr": Vector3(0.1, 0, -0.15), "sr": Vector3(0.5, 0, 0), "tl": Vector3(-0.1, 0, 0.2), "sl": Vector3(0.2, 0, 0), "head": Vector3(-0.35, 0.8, 0)}, _l(2.4, 0.5, 0.7), _r(1.7, 0.9, 0.9), {"wl": Vector3(1.5, 0.5, 0), "wr": Vector3(1.6, 0.8, 0)}]), Vector3(1.6, 0, 0), Vector3(0, flat, 0.16))],
		[1.0, _turned(_with([{"tr": Vector3(0.05, 0, -0.18), "sr": Vector3(0.25, 0, 0), "tl": Vector3(-0.05, 0, 0.22), "sl": Vector3(0.05, 0, 0), "head": Vector3(-0.35, 0.9, 0)}, _l(2.4, 0.6, 0.6), _r(1.7, 1.0, 0.8), {"wl": Vector3(1.55, 0.5, 0), "wr": Vector3(1.58, 0.9, 0)}]), Vector3(1.57, 0, 0), Vector3(0, flat - 0.01, 0.18))]], t))
	r.add("die_side", 1.1, 20, false, func(t: float) -> Dictionary: return Rig.between([[0.0, _guard("sword")],
		[0.32, _with([_legs(0.6, 1.2, 0.1, 1.3, 0.1), {"torso": Vector3(0.35, 0.5, -0.4), "head": Vector3(0.3, 0.3, -0.3)}, _l(0.5, 0.1, 1.6), _r(0.9, 0.6, 0.6), {"wr": Vector3(1.8, 0.9, 0), "wl": Vector3(-0.6, 0.9, 0)}])],
		[0.75, _turned(_with([{"tr": Vector3(-0.9, 0, 0), "sr": Vector3(1.2, 0, 0), "tl": Vector3(-0.35, 0, 0.1), "sl": Vector3(0.8, 0, 0), "torso": Vector3(0.3, 0, 0), "head": Vector3(0.2, 0, -0.2)}, _l(0.9, 0.0, 1.3), _r(1.6, 0.4, 0.5), {"wr": Vector3(1.57, 1.3, 0), "wl": Vector3(-1.3, 0.9, 0)}]), Vector3(0, 0.2, -1.6), Vector3(0.1, flat + 0.01, 0))],
		[1.0, _turned(_with([{"tr": Vector3(-0.75, 0, 0), "sr": Vector3(1.0, 0, 0), "tl": Vector3(-0.2, 0, 0.1), "sl": Vector3(0.6, 0, 0), "torso": Vector3(0.2, 0, 0), "head": Vector3(0.1, 0, -0.35)}, _l(0.7, 0.0, 1.0), _r(1.7, 0.3, 0.4), {"wr": Vector3(1.57, 1.4, 0), "wl": Vector3(-1.45, 0.9, 0)}]), Vector3(0, 0.25, -1.57), Vector3(0.12, flat + 0.005, 0))]], t))
	r.add("die_spin", 1.0, 20, false, func(t: float) -> Dictionary: return Rig.between([[0.0, _guard("sword")],
		[0.35, _turned(_with([_legs(0.4, 0.5, -0.3, 0.7, 0.2), {"torso": Vector3(-0.2, 0.9, 0.2), "head": Vector3(-0.3, 0.7, 0)}, _l(1.5, 1.3, 0.2), _r(1.4, 1.4, 0.2), {"wr": Vector3(1.2, 1.8, 0), "wl": Vector3(-0.4, 1.4, 0)}]), Vector3(0, 1.6, 0))],
		[0.78, _turned(_with([{"tr": Vector3(-0.2, 0, -0.35), "sr": Vector3(0.5, 0, 0), "tl": Vector3(0.1, 0, 0.35), "sl": Vector3(0.3, 0, 0), "head": Vector3(-0.3, -0.8, 0)}, _l(2.1, 1.0, 0.3), _r(1.5, 1.3, 0.2), {"wr": Vector3(1.57, 2.2, 0), "wl": Vector3(1.5, 1.4, 0)}]), Vector3(1.62, 2.7, 0), Vector3(0.05, flat, -0.18))],
		[1.0, _turned(_with([{"tr": Vector3(-0.1, 0, -0.35), "sr": Vector3(0.3, 0, 0), "tl": Vector3(0.05, 0, 0.35), "sl": Vector3(0.1, 0, 0), "head": Vector3(-0.3, -0.9, 0)}, _l(2.1, 1.0, 0.3), _r(1.5, 1.3, 0.2), {"wr": Vector3(1.57, 2.2, 0), "wl": Vector3(1.55, 1.4, 0)}]), Vector3(1.57, 2.7, 0), Vector3(0.05, flat - 0.01, -0.2))]], t))
	r.add("knocked", 2.0, 30, false, func(t: float) -> Dictionary: return Rig.between([[0.0, _guard("sword")],
		[0.13, _turned(_with([{"tr": Vector3(-1.0, 0, -0.2), "sr": Vector3(0.6, 0, 0), "tl": Vector3(-0.7, 0, 0.2), "sl": Vector3(0.9, 0, 0)}, limp]), Vector3(-1.1, 0, 0), Vector3(0, 0.05, -0.15))],
		[0.26, _turned(_with([{"tr": Vector3(-0.5, 0, -0.25), "sr": Vector3(0.7, 0, 0), "tl": Vector3(-0.15, 0, 0.2), "sl": Vector3(0.25, 0, 0)}, limp]), Vector3(-1.6, 0, 0), Vector3(0, flat, -0.3))],
		[0.5, _turned(_with([{"tr": Vector3(-0.5, 0, -0.25), "sr": Vector3(0.7, 0, 0), "tl": Vector3(-0.15, 0, 0.2), "sl": Vector3(0.25, 0, 0)}, limp]), Vector3(-1.57, 0, 0), Vector3(0, flat, -0.3))],
		[0.72, _turned(_with([{"tr": Vector3(-1.9, 0, -0.1), "sr": Vector3(2.0, 0, 0), "tl": Vector3(-1.5, 0, 0.1), "sl": Vector3(2.0, 0, 0), "torso": Vector3(0.7, 0, 0)}, _l(-0.5, 0.4, 0.2), _r(-0.5, 0.4, 0.2), {"wr": Vector3(1.5, 0, 0), "wl": Vector3(-0.8, 0, 0)}]), Vector3(-0.35, 0, 0), Vector3(0, -HIP + 0.1, -0.12))],
		[0.88, _with([_legs(0.9, 1.4, -0.2, 1.4), {"torso": Vector3(0.6, 0, 0)}, _l(0.6, 0.2, 0.6), _r(0.4, 0.2, 0.6), {"wr": Vector3(1.2, 0, 0)}])], [1.0, _guard("sword")]], t))
	_civil(r)


## What a man with this weapon does in a fight. The blow lands at STRIKE of a stab or slash, the arrow leaves at LOOSE.
const STRIKE := 0.46
const LOOSE := 0.55


static func _fighting(r: Rig, arms: String) -> void:
	var a := "_" + arms
	var g := _guard(arms)
	var hurt := _with([g, _legs(0.1, 0.5, -0.3, 0.7, 0.1), {"torso": Vector3(-0.35, -0.35, 0.15), "head": Vector3(-0.4, 0.2, 0.2)}])
	r.add("hurt" + a, 0.45, 10, false, func(t: float) -> Dictionary: return Rig.between([[0.0, g], [0.25, _turned(hurt.duplicate(), Vector3(-0.15, 0, 0), Vector3(0, 0, -0.05))], [1.0, g]], t))
	var up := _guard(arms)
	match arms:
		"spear", "sword": up.merge(_with([_legs(-0.2, 0.75, 0.4, 0.8, 0.12), _l(1.45, 0.05, 0.95, -0.35), {"torso": Vector3(-0.05, 0.05, 0), "wl": Vector3(-0.35, 0, 0)}]), true)
		_: up.merge(_with([_legs(-0.4, 0.7, 0.1, 0.8, 0.1), {"torso": Vector3(-0.3, 0.3, 0), "wr": Vector3(0.3, 0, 1.1)}]), true)
	r.add("block" + a, 0.5, 10, false, func(t: float) -> Dictionary: return Rig.between([[0.0, g], [0.22, up], [0.5, _turned(up.duplicate(), Vector3(-0.08, 0, 0), Vector3(0, 0, -0.03))], [1.0, g]], t))
	var glad := _with([_legs(0.1, 0.1, -0.1, 0.1, 0.15), _r(2.9, 0.15, 0.15), _l(1.2, 0.5, 1.2), {"head": Vector3(-0.35, 0, 0), "torso": Vector3(-0.12, 0, 0), "wr": Vector3(0.0, 0, 0), "wl": Vector3(-0.3, 0.3, 0)}])
	var low := _with([_legs(0.3, 0.7, 0.2, 0.7, 0.15), _r(1.9, 0.3, 1.0), _l(0.8, 0.4, 1.2), {"torso": Vector3(0.15, 0, 0), "wr": Vector3(0.25, 0, -0.1), "wl": Vector3(0, 0.3, 0)}])
	r.add("cheer" + a, 0.8, 14, true, func(t: float) -> Dictionary: return Rig.between([[0.0, low], [0.35, _turned(glad.duplicate(), Vector3.ZERO, Vector3(0, 0.07, 0))], [0.6, glad], [1.0, low]], t))
	var fwd := _legs(-0.75, 0.25, 0.95, 0.75, 0.05)  # a lunge
	match arms:
		"spear":
			var high := _with([g, _legs(-0.35, 0.3, 0.3, 0.3, 0.1), _r(2.3, 0.5, 1.5), {"torso": Vector3(-0.1, -0.55, 0), "head": Vector3(0, 0.5, 0), "wr": Vector3(1.66, 0.05, 0)}])
			var down := _with([g, fwd, _r(2.0, 0.1, 0.25), {"torso": Vector3(0.4, 0.55, 0), "head": Vector3(-0.2, -0.5, 0), "wr": Vector3(1.7, 0, 0), "move": [0.0, Vector3(0, 0, 0.12)]}])
			r.add("hit1" + a, 0.8, 18, false, func(t: float) -> Dictionary: return Rig.between([[0.0, g], [0.3, high], [0.46, down], [0.56, down], [1.0, g]], t))
			var pull := _with([g, _legs(-0.45, 0.4, 0.3, 0.35, 0.1), _r(-1.0, 0.4, 1.9), {"torso": Vector3(0.05, -0.35, 0), "head": Vector3(0, 0.3, 0), "wr": Vector3(1.45, 0.05, 0)}])
			var push := _with([g, fwd, _r(1.15, 0.2, 0.3), {"torso": Vector3(0.3, 0.65, 0), "head": Vector3(-0.1, -0.6, 0), "wr": Vector3(1.5, 0, 0), "move": [0.0, Vector3(0, 0, 0.12)]}])
			r.add("hit2" + a, 0.7, 16, false, func(t: float) -> Dictionary: return Rig.between([[0.0, g], [0.28, pull], [0.46, push], [0.56, push], [1.0, g]], t))
		"sword":
			var over := _with([g, _legs(-0.3, 0.3, 0.3, 0.3, 0.1), _r(2.7, 0.5, 1.3), {"torso": Vector3(-0.25, -0.5, 0), "head": Vector3(0.1, 0.4, 0), "wr": Vector3(-0.75, 0, -0.2)}])
			var cut := _with([g, fwd, _r(0.95, -0.1, 0.35), {"torso": Vector3(0.5, 0.6, 0), "head": Vector3(-0.2, -0.5, 0), "wr": Vector3(2.0, 0.2, 0), "move": [0.0, Vector3(0, 0, 0.14)]}])
			r.add("hit1" + a, 0.75, 18, false, func(t: float) -> Dictionary: return Rig.between([[0.0, g], [0.3, over], [0.46, cut], [0.58, cut], [1.0, g]], t))
			var side := _with([g, _legs(-0.3, 0.4, 0.2, 0.3, 0.12), _r(1.3, 1.4, 0.7), {"torso": Vector3(0.05, -0.9, 0), "head": Vector3(0, 0.8, 0), "wr": Vector3(1.3, -1.9, 0)}])
			var across := _with([g, fwd, _r(1.35, -0.6, 0.3), {"torso": Vector3(0.25, 0.9, 0), "head": Vector3(0, -0.8, 0), "wr": Vector3(1.5, 0.9, 0), "move": [0.0, Vector3(0, 0, 0.12)]}])
			r.add("hit2" + a, 0.7, 18, false, func(t: float) -> Dictionary: return Rig.between([[0.0, g], [0.3, side], [0.5, across], [0.6, across], [1.0, g]], t))
		"pole":
			var heave := _with([g, _legs(-0.3, 0.3, 0.3, 0.3, 0.1), _r(2.4, 0.2, 1.0), _l(2.2, 0.0, 0.8, -0.3), {"torso": Vector3(-0.3, -0.3, 0), "head": Vector3(0.1, 0.2, 0), "wr": Vector3(-0.35, 0, 0)}])
			var chop := _with([g, fwd, _r(0.85, 0.0, 0.4), _l(1.15, -0.1, 0.2, -0.4), {"torso": Vector3(0.5, 0.1, 0), "head": Vector3(-0.3, -0.1, 0), "wr": Vector3(1.75, 0, 0), "move": [0.0, Vector3(0, 0, 0.1)]}])
			r.add("hit1" + a, 0.9, 20, false, func(t: float) -> Dictionary: return Rig.between([[0.0, g], [0.32, heave], [0.46, chop], [0.6, chop], [1.0, g]], t))
			var pull := _with([g, _legs(-0.45, 0.4, 0.3, 0.35, 0.1), _r(-0.9, 0.3, 1.9), {"torso": Vector3(0.05, -0.75, 0), "head": Vector3(0, 0.7, 0), "wr": Vector3(1.4, 0.1, 0)}])
			var push := _with([g, fwd, _r(1.0, 0.1, 0.5), _l(1.4, 0.0, 0.2, -0.3), {"torso": Vector3(0.35, 0.2, 0), "head": Vector3(-0.2, -0.2, 0), "wr": Vector3(1.48, 0, 0), "move": [0.0, Vector3(0, 0, 0.12)]}])
			r.add("hit2" + a, 0.75, 16, false, func(t: float) -> Dictionary: return Rig.between([[0.0, g], [0.28, pull], [0.46, push], [0.56, push], [1.0, g]], t))
		"bow":
			var stand := _with([_legs(-0.2, 0.15, 0.28, 0.18, 0.12), {"torso": Vector3(-0.06, -0.85, 0), "head": Vector3(0, 0.8, 0)}, _l(1.5, 0.0, 0.05, 0.85), {"wl": Vector3(0.0, 0, 0.1)}])
			var nock := _with([stand, _r(1.25, -0.2, 0.75, 0.75), {"wr": [Vector3(1.52, 0, 0), Vector3.ZERO, 1.0]}])
			var full := _with([stand, _r(1.5, 0.75, 2.15, 0.4), {"wr": [Vector3(1.47, 0, 0), Vector3.ZERO, 1.0]}])
			var gone := _with([stand, _r(1.4, 1.2, 1.6, 0.2), {"wr": [Vector3(1.47, 0, 0), Vector3.ZERO, 0.0], "wl": Vector3(0.45, 0, 0.1)}])
			var fetch := _with([stand, _r(2.8, 0.3, 2.2), {"torso": Vector3(0, -0.4, 0), "head": Vector3(0, 0.4, 0), "wr": [Vector3(0.2, 0, 0), Vector3.ZERO, 0.0]}])
			var held := _with([stand, _r(2.2, 0.3, 1.4), {"wr": [Vector3(0.7, 0, 0), Vector3.ZERO, 1.0]}])
			r.add("hit1" + a, 1.7, 34, false, func(t: float) -> Dictionary: return Rig.between([[0.0, nock], [0.28, full], [0.55, full], [0.575, gone], [0.68, gone], [0.8, fetch], [0.81, _with([fetch, {"wr": [Vector3(0.2, 0, 0), Vector3.ZERO, 1.0]}])], [0.9, held], [1.0, nock]], t))
			var hack := _with([_guard("sword"), _r(2.4, 0.4, 1.1), {"wr": [Vector3(-0.3, 0, 0), Vector3.ZERO, 1.0], "wl": Vector3(-0.4, 0, 0.4)}, _l(2.2, 0.5, 0.6)])
			var bash := _with([_guard("sword"), fwd, _r(0.3, 0.4, 0.8), _l(1.0, 0.0, 0.2, -0.3), {"torso": Vector3(0.4, -0.3, 0), "wl": Vector3(1.6, 0, 0), "wr": [Vector3(1.8, 0, 0), Vector3.ZERO, 1.0]}])
			r.add("hit2" + a, 0.8, 16, false, func(t: float) -> Dictionary: return Rig.between([[0.0, g], [0.3, hack], [0.46, bash], [0.58, bash], [1.0, g]], t))  # caught up close he hits out with the bow


## Everyday work, and what the crew of a war machine does.
static func _civil(r: Rig) -> void:
	var apart := _legs(-0.3, 0.3, 0.35, 0.35, 0.1)
	var chop := func(t: float) -> Dictionary: return Rig.between([[0.0, _with([apart, _r(0.9, -0.1, 0.35), _l(0.95, -0.2, 0.3), {"torso": Vector3(0.45, 0.15, 0), "head": Vector3(-0.1, 0, 0), "wr": Vector3(1.75, 0.1, 0)}])],
		[0.55, _with([_legs(-0.2, 0.15, 0.2, 0.15, 0.1), _r(2.7, 0.1, 0.9), _l(2.5, 0.0, 1.0), {"torso": Vector3(-0.25, -0.15, 0), "head": Vector3(0.2, 0, 0), "wr": Vector3(-0.7, 0, 0)}])],
		[0.66, _with([_legs(-0.2, 0.15, 0.2, 0.15, 0.1), _r(2.7, 0.1, 0.9), _l(2.5, 0.0, 1.0), {"torso": Vector3(-0.28, -0.15, 0), "head": Vector3(0.2, 0, 0), "wr": Vector3(-0.8, 0, 0)}])],
		[0.84, _with([apart, _r(0.8, -0.1, 0.25), _l(0.85, -0.2, 0.2), {"torso": Vector3(0.55, 0.15, 0), "head": Vector3(-0.1, 0, 0), "wr": Vector3(1.95, 0.1, 0)}])], [1.0, _with([apart, _r(0.9, -0.1, 0.35), _l(0.95, -0.2, 0.3), {"torso": Vector3(0.45, 0.15, 0), "head": Vector3(-0.1, 0, 0), "wr": Vector3(1.75, 0.1, 0)}])]], t)
	r.add("chop", 1.25, 24, true, chop)
	r.add("dig", 1.7, 26, true, chop)
	r.add("hammer", 0.8, 16, true, func(t: float) -> Dictionary: return Rig.between([[0.0, _with([apart, _r(0.75, 0.0, 0.8), _l(0.9, 0.1, 0.6), {"torso": Vector3(0.35, 0, 0), "wr": Vector3(1.6, 0, 0)}])],
		[0.5, _with([apart, _r(1.9, 0.2, 1.7), _l(0.9, 0.1, 0.6), {"torso": Vector3(0.2, -0.15, 0), "wr": Vector3(0.1, 0, 0)}])], [0.75, _with([apart, _r(0.7, 0.0, 0.7), _l(0.9, 0.1, 0.6), {"torso": Vector3(0.4, 0, 0), "wr": Vector3(1.75, 0, 0)}])],
		[1.0, _with([apart, _r(0.75, 0.0, 0.8), _l(0.9, 0.1, 0.6), {"torso": Vector3(0.35, 0, 0), "wr": Vector3(1.6, 0, 0)}])]], t))
	r.add("harvest", 1.5, 22, true, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		return _with([_legs(-0.35, 0.7, 0.45, 0.75, 0.12), {"torso": Vector3(0.95, s * 0.35, 0), "head": Vector3(-0.35, 0, 0)}, _r(0.9, 0.2 - s * 0.6, 0.4), _l(1.1, 0.25, 0.3), {"wr": Vector3(1.8, -s * 1.1, 0)}]))
	r.add("stir", 2.2, 24, true, func(t: float) -> Dictionary:
		var p := t * TAU
		return _with([_legs(-0.12, 0.2, 0.15, 0.2, 0.12), {"torso": Vector3(0.25 + cos(p) * 0.08, sin(p) * 0.18, 0), "head": Vector3(0.15, 0, 0)}, _r(1.1 + cos(p) * 0.25, -0.1 - sin(p) * 0.3, 0.9), _l(1.15 + cos(p) * 0.25, -0.1 + sin(p) * 0.3, 0.8), {"wr": Vector3(2.75 + cos(p) * 0.22, 0, sin(p) * 0.25)}]))
	for load_: String in ["carry", "sweep"]:  # up and down in front of the building, a step to each side
		r.add(load_, 7.8, 104, true, func(t: float) -> Dictionary:
			var x := sin(t * TAU) * 0.5
			var side := cos(t * TAU)
			var yaw := (1.0 if side > 0.0 else -1.0) * minf(1.0, absf(side) * 6.0) * PI / 2  # he turns at the ends
			var d := _march("none", fposmod(t * 11.0, 1.0), false)
			d["move"] = [yaw, Vector3(x, 0, 0)]
			if load_ == "carry":
				d.merge(_with([_r(0.85, 0.05, 0.65), _l(0.85, 0.05, 0.65)]), true)
				d["torso"] = Vector3(-0.08, 0, 0)
			else:
				var s := sin(t * TAU * 6.0)
				d.merge(_with([_r(0.6 + s * 0.2, 0.0, 0.9), _l(0.9 + s * 0.2, -0.1, 0.6), {"torso": Vector3(0.25, s * 0.2, 0), "wr": Vector3(2.55, 0, s * 0.35)}]), true)
			return d)
	r.add("haul", 0.76, 16, true, func(t: float) -> Dictionary: return _with([_march("none", t, false), {"torso": Vector3(0.28, sin(t * TAU) * 0.08, 0.06), "head": Vector3(-0.1, 0, 0.15)}, _r(2.5, 0.35, 1.3)]))
	r.add("pray", 4.0, 24, true, func(t: float) -> Dictionary:
		var s := sin(t * TAU) * 0.12
		return _with([_legs(0.05, 0.08, -0.05, 0.08, 0.06), {"torso": Vector3(-0.1 + s * 0.4, 0, 0), "head": Vector3(-0.3 + s, 0, 0)}, _r(2.4 + s, 0.45, 0.35), _l(2.4 + s, 0.45, 0.35)]))
	r.add("wave", 1.2, 16, true, func(t: float) -> Dictionary: return _with([_ease("none", 0.0), _r(2.6, 0.4 + sin(t * TAU) * 0.35, 0.4)]))
	r.add("write", 2.4, 24, true, func(t: float) -> Dictionary: return _with([_legs(0.05, 0.1, -0.05, 0.1, 0.06), {"torso": Vector3(0.15, 0, 0), "head": Vector3(0.45, sin(t * TAU) * 0.12, 0)}, _l(0.75, 0.0, 1.25, -0.4), _r(0.8, 0.05, 1.2 + sin(t * TAU * 4.0) * 0.08, 0.35 + sin(t * TAU) * 0.15), {"wr": Vector3(0.6, 0.2, 0)}]))
	r.add("exercise", 1.4, 24, true, func(t: float) -> Dictionary: return Rig.between([[0.0, _with([_legs(0.7, 1.3, 0.7, 1.3, 0.1), {"torso": Vector3(0.5, 0, 0)}, _r(-0.4, 0.2, 0.3), _l(-0.4, 0.2, 0.3)])],
		[0.35, _turned(_with([_legs(0.05, 0.1, -0.05, 0.1, 0.35), {"torso": Vector3(-0.1, 0, 0)}, _r(2.9, 0.3, 0.1), _l(2.9, 0.3, 0.1)]), Vector3.ZERO, Vector3(0, 0.2, 0))], [0.6, _with([_legs(0.5, 1.0, 0.5, 1.0, 0.2), {"torso": Vector3(0.3, 0, 0)}, _r(1.2, 0.6, 0.3), _l(1.2, 0.6, 0.3)])],
		[1.0, _with([_legs(0.7, 1.3, 0.7, 1.3, 0.1), {"torso": Vector3(0.5, 0, 0)}, _r(-0.4, 0.2, 0.3), _l(-0.4, 0.2, 0.3)])]], t))
	r.add("push", 0.9, 16, true, func(t: float) -> Dictionary: return _with([_march("none", t, false), {"torso": Vector3(0.6, sin(t * TAU) * 0.08, 0), "head": Vector3(-0.4, 0, 0)}, _r(1.9, 0.05, 0.35), _l(1.9, 0.05, 0.35)]))
	r.add("crank", 1.0, 16, true, func(t: float) -> Dictionary:
		var p := t * TAU
		return _with([_legs(-0.2, 0.5, 0.35, 0.55, 0.12), {"torso": Vector3(0.45 + sin(p) * 0.12, 0, 0), "head": Vector3(-0.2, 0, 0)}, _r(1.1 + sin(p) * 0.4, 0.0, 0.7 + cos(p) * 0.35), _l(1.1 + sin(p) * 0.4, 0.0, 0.7 + cos(p) * 0.35)]))
	# the ropes of the trebuchet: up with them, then all together down
	var reach := _with([_legs(0.0, 0.05, 0.0, 0.05, 0.1), _r(2.95, 0.05, 0.1), _l(2.95, 0.05, 0.1), {"head": Vector3(-0.5, 0, 0), "torso": Vector3(-0.1, 0, 0)}])
	var heave := _with([_legs(0.8, 1.6, 0.7, 1.5, 0.2), _r(1.3, 0.05, 1.5), _l(1.3, 0.05, 1.5), {"head": Vector3(0.2, 0, 0), "torso": Vector3(0.55, 0, 0)}])
	r.add("ropes", 1.5, 26, false, func(t: float) -> Dictionary: return Rig.between([[0.0, reach], [0.3, _turned(reach.duplicate(), Vector3.ZERO, Vector3(0, 0.05, 0))], [0.5, heave], [0.75, heave], [1.0, _ease("none", 0.0)]], t))


# --- bodies ---------------------------------------------------------------------------------

## A closed round body, squashed as `size` says (half its width, height, depth), shaded from its foot to its top.
static func ball(b: Models.Builder, at: Vector3, size: Vector3, ramp: Array, salt: int, sides := 8, rings := 5) -> void:
	var m := K.mass(at.y - size.y * 1.3, at.y + size.y)
	for k in rings:
		for s in sides:
			var q := []
			for e: Vector2 in [Vector2(s, k), Vector2(s + 1, k), Vector2(s + 1, k + 1), Vector2(s, k + 1)]:
				var v := (e.y / rings - 0.5) * PI
				var a := (e.x + 0.5) * TAU / sides
				q.append(at + Vector3(sin(a) * cos(v), sin(v), cos(a) * cos(v)) * size)
			var mid: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
			var n: Vector3 = ((mid - at) / size).normalized()
			if k == 0:
				q = [q[0], q[2], q[3]]
			elif k == rings - 1:
				q = [q[0], q[1], q[2]]
			K.piece(b, q, K.shade(ramp, m, mid.y, n.y, salt + s + k * 9, 0.1), n)


## A tapering tube down from y1 to y0, open at both ends unless capped: limbs, skirts, sleeves.
static func tube(b: Models.Builder, y0: float, y1: float, r0: float, r1: float, ramp: Array, salt: int, sides := 7, flat := 1.0, cap := false) -> void:
	var m := K.mass(y0 - (y1 - y0) * 0.5, y1)
	for s in sides:
		var a := (s + 0.5) * TAU / sides
		var c := (s + 1.5) * TAU / sides
		var p := Vector3(sin(a), 0, cos(a) * flat)
		var q := Vector3(sin(c), 0, cos(c) * flat)
		var n := (p + q).normalized()
		K.piece(b, [p * r0 + Vector3(0, y0, 0), q * r0 + Vector3(0, y0, 0), q * r1 + Vector3(0, y1, 0), p * r1 + Vector3(0, y1, 0)], K.shade(ramp, m, (y0 + y1) * 0.5, 0.0, salt + s, 0.16), n + Vector3(0, 0.15, 0))
		if cap:
			K.piece(b, [Vector3(0, y1, 0), p * r1 + Vector3(0, y1, 0), q * r1 + Vector3(0, y1, 0)], ramp[ramp.size() - 1], Vector3.UP)


static func bar(b: Models.Builder, at: Vector3, size: Vector3, ramp: Array, salt: int, basis := Basis.IDENTITY) -> void:
	K.block(b, Transform3D(basis, at - basis * Vector3(0, size.y * 0.5, 0)), size, ramp, salt, null, 0.1)


const PALE := [Color("9a7058"), Color("c79a78"), Color("e8c6a2"), Color("f6dcbc"), Color("ffeed6")]  # skin before its colour

## What a body is made of. legs: "bare", "sandals", "greaves", "trousers", "boots"; dress: "short", "long", "robe",
## "loin", "linen" (a hoplite's cuirass), "hide" (rows of plates), "vest"; sleeves: how much of the arm is cloth.
static func _body(b: Models.Builder, legs: String, dress: String, sleeves: String, wide := 1.0) -> void:
	var r := the_rig()
	for s: String in ["r", "l"]:
		var thigh := Rig.TRIM if legs == "trousers" else Rig.SKIN
		r.put(b, "t" + s, func() -> void: tube(b, -THIGH - 0.01, 0.01, 0.036, 0.046, GREY if thigh == Rig.TRIM else PALE, 1), thigh)
		r.put(b, "s" + s, func() -> void:
			ball(b, Vector3(0, 0, 0), Vector3(0.036, 0.034, 0.036), GREY if thigh == Rig.TRIM else PALE, 2, 6, 4)
			tube(b, -SHIN + 0.02, 0.0, 0.026, 0.036, GREY if thigh == Rig.TRIM else PALE, 3), thigh)
		r.put(b, "s" + s, func() -> void:
			bar(b, Vector3(0, -SHIN + 0.016, 0.018), Vector3(0.054, 0.032, 0.105), LEATHER, 4)
			if legs == "greaves":
				tube(b, -SHIN + 0.03, 0.012, 0.034, 0.045, BRONZE, 5)
				bar(b, Vector3(0, 0.0, 0.03), Vector3(0.05, 0.04, 0.03), BRONZE, 6)
			elif legs == "boots":
				tube(b, -SHIN + 0.02, -0.03, 0.034, 0.043, LEATHER, 5))
		r.put(b, "u" + s, func() -> void:
			ball(b, Vector3(0, 0, 0), Vector3(0.04, 0.038, 0.04), GREY if sleeves != "none" else PALE, 7, 7, 4)
			tube(b, -ARM - 0.005, 0.0, 0.028, 0.036, GREY if sleeves != "none" else PALE, 8), Rig.CLOTH if sleeves != "none" else Rig.SKIN)
		r.put(b, "f" + s, func() -> void:
			tube(b, -ARM + 0.01, 0.012, 0.024 if sleeves != "wide" else 0.042, 0.03, GREY if sleeves in ["long", "wide"] else PALE, 9), Rig.CLOTH if sleeves in ["long", "wide"] else Rig.SKIN)
		r.put(b, "f" + s, func() -> void: ball(b, Vector3(0, -ARM, 0.004), Vector3(0.029, 0.03, 0.029), PALE, 10, 6, 4), Rig.SKIN)
	var chest := func(ramp: Array, tint: int, grow := 0.0) -> void:
		r.put(b, "torso", func() -> void:
			tube(b, -0.02, 0.12, (0.072 + grow) * wide, (0.094 + grow) * wide, ramp, 11, 8, 0.76)
			tube(b, 0.12, 0.2, (0.094 + grow) * wide, 0.05, ramp, 12, 8, 0.76, true), tint)
	match dress:
		"loin": chest.call(PALE, Rig.SKIN)
		"vest":
			chest.call(PALE, Rig.SKIN)
			r.put(b, "torso", func() -> void:
				for s: float in [-1.0, 1.0]:
					bar(b, Vector3(0.062 * s, 0.085, 0.0), Vector3(0.05, 0.19, 0.165), GREY, 13), Rig.CLOTH)
		_: chest.call(GREY, Rig.CLOTH)
	r.put(b, "head", func() -> void: tube(b, -0.035, 0.03, 0.032, 0.03, PALE, 14, 6), Rig.SKIN)
	match dress:
		"short", "vest", "linen", "hide", "leather":
			r.put(b, "root", func() -> void: tube(b, -0.105, 0.03, 0.108 * wide, 0.074 * wide, GREY, 15, 9, 0.86), Rig.CLOTH)
		"loin":
			r.put(b, "root", func() -> void: tube(b, -0.06, 0.02, 0.088, 0.078, GREY, 15, 8, 0.86), Rig.CLOTH)
		"long":
			r.put(b, "root", func() -> void:
				tube(b, -0.24, -0.08, 0.12, 0.096, GREY, 15, 9, 0.92)
				tube(b, -0.08, 0.03, 0.096, 0.07, GREY, 16, 9, 0.88), Rig.CLOTH)
		"robe":
			r.put(b, "root", func() -> void:
				tube(b, -0.2, 0.03, 0.112, 0.074, GREY, 15, 9, 0.9), Rig.CLOTH)
	if dress != "loin":
		r.put(b, "torso", func() -> void: tube(b, 0.0, 0.028, 0.08 * wide, 0.082 * wide, LEATHER, 17, 8, 0.78))
	if dress == "linen":  # white linen with bronze over the chest, and the flaps under the belt
		r.put(b, "torso", func() -> void:
			tube(b, 0.02, 0.17, 0.083, 0.102, [Color("8f8878"), Color("b8b09c"), Color("d8d0bc"), Color("e8e2d0"), Color("efeadc")], 18, 8, 0.8)
			bar(b, Vector3(0, 0.12, 0.078), Vector3(0.1, 0.06, 0.02), BRONZE, 19)
			for s: float in [-1.0, 1.0]:
				bar(b, Vector3(0.06 * s, 0.19, 0.0), Vector3(0.05, 0.03, 0.15), BRONZE, 20))
		r.put(b, "root", func() -> void:
			for i in 9:
				var a := i * TAU / 9.0
				bar(b, Vector3(sin(a) * 0.1, -0.035, cos(a) * 0.09), Vector3(0.045, 0.085, 0.016), [Color("a49a84"), Color("c8bea6"), Color("dcd4c0"), Color("e8e2d0"), Color("efeadc")], 21 + i, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.18)))
	elif dress == "leather":  # the archers' (user, 2026-12-23): a boiled breastplate, straps over it, flaps below, bracers
		r.put(b, "torso", func() -> void:
			tube(b, 0.02, 0.13, 0.092, 0.115, TAN, 60, 8, 0.8)
			tube(b, 0.13, 0.195, 0.115, 0.07, TAN, 61, 8, 0.8)
			tube(b, 0.0, 0.032, 0.094, 0.097, DARKHIDE, 62, 8, 0.8)
			bar(b, Vector3(0, 0.016, 0.08), Vector3(0.036, 0.036, 0.014), BRONZE, 63)
			bar(b, Vector3(0.0, 0.105, 0.0), Vector3(0.034, 0.21, 0.2), DARKHIDE, 64, Basis(Vector3.BACK, -0.55))  # the strap of the quiver
			for s: float in [-1.0, 1.0]:
				bar(b, Vector3(0.105 * s, 0.182, 0.0), Vector3(0.07, 0.03, 0.115), TAN, 65, Basis(Vector3.BACK, -0.4 * s))
				bar(b, Vector3(0.122 * s, 0.152, 0.0), Vector3(0.06, 0.028, 0.105), DARKHIDE, 66, Basis(Vector3.BACK, -0.8 * s))
				bar(b, Vector3(0.045 * s, 0.13, 0.094), Vector3(0.022, 0.022, 0.012), BRONZE, 67))
		r.put(b, "root", func() -> void:
			for i in 9:
				var a := i * TAU / 9.0
				bar(b, Vector3(sin(a) * 0.1, -0.03, cos(a) * 0.09), Vector3(0.046, 0.08, 0.018), [TAN, DARKHIDE][i % 2], 68 + i, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.18)))
		for s: String in ["r", "l"]:
			r.put(b, "f" + s, func() -> void: tube(b, -ARM + 0.03, -0.015, 0.031, 0.036, TAN, 78))
	elif dress == "hide":
		r.put(b, "torso", func() -> void:
			for k in 4:
				tube(b, 0.01 + k * 0.042, 0.058 + k * 0.042, 0.088 + k * 0.005, 0.085 + k * 0.005, [LEATHER, IRON][k % 2], 22 + k, 8, 0.8)
			for s: float in [-1.0, 1.0]:
				bar(b, Vector3(0.1 * s, 0.17, 0.0), Vector3(0.05, 0.07, 0.1), LEATHER, 26, Basis(Vector3.BACK, -0.45 * s)))


## A head: the face, and hair in a style: "short", "curls", "beard", "bun", "topknot", "bald".
static func _head(b: Models.Builder, hair: String) -> void:
	var r := the_rig()
	var c := Vector3(0, 0.078, 0.004)
	r.put(b, "head", func() -> void: ball(b, c, Vector3(0.06, 0.068, 0.062), PALE, 30, 9, 6), Rig.SKIN)
	r.put(b, "head", func() -> void:
		bar(b, c + Vector3(0, -0.006, 0.062), Vector3(0.018, 0.026, 0.018), PALE, 31), Rig.SKIN)
	r.put(b, "head", func() -> void:
		for s: float in [-1.0, 1.0]:
			bar(b, c + Vector3(0.024 * s, 0.012, 0.056), Vector3(0.015, 0.016, 0.01), [DARK, DARK, DARK, DARK, DARK], 32))
	var cap := [Color("8a8490"), Color("aca8ac"), Color("ccc8c6"), Color("e8e6e0"), Color("ffffff")]
	if hair != "bald":
		r.put(b, "head", func() -> void:
			ball(b, c + Vector3(0, 0.022, -0.014), Vector3(0.067, 0.058, 0.062), cap, 33, 8, 5)
			ball(b, c + Vector3(0, -0.012, -0.03), Vector3(0.06, 0.055, 0.045), cap, 34, 8, 5)
			_tress(b, hair, c, cap), Rig.HAIR)


static func _tress(b: Models.Builder, hair: String, c: Vector3, cap: Array) -> void:
	match hair:
		"curls":
			for i in 6:
				var a := i * TAU / 6.0
				ball(b, c + Vector3(sin(a) * 0.052, 0.034, cos(a) * 0.048 - 0.01), Vector3(0.026, 0.026, 0.026), cap, 35 + i, 5, 3)
		"beard": ball(b, c + Vector3(0, -0.048, 0.03), Vector3(0.042, 0.042, 0.034), cap, 36, 7, 4)
		"bun": ball(b, c + Vector3(0, 0.03, -0.085), Vector3(0.034, 0.034, 0.034), cap, 37, 6, 4)
		"topknot": ball(b, c + Vector3(0, 0.092, -0.012), Vector3(0.026, 0.034, 0.026), cap, 38, 6, 4)


## One of the Telchines: thick set and stooping, wet skin black as a seal's (it takes the figure's cloth colour), a beast's
## head with ears that stand out, webbed feet and hands. dress: "cuirass" of pale whalebone, or a smith's "apron". Black and
## bone are no player's colours, and nobody else has them: so one knows them from far away (user, 2026-12-28).
## head: "jackal", "hound" or "seal".
static func _telchin(b: Models.Builder, dress: String, head: String, salt: int) -> void:
	var r := the_rig()
	for s: String in ["r", "l"]:
		var e := -1.0 if s == "r" else 1.0
		r.put(b, "t" + s, func() -> void: tube(b, -THIGH - 0.01, 0.01, 0.044, 0.058, WET, 1), Rig.CLOTH)
		r.put(b, "s" + s, func() -> void:
			ball(b, Vector3.ZERO, Vector3(0.043, 0.04, 0.043), WET, 2, 6, 4)
			tube(b, -SHIN + 0.02, 0.0, 0.03, 0.042, WET, 3)
			_web(b, Transform3D(Basis(Vector3.UP, 0.18 * e), Vector3(0, -SHIN + 0.016, -0.02)), 0.18, 0.085, WET), Rig.CLOTH)
		r.put(b, "u" + s, func() -> void:
			ball(b, Vector3.ZERO, Vector3(0.05, 0.046, 0.048), WET, 7, 7, 4)
			tube(b, -ARM - 0.005, 0.0, 0.033, 0.042, WET, 8), Rig.CLOTH)
		r.put(b, "f" + s, func() -> void:
			tube(b, -ARM + 0.01, 0.012, 0.03, 0.036, WET, 9)
			_web(b, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -ARM + 0.03, 0)), 0.075, 0.04, WET)
			for q: Array in [[-0.09, 0.0, 0.055], [-0.05, 0.02, 0.04]]:  # the fin along his forearm
				K.piece(b, [Vector3(0.02 * e, q[0], -0.02), Vector3(0.02 * e, q[1], -0.02), Vector3(0.03 * e, q[1] + 0.01, -0.03 - q[2])], WET[1], Vector3(e, 0.3, -0.3))
				K.piece(b, [Vector3(0.02 * e, q[1], -0.02), Vector3(0.02 * e, q[0], -0.02), Vector3(0.03 * e, q[1] + 0.01, -0.03 - q[2])], WET[1], Vector3(-e, 0.3, -0.3)), Rig.CLOTH)
	r.put(b, "root", func() -> void: tube(b, -0.05, 0.03, 0.09, 0.09, WET, 11, 8, 0.86), Rig.CLOTH)
	r.put(b, "torso", func() -> void:
		tube(b, 0.0, 0.12, 0.088, 0.12, WET, 12, 9, 0.8)
		tube(b, 0.12, 0.2, 0.12, 0.07, WET, 13, 9, 0.8)
		ball(b, Vector3(0, 0.165, -0.035), Vector3(0.1, 0.062, 0.07), WET, 14, 8, 5), Rig.CLOTH)  # his hump
	r.put(b, "root", func() -> void:  # weed hangs from the belt all round, long and short
		for i in 10:
			var a := i * TAU / 10.0 + 0.2
			var l := 0.09 + 0.075 * K.rnd(i, salt)
			bar(b, Vector3(sin(a) * 0.1, 0.012 - l * 0.5, cos(a) * 0.092), Vector3(0.042, l, 0.018), KELP.slice(i % 3), 20 + i, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.2)))
	r.put(b, "torso", func() -> void: tube(b, -0.006, 0.03, 0.096, 0.098, DARKHIDE, 32, 8, 0.8))
	r.put(b, "torso", func() -> void: bar(b, Vector3(0, 0.012, 0.082), Vector3(0.05, 0.05, 0.02), SHELL, 33))
	if dress == "cuirass":
		r.put(b, "torso", func() -> void:
			tube(b, 0.03, 0.078, 0.1, 0.113, PATINA, 34, 9, 0.82)
			tube(b, 0.07, 0.13, 0.114, 0.13, BONE, 35, 9, 0.82)
			tube(b, 0.13, 0.185, 0.13, 0.09, BONE, 36, 9, 0.82)
			bar(b, Vector3(0.045, 0.1, 0.1), Vector3(0.05, 0.055, 0.014), PATINA, 37, Basis(Vector3.BACK, 0.3))  # ... where the sea got at it
			bar(b, Vector3(-0.05, 0.15, 0.085), Vector3(0.05, 0.03, 0.016), PATINA, 38)
			ball(b, Vector3(0, 0.168, -0.045), Vector3(0.102, 0.06, 0.068), BONE, 39, 8, 5)
			for e: float in [-1.0, 1.0]:  # a shell on one shoulder, bone on the other
				ball(b, Vector3(0.125 * e, 0.185, 0.0), Vector3(0.062, 0.045, 0.068), SHELL if e > 0.0 else BONE, 40, 8, 4)
				bar(b, Vector3(0.155 * e, 0.16, 0.0), Vector3(0.05, 0.022, 0.11), SHELL if e > 0.0 else PATINA, 41, Basis(Vector3.BACK, -0.8 * e)))
		for s: String in ["r", "l"]:
			r.put(b, "s" + s, func() -> void: tube(b, -SHIN + 0.045, -0.01, 0.04, 0.049, PATINA if s == "l" else BONE, 42))
	else:
		r.put(b, "torso", func() -> void:
			bar(b, Vector3(0, 0.09, 0.092), Vector3(0.13, 0.15, 0.018), BONE, 34, Basis(Vector3.RIGHT, 0.12))
			bar(b, Vector3(0.0, 0.125, 0.0), Vector3(0.034, 0.24, 0.215), DARKHIDE, 35, Basis(Vector3.BACK, 0.6))
			ball(b, Vector3(-0.125, 0.185, 0.0), Vector3(0.066, 0.048, 0.07), BONE, 40, 8, 4)  # bone on the arm that strikes
			bar(b, Vector3(-0.16, 0.155, 0.0), Vector3(0.055, 0.024, 0.115), PATINA, 41, Basis(Vector3.BACK, 0.8)))
		r.put(b, "root", func() -> void: bar(b, Vector3(0, -0.055, 0.102), Vector3(0.13, 0.16, 0.018), BONE, 36, Basis(Vector3.RIGHT, -0.2)))
		r.put(b, "fr", func() -> void: tube(b, -ARM + 0.035, -0.01, 0.036, 0.043, BRONZE, 42))
	_beast(b, head, dress == "cuirass", salt)


## Three toes or fingers spread from f along its z, with skin between them.
static func _web(b: Models.Builder, f: Transform3D, l: float, w: float, ramp: Array) -> void:
	var tips := []
	for k: int in [-1, 0, 1]:
		tips.append(f * Vector3(k * w, 0, l * (0.86 if k else 1.0)))
		var way := Basis(Vector3.UP, atan2(k * w, l * 0.86))
		K.block(b, f * Transform3D(way, way * Vector3(0, -0.014, l * 0.5)), Vector3(0.036, 0.034, l), ramp, 4 + k, null, 0.1)
	for k in 2:
		var notch: Vector3 = (tips[k] + tips[k + 1]) * 0.5 - f.basis.z * l * 0.12
		K.piece(b, [f.origin, tips[k], notch], ramp[1], f.basis.y)
		K.piece(b, [f.origin, notch, tips[k + 1]], ramp[1], f.basis.y)


static func _beast(b: Models.Builder, kind: String, weedy: bool, salt: int) -> void:
	var r := the_rig()
	var c := Vector3(0, 0.07, 0.03)  # it hangs forward from his shoulders
	var ear: Array = {"jackal": [Vector3(0.04, 0.045, -0.02), Vector3(0.066, 0.185, -0.045), 0.036],  # upright and long
		"hound": [Vector3(0.05, 0.035, -0.02), Vector3(0.155, 0.105, -0.05), 0.04],  # out to the sides, broad
		"seal": [Vector3(0.055, 0.045, -0.03), Vector3(0.115, 0.12, -0.07), 0.03]}[kind]  # small, a sea lion's
	r.put(b, "head", func() -> void:
		K.cyl(b, Vector3(0, -0.05, -0.02), c + Vector3(0, -0.01, -0.01), 0.07, 0.056, WET, 50, null, 8)
		if kind == "seal":
			ball(b, c + Vector3(0, 0.008, 0.0), Vector3(0.077, 0.07, 0.08), WET, 51, 9, 6)
			for e: float in [-1.0, 1.0]:
				ball(b, c + Vector3(0.026 * e, -0.02, 0.075), Vector3(0.036, 0.03, 0.036), WET.slice(2), 52, 7, 4)
		else:
			ball(b, c + Vector3(0, 0.01, -0.005), Vector3(0.068, 0.062, 0.07), WET, 51, 9, 6)
			var long := 0.175 if kind == "jackal" else 0.145
			K.cyl(b, c + Vector3(0, 0.0, 0.03), c + Vector3(0, -0.03, long), 0.046, 0.026 if kind == "jackal" else 0.036, WET.slice(1), 52, null, 7, null, WET[3])
		for e: float in [-1.0, 1.0]:
			K.cyl(b, c + ear[0] * Vector3(e, 1, 1), c + ear[1] * Vector3(e, 1, 1), ear[2], 0.004, WET, 53, K.mass(0.0, 0.24), 4), Rig.CLOTH)
	r.put(b, "head", func() -> void:
		var nose := c + (Vector3(0, -0.006, 0.112) if kind == "seal" else Vector3(0, -0.018, 0.178 if kind == "jackal" else 0.15))
		ball(b, nose, Vector3(0.022, 0.018, 0.018), [DARK, DARK, DARK, DARK, DARK], 54, 5, 3)
		for e: float in [-1.0, 1.0]:
			var eye := c + (Vector3(0.042 * e, 0.03, 0.058) if kind == "seal" else Vector3(0.038 * e, 0.034, 0.05))
			ball(b, eye, Vector3(0.019, 0.017, 0.017), [GOLDEYE, GOLDEYE, GOLDEYE, GOLDEYE, GOLDEYE], 55, 5, 3)
			bar(b, eye + Vector3(0.002 * e, 0.0, 0.015), Vector3(0.009, 0.018, 0.008), [DARK, DARK, DARK, DARK, DARK], 56)
			if kind != "seal":  # the inside of the ear, and a fang
				var a := c + (Vector3(0.05 * e, 0.075, -0.004) if kind == "jackal" else Vector3(0.075 * e, 0.052, 0.006))
				var z := c + (Vector3(0.063 * e, 0.155, -0.026) if kind == "jackal" else Vector3(0.135 * e, 0.09, -0.03))
				K.beam(b, a, z, 0.02, SHELL.slice(0, 3), 57)
				bar(b, c + Vector3(0.024 * e, -0.05, 0.12), Vector3(0.011, 0.03, 0.011), BONE.slice(3) + BONE.slice(4), 58))
	if weedy:  # a mane of weed down his neck
		r.put(b, "head", func() -> void:
			for i in 7:
				var a := PI + (i - 3) * 0.42
				var l := 0.13 + 0.07 * K.rnd(i, salt + 3)
				bar(b, c + Vector3(sin(a) * 0.068, 0.045 - l * 0.5, cos(a) * 0.076), Vector3(0.04, l, 0.022), KELP.slice(i % 2), 60 + i, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.28)))
	else:  # a comb of fins from the brow down his back
		r.put(b, "head", func() -> void:
			for i in 4:
				var a := -0.15 + i * 0.6
				var at := c + Vector3(0, 0.01 + cos(a) * 0.075, -sin(a) * 0.078)
				bar(b, at, Vector3(0.02, 0.075 - 0.006 * i, 0.055), PATINA, 60 + i, Basis(Vector3.RIGHT, -a - 0.35)))
		r.put(b, "torso", func() -> void:
			for i in 3:
				bar(b, Vector3(0, 0.185 - i * 0.055, -0.115 + i * 0.012), Vector3(0.02, 0.05, 0.07 - i * 0.012), PATINA, 66 + i, Basis(Vector3.RIGHT, -0.5)))


## What he wears on his head or over his clothes.
static func _extra(b: Models.Builder, what: String) -> void:
	var r := the_rig()
	var top := Vector3(0, 0.078, 0.0)
	match what:
		"petasos":  # the wide felt hat of the Greeks on the road
			r.put(b, "head", func() -> void:
				tube(b, 0.108, 0.122, 0.128, 0.122, K.THATCH, 40, 10, 1.0, true)
				ball(b, Vector3(0, 0.12, -0.004), Vector3(0.06, 0.042, 0.06), K.THATCH, 41, 8, 4))
		"cone":  # the straw hat of the rice farmers
			r.put(b, "head", func() -> void: tube(b, 0.092, 0.175, 0.14, 0.008, K.THATCH, 40, 11))
		"band":
			r.put(b, "head", func() -> void: tube(b, 0.092, 0.112, 0.07, 0.068, GREY, 40, 8, 1.05), Rig.TRIM)
		"scarf":  # a kerchief over the hair, tied behind
			r.put(b, "head", func() -> void:
				ball(b, top + Vector3(0, 0.022, -0.012), Vector3(0.074, 0.062, 0.07), GREY, 40, 8, 5)
				bar(b, top + Vector3(0.0, -0.03, -0.085), Vector3(0.05, 0.08, 0.025), GREY, 41, Basis(Vector3.RIGHT, 0.3)), Rig.TRIM)
		"apron":
			r.put(b, "root", func() -> void: bar(b, Vector3(0, -0.055, 0.09), Vector3(0.12, 0.15, 0.018), GREY, 42, Basis(Vector3.RIGHT, -0.16)), Rig.TRIM)
			r.put(b, "torso", func() -> void: bar(b, Vector3(0, 0.075, 0.072), Vector3(0.1, 0.11, 0.016), GREY, 43), Rig.TRIM)
		"drape":  # a himation over the left shoulder and round the hip
			r.put(b, "torso", func() -> void:
				bar(b, Vector3(0.0, 0.09, 0.0), Vector3(0.07, 0.27, 0.178), GREY, 44, Basis(Vector3.BACK, 0.62))
				ball(b, Vector3(0.085, 0.185, 0.0), Vector3(0.055, 0.045, 0.07), GREY, 45, 7, 4), Rig.TRIM)
			r.put(b, "ul", func() -> void: tube(b, -0.12, 0.02, 0.06, 0.045, GREY, 46, 7), Rig.TRIM)
		"shawl":
			r.put(b, "torso", func() -> void: tube(b, 0.1, 0.205, 0.118, 0.055, GREY, 44, 9, 0.82), Rig.TRIM)
		"cloak":  # down the back from both shoulders, flying behind him when he runs
			r.put(b, "cape", func() -> void:
				bar(b, Vector3(0, -0.13, -0.012), Vector3(0.19, 0.27, 0.022), GREY, 47)
				bar(b, Vector3(0, -0.3, -0.016), Vector3(0.23, 0.09, 0.022), GREY, 48), Rig.TRIM)
			r.put(b, "torso", func() -> void: tube(b, 0.15, 0.212, 0.108, 0.055, GREY, 49, 9, 0.84), Rig.TRIM)
		"collar":  # crossed over the chest, as on the Jade isles, and a sash
			r.put(b, "torso", func() -> void:
				bar(b, Vector3(0.022, 0.12, 0.076), Vector3(0.026, 0.15, 0.014), GREY, 50, Basis(Vector3.BACK, 0.42))
				bar(b, Vector3(-0.022, 0.12, 0.08), Vector3(0.026, 0.15, 0.014), GREY, 51, Basis(Vector3.BACK, -0.42))
				tube(b, -0.01, 0.045, 0.084, 0.086, GREY, 52, 8, 0.8), Rig.TRIM)
		"corinthian":  # the bronze helmet over the whole face, and the crest
			r.put(b, "head", func() -> void:
				ball(b, top + Vector3(0, 0.02, -0.004), Vector3(0.078, 0.076, 0.082), BRONZE, 53, 10, 6)
				tube(b, 0.018, 0.09, 0.07, 0.077, BRONZE, 54, 9, 1.05)
				bar(b, top + Vector3(0, 0.006, 0.082), Vector3(0.09, 0.024, 0.014), [DARK, DARK, DARK, DARK, DARK], 55)
				bar(b, top + Vector3(0, -0.034, 0.08), Vector3(0.018, 0.075, 0.014), [DARK, DARK, DARK, DARK, DARK], 56)
				bar(b, top + Vector3(0, 0.0, 0.086), Vector3(0.017, 0.04, 0.02), BRONZE, 57))
			r.put(b, "head", func() -> void:
				for i in 6:  # the horsehair in a bow from the brow to the neck
					var a := -0.85 + i * 0.5
					bar(b, top + Vector3(0, 0.012 + cos(a) * 0.118, -sin(a) * 0.112), Vector3(0.042, 0.072, 0.062), GREY, 58 + i, Basis(Vector3.RIGHT, -a)), Rig.TRIM)
		"phrygian":  # a soft pointed cap, falling to the front
			r.put(b, "head", func() -> void:
				ball(b, top + Vector3(0, 0.026, -0.01), Vector3(0.074, 0.06, 0.074), GREY, 53, 8, 5)
				tube(b, 0.13, 0.185, 0.045, 0.026, GREY, 54, 7)
				ball(b, Vector3(0, 0.186, 0.024), Vector3(0.026, 0.024, 0.036), GREY, 55, 6, 4)
				for s: float in [-1.0, 1.0]:
					bar(b, top + Vector3(0.06 * s, -0.04, -0.005), Vector3(0.018, 0.07, 0.045), GREY, 56), Rig.TRIM)
		"ironcap":  # the helmet of the Jade isles: iron plates, a neck guard, a red plume
			r.put(b, "head", func() -> void:
				ball(b, top + Vector3(0, 0.03, -0.004), Vector3(0.076, 0.06, 0.078), IRON, 53, 8, 5)
				tube(b, 0.085, 0.108, 0.088, 0.078, IRON, 54, 8, 1.0)
				bar(b, top + Vector3(0, -0.02, -0.066), Vector3(0.13, 0.085, 0.022), LEATHER, 57, Basis(Vector3.RIGHT, -0.25))
				for s: float in [-1.0, 1.0]:
					bar(b, top + Vector3(0.068 * s, -0.02, -0.01), Vector3(0.018, 0.08, 0.075), LEATHER, 58)
				tube(b, 0.16, 0.18, 0.018, 0.012, BRONZE, 55, 6))
			r.put(b, "head", func() -> void:
				bar(b, Vector3(0, 0.215, -0.01), Vector3(0.036, 0.085, 0.036), GREY, 56, Basis(Vector3.RIGHT, -0.25))
				bar(b, Vector3(0, 0.235, -0.05), Vector3(0.03, 0.04, 0.07), GREY, 57, Basis(Vector3.RIGHT, 0.5)), Rig.TRIM)
		"quiver":
			r.put(b, "torso", func() -> void:
				var lean := Basis(Vector3.BACK, 0.4)
				bar(b, Vector3(-0.02, 0.11, -0.095), Vector3(0.06, 0.2, 0.055), LEATHER, 58, lean)
				for i in 3:
					bar(b, Vector3(-0.09 + i * 0.022, 0.23, -0.095), Vector3(0.014, 0.05, 0.03), [Color("b8b0a0"), Color("d8d2c4"), Color("e8e4d8"), Color("efece2"), Color("efece2")], 59 + i, lean))
		"sack":
			r.put(b, "torso", func() -> void:
				ball(b, Vector3(-0.06, 0.25, -0.05), Vector3(0.1, 0.085, 0.12), K.SACK, 60, 8, 5)
				bar(b, Vector3(-0.06, 0.29, 0.07), Vector3(0.045, 0.05, 0.045), K.SACK, 61))
		"crate":
			r.put(b, "torso", func() -> void:
				P.crate(b, Vector3(0, -0.01, 0.2), 0.17, 0.0, 60))
		"redband":
			r.put(b, "head", func() -> void: tube(b, 0.095, 0.115, 0.071, 0.069, K.RED, 40, 8, 1.05))


## What he holds: laid out along +y through the hand, the pose says where it points.
static func _held(b: Models.Builder, what: String, v := 0) -> void:
	var r := the_rig()
	var shaft := func(y0: float, y1: float, thick := 0.026) -> void: bar(b, Vector3(0, (y0 + y1) * 0.5, 0), Vector3(thick, y1 - y0, thick), K.WOOD, 70)
	match what:
		"spear":
			r.put(b, "wr", func() -> void:
				shaft.call(-0.36, 0.62)
				bar(b, Vector3(0, 0.67, 0), Vector3(0.05, 0.1, 0.02), IRON, 71)
				bar(b, Vector3(0, 0.74, 0), Vector3(0.028, 0.06, 0.018), IRON, 72)
				bar(b, Vector3(0, -0.38, 0), Vector3(0.036, 0.07, 0.036), BRONZE, 73))
		"ji":  # a spear point, a cross blade and a hook on one shaft
			r.put(b, "wr", func() -> void:
				shaft.call(-0.4, 0.55, 0.028)
				bar(b, Vector3(0, 0.62, 0), Vector3(0.045, 0.16, 0.02), IRON, 71)
				bar(b, Vector3(0, 0.52, 0.07), Vector3(0.022, 0.045, 0.15), IRON, 72)
				bar(b, Vector3(0, 0.55, 0.13), Vector3(0.022, 0.1, 0.035), IRON, 73))
			r.put(b, "wr", func() -> void: bar(b, Vector3(0, 0.45, 0), Vector3(0.05, 0.06, 0.05), GREY, 74), Rig.TRIM)
		"kopis":  # the curved sword, heavy at the front
			r.put(b, "wr", func() -> void:
				bar(b, Vector3(0, 0.0, 0), Vector3(0.026, 0.08, 0.03), LEATHER, 70)
				bar(b, Vector3(0, 0.045, 0), Vector3(0.03, 0.02, 0.075), BRONZE, 71)
				bar(b, Vector3(0, 0.12, 0.004), Vector3(0.018, 0.14, 0.042), IRON, 72)
				bar(b, Vector3(0, 0.235, 0.024), Vector3(0.018, 0.13, 0.06), IRON, 73, Basis(Vector3.RIGHT, 0.24)))
		"trident":  # the Telchines': three barbed prongs side by side, so that they show from above when it is lowered
			r.put(b, "wr", func() -> void:
				bar(b, Vector3(0, 0.04, 0), Vector3(0.028, 0.9, 0.028), LEATHER, 70)
				bar(b, Vector3(0, 0.47, 0), Vector3(0.05, 0.07, 0.05), PATINA, 71)
				bar(b, Vector3(0, 0.52, 0), Vector3(0.21, 0.036, 0.034), PATINA, 72)
				for x: float in [-0.09, 0.0, 0.09]:
					var top := 0.76 if x == 0.0 else 0.69
					bar(b, Vector3(x, (0.52 + top) * 0.5, 0), Vector3(0.028, top - 0.52, 0.028), PATINA if x else BRONZE, 73)
					K.cyl(b, Vector3(x, top - 0.05, 0), Vector3(x, top + 0.05, 0), 0.036, 0.004, BRONZE.slice(2), 74, null, 4))
		"maul":  # a smith's great hammer
			r.put(b, "wr", func() -> void:
				bar(b, Vector3(0, 0.1, 0), Vector3(0.032, 0.46, 0.032), BONE, 70)
				bar(b, Vector3(0, 0.33, 0), Vector3(0.1, 0.11, 0.2), K.METAL, 71)
				for e: float in [-1.0, 1.0]:
					bar(b, Vector3(0, 0.33, 0.095 * e), Vector3(0.12, 0.13, 0.03), BRONZE, 72))
		"scallop":  # a shell for a shield, its hinge below
			r.put(b, "wl", func() -> void:
				var n := 9
				for i in n:
					var ring := []
					for e in 2:
						var a := lerpf(-1.75, 1.75, float(i + e) / n)
						ring.append(Vector3(sin(a) * 0.155, 0.045 + cos(a) * 0.145, 0.05 - 0.03 * absf(sin(a))) * Vector3(1, 1, 1))
					var hinge := Vector3(0, -0.07, 0.05)
					var mid := [hinge.lerp(ring[0], 0.55) + Vector3(0, 0, 0.034), hinge.lerp(ring[1], 0.55) + Vector3(0, 0, 0.034)]
					var facing := Vector3(ring[0].x + ring[1].x, 0.12, 0.3)
					var tone := 4 if i % 2 == 0 else 2
					K.piece(b, [hinge, mid[1], mid[0]], SHELL[tone - 1], facing)
					K.piece(b, [mid[0], mid[1], ring[1], ring[0]], SHELL[tone], facing)
					K.piece(b, [hinge - Vector3(0, 0, 0.02), ring[0] - Vector3(0, 0, 0.012), ring[1] - Vector3(0, 0, 0.012)], SHELL[0], Vector3.FORWARD)
					K.piece(b, [ring[0], ring[1], ring[1] - Vector3(0, 0, 0.012), ring[0] - Vector3(0, 0, 0.012)], SHELL[1], ring[0] + ring[1])
				bar(b, Vector3(0, -0.07, 0.055), Vector3(0.1, 0.045, 0.04), SHELL, 79))
		"arrow":
			r.put(b, "wr", func() -> void:
				bar(b, Vector3(0, 0.12, 0), Vector3(0.014, 0.32, 0.014), K.REED, 70)
				bar(b, Vector3(0, 0.295, 0), Vector3(0.024, 0.045, 0.016), IRON, 71)
				bar(b, Vector3(0, -0.02, 0), Vector3(0.03, 0.05, 0.008), [Color("b8b0a0"), Color("d8d2c4"), Color("e8e4d8"), Color("efece2"), Color("efece2")], 72))
		"bow":  # held in the left hand, bent back at both ends
			r.put(b, "wl", func() -> void:
				var last := Vector3(0, -0.27, -0.035)
				for i in range(1, 9):
					var y := -0.27 + i * 0.0675
					var p := Vector3(0, y, 0.035 - pow(absf(y) / 0.27, 2.0) * 0.1 + (0.03 if absf(y) > 0.24 else 0.0))
					K.beam(b, last, p, 0.028, [Color("4a2c1c"), Color("6e4226"), Color("925c34"), Color("b07a48"), Color("c8965e")], 70 + i)
					last = p
				K.beam(b, Vector3(0, -0.265, -0.04), Vector3(0, 0.265, -0.04), 0.01, [Color("d8d0bc"), Color("e4dcc8"), Color("ece6d6"), Color("ece6d6"), Color("ece6d6")], 79))
		"aspis":  # the great round shield: a bronze rim, a painted bowl, a sign on it
			var sign_: Array = [K.RED, P.WHITE, [DARK, DARK, DARK, DARK, DARK], BRONZE][v % 4]
			r.put(b, "wl", func() -> void:
				var face := Basis(Vector3.RIGHT, PI / 2)
				_round(b, Vector3(0, 0.05, 0.045), 0.165, 0.03, BRONZE, 70)
				if v % 4 == 0:  # the lambda of Sparta
					for s: float in [-1.0, 1.0]:
						bar(b, Vector3(0.036 * s, 0.05, 0.088), Vector3(0.028, 0.16, 0.012), sign_, 75, Basis(Vector3.BACK, 0.42 * s))
				elif v % 4 == 1:
					_round(b, Vector3(0, 0.05, 0.082), 0.05, 0.012, sign_, 75)
				elif v % 4 == 2:
					for i in 3:
						var a := i * TAU / 3.0
						bar(b, Vector3(sin(a) * 0.05, 0.05 + cos(a) * 0.05, 0.088), Vector3(0.03, 0.09, 0.012), sign_, 75, Basis(Vector3.BACK, -a))
				else:
					bar(b, Vector3(0, 0.05, 0.088), Vector3(0.15, 0.032, 0.012), sign_, 75))
			r.put(b, "wl", func() -> void: _round(b, Vector3(0, 0.05, 0.07), 0.135, 0.014, GREY, 72), Rig.TRIM if v % 4 != 1 else Rig.CLOTH)
		"wicker":
			r.put(b, "wl", func() -> void:
				_round(b, Vector3(0, 0.03, 0.045), 0.115, 0.026, K.THATCH, 70)
				_round(b, Vector3(0, 0.03, 0.066), 0.08, 0.01, K.REED, 71)
				ball(b, Vector3(0, 0.03, 0.074), Vector3(0.032, 0.032, 0.022), IRON, 72, 7, 4))
		"axe", "pick", "hammer":
			r.put(b, "wr", func() -> void:
				shaft.call(-0.1, 0.28, 0.03)
				bar(b, Vector3(0, 0.26, 0.03 if what == "axe" else 0.0), Vector3(0.036, 0.075, {"axe": 0.13, "pick": 0.26, "hammer": 0.12}[what]), IRON, 71))
		"sickle":
			r.put(b, "wr", func() -> void:
				shaft.call(-0.04, 0.07, 0.028)
				bar(b, Vector3(0, 0.11, 0.02), Vector3(0.02, 0.09, 0.035), IRON, 71, Basis(Vector3.RIGHT, 0.4))
				bar(b, Vector3(0, 0.17, 0.08), Vector3(0.02, 0.035, 0.12), IRON, 72, Basis(Vector3.RIGHT, -0.3)))
		"pole":
			r.put(b, "wr", func() -> void: shaft.call(-0.22, 0.42, 0.028))
		"broom":
			r.put(b, "wr", func() -> void:
				shaft.call(-0.28, 0.3, 0.026)
				bar(b, Vector3(0, 0.36, 0), Vector3(0.09, 0.14, 0.05), K.THATCH, 71))
		"scroll":
			r.put(b, "wl", func() -> void: bar(b, Vector3(0, 0.02, 0.05), Vector3(0.15, 0.02, 0.11), P.WHITE, 70, Basis(Vector3.RIGHT, 0.5)))
			r.put(b, "wr", func() -> void: bar(b, Vector3(0, 0.03, 0), Vector3(0.014, 0.1, 0.014), K.REED, 71))


## A flat round plate facing the front.
static func _round(b: Models.Builder, at: Vector3, r: float, thick: float, ramp: Array, salt: int) -> void:
	var m := K.mass(at.y - r * 1.2, at.y + r)
	var n := 12
	for i in n:
		var a := i * TAU / n
		var c := (i + 1) * TAU / n
		var p := Vector3(sin(a), cos(a), 0) * r
		var q := Vector3(sin(c), cos(c), 0) * r
		var up := (p + q).normalized().y
		var tone := K.shade(ramp, m, at.y + (p.y + q.y) * 0.33, up * 0.4, salt, 0.0)
		K.piece(b, [at + Vector3(0, 0, thick * 1.5), at + q + Vector3(0, 0, thick * 0.5), at + p + Vector3(0, 0, thick * 0.5)], tone, Vector3(0, 0.25, 1) + (p + q) * 1.2)
		K.piece(b, [at + p - Vector3(0, 0, thick * 0.5), at + q - Vector3(0, 0, thick * 0.5), at + q + Vector3(0, 0, thick * 0.5), at + p + Vector3(0, 0, thick * 0.5)], ramp[1], p + q)
		K.piece(b, [at - Vector3(0, 0, thick * 0.5), at + p - Vector3(0, 0, thick * 0.5), at + q - Vector3(0, 0, thick * 0.5)], ramp[0], Vector3.FORWARD)


# --- who there is ----------------------------------------------------------------------------

## The townspeople: [legs, dress, sleeves, hair, extras]. The first seven are Greeks, the rest live on the Jade isles.
const TOWN := [
	["bare", "short", "none", "short", []], ["bare", "short", "cloth", "beard", ["apron"]], ["bare", "long", "cloth", "bun", ["shawl"]],
	["bare", "long", "cloth", "beard", ["drape"]], ["bare", "short", "cloth", "short", ["petasos", "cloak"]], ["bare", "long", "none", "bun", ["scarf"]], ["bare", "loin", "none", "curls", ["band"]],
	["trousers", "robe", "long", "short", ["cone", "collar"]], ["trousers", "robe", "wide", "topknot", ["collar"]], ["bare", "long", "wide", "bun", ["collar"]], ["trousers", "loin", "none", "topknot", ["redband"]],
]
const GREEKS := 7
const TOOLS := {"chop": "axe", "hammer": "hammer", "dig": "pick", "harvest": "sickle", "stir": "pole", "write": "scroll", "sweep": "broom"}
const DYES := [Color("e9e2cc"), Color("c4603a"), Color("5f86b4"), Color("8a9c4a"), Color("d8aa48"), Color("a85a78"), Color("6fa09a"), Color("b9a07a")]
const EAST_DYES := [Color("5d7f96"), Color("3f6b62"), Color("a5493c"), Color("7d6a8c"), Color("c9a75a"), Color("8a8f7a"), Color("dcd4bc")]
const SKINS := [Color("f0bd92"), Color("dda274"), Color("f6cda6"), Color("c98d62")]
const HAIRS := [Color("4a3424"), Color("2c2422"), Color("7a5230"), Color("a89e90"), Color("9a6a3a")]

## The soldiers: [body, hair, extras, right hand, left hand, how they fight, cloth, trim]. Several looks each, so that no
## two men in a row are alike.
const RED := Color("b8342a")
const ARMY := {
	"hoplites": [[["greaves", "linen", "none"], "short", ["corinthian", "cloak"], "spear", "aspis", "spear", Color("a83028"), RED]],
	"spartans": [[["greaves", "linen", "none"], "beard", ["corinthian", "cloak"], "spear", "aspis", "spear", Color("7a1420"), Color("d8a43a")]],
	"archers": [[["boots", "leather", "cloth"], "short", ["phrygian", "quiver"], "arrow", "bow", "bow", Color("efe4c8"), Color("c23a2c")],
		[["boots", "leather", "cloth"], "beard", ["phrygian", "quiver"], "arrow", "bow", "bow", Color("7fa6c0"), Color("c23a2c")],
		[["boots", "leather", "cloth"], "curls", ["band", "quiver"], "arrow", "bow", "bow", Color("efe4c8"), Color("c23a2c")]],
	"warriors": [[["boots", "hide", "long"], "topknot", ["ironcap"], "ji", "", "pole", Color("5d9486"), Color("d0402e")],
		[["boots", "hide", "long"], "topknot", ["redband", "collar"], "ji", "", "pole", Color("6d8fae"), Color("d0402e")]],
	# the Telchines: ["fins", dress, head], what stands for the cloth is their skin
	"raiders": [[["fins", "apron", "hound"], "", [], "maul", "scallop", "sword", Color("50535e"), RED],
		[["fins", "apron", "jackal"], "", [], "maul", "scallop", "sword", Color("454750"), RED],
		[["fins", "apron", "seal"], "", [], "maul", "scallop", "sword", Color("5c606a"), RED]],
	"guards": [[["fins", "cuirass", "jackal"], "", [], "trident", "", "pole", Color("4c4f5a"), RED],
		[["fins", "cuirass", "hound"], "", [], "trident", "", "pole", Color("42444e"), RED],
		[["fins", "cuirass", "seal"], "", [], "trident", "", "pole", Color("585c66"), RED]],
	"crew": [[["trousers", "robe", "cloth"], "topknot", ["redband", "collar"], "", "", "none", Color("55708a"), Color("c23a2c")],
		[["trousers", "loin", "none"], "topknot", ["redband"], "", "", "none", Color("7a4a3c"), Color("5a6a58")]],
}


## Makes the people who carry goods while the game loads: one takes 15 ms, and they set out at any moment.
static func prepare(east: bool) -> void:
	for look in TOWN.size() if east else GREEKS:
		for tool: String in ["", "sack"]:
			town_mesh(look, tool)


static func town_mesh(look: int, tool: String) -> ArrayMesh:
	var key := "town%d%s" % [look, tool]
	if not _meshes.has(key):
		var t: Array = TOWN[look]
		var b := Models.Builder.new()
		_body(b, t[0], t[1], t[2])
		_head(b, t[3])
		for x: String in t[4]:
			if not (tool == "sack" and x == "cloak"):
				_extra(b, x)
		if tool in ["sack", "crate"]:
			_extra(b, tool)
		elif tool:
			_held(b, tool)
		_meshes[key] = the_rig().commit(b)
	return _meshes[key]


static func soldier_mesh(kind: String, i: int) -> ArrayMesh:
	var looks: Array = ARMY[kind]
	var v := i % 4 if kind in ["hoplites", "spartans"] else i % looks.size()
	var key := "%s%d" % [kind, v]
	if not _meshes.has(key):
		var a: Array = looks[v % looks.size()]
		var b := Models.Builder.new()
		if a[0][0] == "fins":
			_telchin(b, a[0][1], a[0][2], v * 9)
		else:
			_body(b, a[0][0], a[0][1], a[0][2], 1.12)
			_head(b, a[1])
		for x: String in a[2]:
			_extra(b, x)
		if a[3]:
			_held(b, a[3])
		if a[4]:
			_held(b, a[4], v)
		_meshes[key] = the_rig().commit(b)
	return _meshes[key]
