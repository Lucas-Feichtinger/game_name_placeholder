extends RefCounted
## What the buildings of the Jade isles share: thick thatch and bamboo for tier 1, swung roofs of green glazed tiles, red
## posts and lattice windows for tier 2 (user, 2026-12-22: "tier 1 more thatch and simple. tier 2 more nice with the
## greenish roofs and a richer look overall"). Made of GrownKit's pieces, like GrownParts for the Greek ones.
## Use it with `const E := preload("res://scripts/grown_east.gd")`.

const K := preload("res://scripts/grown_kit.gd")
const P := preload("res://scripts/grown_parts.gd")
const Surf := PixelArt.Surf

const RAW := [Color("4b5a34"), Color("647a3a"), Color("84994a"), Color("a0ae5a"), Color("bcc474")]     # bamboo freshly cut
const RAW_DARK := [Color("38482c"), Color("4b5e30"), Color("647a3a"), Color("7b9044"), Color("a0ae5a")]
const DRY := [Color("7a5a30"), Color("a17c3e"), Color("c4a052"), Color("d8b966"), Color("e6cd84")]     # ... smoked and dry
const STRAW := [Color("5e5644"), Color("7c7050"), Color("978a62"), Color("aea274"), Color("c2b888")]   # old grey thatch
const FRESH := [Color("66552f"), Color("86703c"), Color("a68c4c"), Color("bfa55e"), Color("d2ba76")]   # ... and this year's
const LOAM := [Color("6e5638"), Color("8e7048"), Color("a98a5c"), Color("bd9f70"), Color("ccb086")]    # mud walls
const JADE := [Color("24423c"), Color("33594d"), Color("467462"), Color("5b8e78"), Color("78a78e")]    # glazed tiles
const RIDGE := [Color("1f3834"), Color("284a42"), Color("346053"), Color("427464"), Color("578a76")]
const LACQUER := [Color("5c2028"), Color("7a2a2c"), Color("983630"), Color("b04438"), Color("c25a48")] # posts and beams
const LIME := [Color("9a9488"), Color("bcb4a2"), Color("d2cab4"), Color("dfd8c4"), Color("e8e2d0")]     # pale walls
const GOLD := [Color("8a6428"), Color("b08432"), Color("cfa03e"), Color("e0b752"), Color("e8c86c")]
const PAPER := Color("e6c888")   # a window with light behind it
const PLINTH := [Color("6e6c70"), Color("88868a"), Color("a09c98"), Color("b4b0a8"), Color("c4c0b6")]
const RICE := [Color("4f6e30"), Color("6a8c38"), Color("86a644"), Color("a2bc56"), Color("bccd74")]
const SILK := [[Color("38597e"), Color("477098"), Color("5a86ab")], [Color("4c8a74"), Color("64a88e"), Color("8cc4a8")], [Color("b08432"), Color("cfa03e"), Color("e8c86c")], [Color("94302f"), Color("b23c34"), Color("d0604a")]]  # blue, green, gold, red: dark to light


# --- bamboo and thatch -------------------------------------------------------------------

## A cane from a to c in `n` lengths of slightly different tone, so its joints show.
static func cane(b: Models.Builder, a: Vector3, c: Vector3, r: float, ramp: Array, salt: int, n := 3, m: K.Mass = null) -> void:
	for k in n:
		K.cyl(b, a.lerp(c, float(k) / n), a.lerp(c, (k + 1.0) / n), r * 1.08, r * 0.94, ramp, salt + k * 3, m, 5, null, ramp[4] if k == n - 1 else null)


## Any roof with four sides. c: the middle at the height of the eaves; half: how far the eaves reach; top: the same at
## the ridge (0 in z: a ridge; both 0: a point; top.x = half.x: gables; both more: a skirt round a tower). bend over 1
## swings it, under 1 makes it plump; lift: how far the corners turn up; drop: how thick its edge is.
static func roof(b: Models.Builder, c: Vector3, half: Vector2, top: Vector2, rise: float, bend: float, lift: float, drop: float, ramp: Array, surf: int, salt: int, cols := 4, rows := 3) -> void:
	var m := K.mass(c.y - 0.3, c.y + rise + 0.1)
	var shaggy := surf == Surf.THATCH
	for side in 4:
		var out: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side]
		var gable := (half.x if side % 2 else half.y) - (top.x if side % 2 else top.y) < 0.05
		for i in cols:
			var u0 := -1.0 + 2.0 * i / cols
			var u1 := -1.0 + 2.0 * (i + 1) / cols
			for k in rows:
				var q := [_on_roof(c, half, top, rise, bend, lift, side, u0, float(k) / rows), _on_roof(c, half, top, rise, bend, lift, side, u1, float(k) / rows),
					_on_roof(c, half, top, rise, bend, lift, side, u1, (k + 1.0) / rows), _on_roof(c, half, top, rise, bend, lift, side, u0, (k + 1.0) / rows)]
				if (q[2] as Vector3).distance_to(q[3]) < 0.01:
					q = [q[0], q[1], q[2]]
				P.face(b, q, K.shade(ramp, m, c.y + rise * pow((k + 0.5) / rows, bend), 0.0 if gable else 0.45, salt + k * 5 + (i * 11 if shaggy else 0) + side, 0.3 if shaggy else 0.16), out * (1.0 if gable else 0.55) + Vector3(0, 0.0 if gable else 0.8, 0), surf)
			var a := _on_roof(c, half, top, rise, bend, lift, side, u0, 0.0)
			var d := _on_roof(c, half, top, rise, bend, lift, side, u1, 0.0)
			var low0 := drop * (0.75 + K.rnd(i, salt + side) * 0.6) if shaggy else drop
			P.face(b, [a, d, d - Vector3(0, low0, 0), a - Vector3(0, low0, 0)], ramp[1 if shaggy else 0], out, surf)
			if surf == Surf.TILES and half.x > 0.3:  # round ends of the tiles along the eaves
				var ends := maxi(1, roundi(a.distance_to(d) / 0.26))
				for e in ends:
					var at := a.lerp(d, (e + 0.5) / ends) + out * 0.012
					var w := (d - a).normalized() * 0.06
					P.face(b, [at - w + Vector3(0, 0.012, 0), at + w + Vector3(0, 0.012, 0), at + w - Vector3(0, 0.08, 0), at - w - Vector3(0, 0.08, 0)], ramp[4], out)
			# places mended with new straw, tiles of another tone
			if not gable and rows > 2 and K.rnd(i * 7 + side, salt + 77) < 0.5:
				var row := int(K.rnd(i + side * 5, salt + 78) * 2.0)
				var x0 := lerpf(u0, u1, 0.2 + 0.3 * K.rnd(i, salt + 79))
				var x1 := x0 + (0.16 if surf == Surf.TILES else 0.3) / maxf(half.x if side % 2 == 0 else half.y, 0.3)
				var up := (out + Vector3.UP).normalized() * 0.016
				if x1 < 0.92:
					P.face(b, [_on_roof(c, half, top, rise, bend, lift, side, x0, float(row) / rows) + up, _on_roof(c, half, top, rise, bend, lift, side, x1, float(row) / rows) + up, _on_roof(c, half, top, rise, bend, lift, side, x1, (row + 1.0) / rows) + up, _on_roof(c, half, top, rise, bend, lift, side, x0, (row + 1.0) / rows) + up], ramp[4 if (i + side) % 2 else 1], out * 0.55 + Vector3(0, 0.8, 0), surf)
	P.face(b, [c + Vector3(-half.x, -drop * 0.5, -half.y), c + Vector3(half.x, -drop * 0.5, -half.y), c + Vector3(half.x, -drop * 0.5, half.y), c + Vector3(-half.x, -drop * 0.5, half.y)], K.WOOD[0], Vector3.DOWN)


static func _on_roof(c: Vector3, half: Vector2, top: Vector2, rise: float, bend: float, lift: float, side: int, u: float, t: float) -> Vector3:
	var hx := lerpf(half.x, top.x, t)
	var hz := lerpf(half.y, top.y, t)
	var y := rise * pow(t, bend) + lift * pow(absf(u), 3.0) * (1.0 - t) * (1.0 - t)
	return c + [Vector3(u * hx, y, hz), Vector3(hx, y, -u * hz), Vector3(-u * hx, y, -hz), Vector3(-hx, y, u * hz)][side]


## Thatch over a box, its ridge along x: thick, shaggy at the eaves, a roll of straw on the ridge held by crossed canes.
## hip: how much shorter the ridge is than the eaves on each side (0: gables).
static func thatch(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y: float, rise: float, salt: int, ramp := STRAW, hip := 0.45, over := 0.2) -> void:
	var c := Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	var half := Vector2((x1 - x0) * 0.5 + over, (z1 - z0) * 0.5 + over)
	var ridge := maxf(half.x - hip, 0.06)
	roof(b, c, half, Vector2(ridge, 0), rise, 0.85, -0.03, 0.17, ramp, Surf.THATCH, salt, 5, 3)
	var t := c + Vector3(0, rise + 0.02, 0)
	K.cyl(b, t - Vector3(ridge + 0.05, 0, 0), t + Vector3(ridge + 0.05, 0, 0), 0.1, 0.1, ramp, salt + 40, K.mass(t.y - 0.3, t.y + 0.1), 6, ramp[1], ramp[1])
	var n := maxi(2, roundi(ridge / 0.32))
	for i in n:
		var x := lerpf(-ridge * 0.85, ridge * 0.85, float(i) / (n - 1))
		for s: float in [-1.0, 1.0]:
			K.beam(b, t + Vector3(x - 0.05 * s, -0.17, s * 0.3), t + Vector3(x + 0.05 * s, 0.2, -s * 0.09), 0.055, DRY, salt + 41, K.mass(t.y - 0.5, t.y + 0.3))


## A pointed cap of thatch over a round or small thing.
static func cap(b: Models.Builder, c: Vector3, r: float, rise: float, salt: int, ramp := STRAW) -> void:
	var m := K.mass(c.y - 0.3, c.y + rise)
	K.cyl(b, c - Vector3(0, 0.12, 0), c, r * 0.97, r, [ramp[0], ramp[1], ramp[1], ramp[2], ramp[2]], salt, m, 10, ramp[0])
	K.cyl(b, c, c + Vector3(0, rise * 0.55, 0), r, r * 0.5, ramp, salt + 3, m, 10, null, null, 0.4)
	K.cyl(b, c + Vector3(0, rise * 0.55, 0), c + Vector3(0, rise, 0), r * 0.5, 0.05, ramp, salt + 6, m, 10, null, null, 0.4)
	for t: float in [0.2, 0.5, 0.78]:  # hoops of split bamboo hold the straw down
		var at: float = lerpf(r, r * 0.5, t / 0.55) if t < 0.55 else lerpf(r * 0.5, 0.05, (t - 0.55) / 0.45)
		K.cyl(b, c + Vector3(0, rise * t - 0.02, 0), c + Vector3(0, rise * t + 0.03, 0), at + 0.035, at + 0.015, DRY, salt + 12, m, 10)
	K.cyl(b, c + Vector3(0, rise * 0.9, 0), c + Vector3(0, rise + 0.14, 0), 0.075, 0.05, DRY, salt + 9, null, 6, null, DRY[3])


## Four walls of mud or matting between corner posts of bamboo. Returns the sides as P.room does.
static func hut(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, salt: int, ramp := LOAM) -> Array:
	var m := K.mass(y0 - 0.3, y1 + 0.2)
	var all := P.sides(x0, x1, z0, z1)
	for k in 4:
		var n := maxi(1, roundi(all[k][1] / 0.8))
		for i in n:
			P.panel(b, all[k][0], all[k][1] * i / n, all[k][1] * (i + 1) / n, y0 - (0.3 if y0 < 0.01 else 0.0), y1, 0.0, K.shade(ramp, m, (y0 + y1) * 0.5, 0.0, salt + k * 5 + i, 0.14), Surf.THATCH if ramp == K.REED else Surf.PLASTER)
	for x: float in [x0, x1]:
		for z: float in [z0, z1]:
			cane(b, Vector3(x, y0 - 0.2, z), Vector3(x, y1 + 0.02, z), 0.06, DRY, salt + 30, 2, m)
	return all


## A floor of split bamboo on legs.
static func stilts(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y: float, salt: int) -> void:
	var m := K.mass(-0.3, y + 0.2)
	K.block(b, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, y - 0.08, (z0 + z1) * 0.5)), Vector3(x1 - x0, 0.08, z1 - z0), DRY, salt, m)
	for i in maxi(2, roundi((x1 - x0) / 0.7) + 1):
		for z: float in [z0 + 0.07, z1 - 0.07]:
			K.beam(b, Vector3(lerpf(x0 + 0.07, x1 - 0.07, float(i) / maxi(1, roundi((x1 - x0) / 0.7))), -0.25, z), Vector3(lerpf(x0 + 0.07, x1 - 0.07, float(i) / maxi(1, roundi((x1 - x0) / 0.7))), y - 0.06, z), 0.085, K.BARK, salt + 1 + i, m)


## A low fence of canes between two points.
static func fence(b: Models.Builder, from: Vector3, to: Vector3, h: float, salt: int, ramp := DRY) -> void:
	var n := maxi(1, roundi(from.distance_to(to) / 0.36))
	for i in n + 1:
		K.beam(b, from.lerp(to, float(i) / n) - Vector3(0, 0.1, 0), from.lerp(to, float(i) / n) + Vector3(0, h * (0.92 + K.rnd(i, salt) * 0.16), 0), 0.055, ramp, salt + i)
	for y: float in [0.45, 0.85]:
		K.beam(b, from + Vector3(0, h * y, 0), to + Vector3(0, h * y, 0), 0.05, ramp, salt + 20)


## Something spread on a mat to dry.
static func mat(b: Models.Builder, at: Vector3, size: Vector2, yaw: float, ramp: Array, salt: int) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	K.block(b, xf, Vector3(size.x, 0.05, size.y), K.REED, salt, K.mass(-0.1, 0.1))
	K.block(b, xf.translated_local(Vector3(0, 0.05, 0)), Vector3(size.x - 0.14, 0.045, size.y - 0.14), ramp, salt + 1, K.mass(-0.1, 0.12))


## A bed or terrace held by an edge: water or earth in it, green rows standing in that if asked.
static func plot(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y: float, fill: Color, surf: int, edge: Array, rows: int, salt: int, green := RICE) -> void:
	K.block(b, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, -0.3, (z0 + z1) * 0.5)), Vector3(x1 - x0, y + 0.3, z1 - z0), edge, salt, K.mass(-0.2, y + 0.15))
	P.face(b, [Vector3(x0 + 0.08, y + 0.008, z0 + 0.08), Vector3(x1 - 0.08, y + 0.008, z0 + 0.08), Vector3(x1 - 0.08, y + 0.008, z1 - 0.08), Vector3(x0 + 0.08, y + 0.008, z1 - 0.08)], fill, Vector3.UP, surf)
	for r in rows:
		var z := lerpf(z0 + 0.2, z1 - 0.16, (r + 0.0) / maxi(1, rows - 1)) if rows > 1 else (z0 + z1) * 0.5
		var n := maxi(1, roundi((x1 - x0 - 0.24) / 0.2))
		for i in n:
			var p := Vector3(lerpf(x0 + 0.17, x1 - 0.17, float(i) / maxi(1, n - 1)), y, z + 0.05 * (K.rnd(i, salt + r) - 0.5))
			for s: float in [-1.0, 1.0]:  # two leaning blades
				P.face(b, [p + Vector3(-0.07, 0, 0), p + Vector3(0.07, 0, 0), p + Vector3(0.06 * s + 0.02, 0.17 + 0.05 * K.rnd(i, salt + r + 3), 0.03 * s)], green[2 + int(K.rnd(i * 3 + r, salt + 7 + int(s)) * 2.9)], Vector3(0, 1, 0.6))


# --- tier 2: posts, glazed tiles ------------------------------------------------------------

## A swung roof of green glazed tiles over a box, its ridge along x with ends that turn up. hip as in thatch().
static func glazed(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y: float, rise: float, salt: int, hip := 0.42, over := 0.24, lift := 0.16) -> void:
	var c := Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	var half := Vector2((x1 - x0) * 0.5 + over, (z1 - z0) * 0.5 + over)
	var top := Vector2(maxf(half.x - hip, 0.0), 0)
	roof(b, c, half, top, rise, 1.45, lift, 0.07, JADE, Surf.TILES, salt, 4, 3)
	_hips(b, c, half, top, rise, lift, salt)
	var t := c + Vector3(0, rise + 0.03, 0)
	if top.x > 0.1:
		K.beam(b, t - Vector3(top.x, 0, 0), t + Vector3(top.x, 0, 0), 0.12, RIDGE, salt + 60, K.mass(t.y - 0.3, t.y + 0.1))
		for s: float in [-1.0, 1.0]:
			K.beam(b, t + Vector3(s * (top.x - 0.02), 0.03, 0), t + Vector3(s * (top.x + 0.1), 0.17, 0), 0.09, GOLD, salt + 61)
	else:
		K.cyl(b, t - Vector3(0, 0.05, 0), t + Vector3(0, 0.2, 0), 0.08, 0.04, GOLD, salt + 62, null, 6, null, GOLD[3])


## A skirt of the same tiles round a tower that goes on above it.
static func skirt(b: Models.Builder, c: Vector3, half: Vector2, top: Vector2, rise: float, salt: int, lift := 0.15) -> void:
	roof(b, c, half, top, rise, 1.35, lift, 0.07, JADE, Surf.TILES, salt, 4, 2)
	_hips(b, c, half, top, rise, lift, salt)


static func _hips(b: Models.Builder, c: Vector3, half: Vector2, top: Vector2, rise: float, lift: float, salt: int) -> void:
	var up := Vector3(0, 0.02, 0)
	for side: int in [0, 2]:
		for u: float in [-1.0, 1.0]:
			var p := [0.0, 0.45, 1.0].map(func(t: float) -> Vector3: return _on_roof(c, half, top, rise, 1.4, lift, side, u, t) + up)
			K.beam(b, p[0], p[1], 0.07, RIDGE, salt + 50, K.mass(c.y - 0.2, c.y + rise))
			K.beam(b, p[1], p[2], 0.07, RIDGE, salt + 51, K.mass(c.y - 0.2, c.y + rise))


## A hall on a low plinth: pale walls between red posts, a red beam under the eaves. Returns the sides.
static func hall(b: Models.Builder, x0: float, x1: float, z0: float, z1: float, y1: float, salt: int, y0 := 0.0, walls := LIME) -> Array:
	var m := K.mass(y0 - 0.3, y1 + 0.1)
	if y0 < 0.3:
		K.block(b, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, y0 - 0.3, (z0 + z1) * 0.5)), Vector3(x1 - x0 + 0.16, 0.38, z1 - z0 + 0.16), PLINTH, salt + 90, K.mass(-0.3, 0.2))
	var all := P.sides(x0, x1, z0, z1)
	for k in 4:
		P.panel(b, all[k][0], 0.0, all[k][1], y0, y1, 0.0, K.shade(walls, m, (y0 + y1) * 0.5, 0.0, salt + k, 0.1), Surf.PLASTER)
		P.panel(b, all[k][0], 0.0, all[k][1], y1 - 0.13, y1, 0.035, LACQUER[2], Surf.PLASTER)
		var n := maxi(1, roundi(all[k][1] / 0.62))
		for i in n + (0 if k % 2 else 1):
			var x: float = all[k][1] * i / n
			post(b, all[k][0] * Vector3(x, y0, 0.0), y1 - y0, salt + 10 + k * 7 + i, 0.09)
	return all


static func post(b: Models.Builder, at: Vector3, h: float, salt: int, thick := 0.1) -> void:
	K.beam(b, at, at + Vector3(0, h - 0.02, 0), thick, LACQUER, salt, K.mass(at.y - 0.3, at.y + h + 0.2))


## A lattice window, light behind its paper.
static func lattice(b: Models.Builder, f: Transform3D, x: float, y: float, w: float, h: float, salt: int) -> void:
	P.panel(b, f, x - w * 0.5, x + w * 0.5, y, y + h, 0.02, PAPER.darkened(0.06 * (salt % 3)), Surf.PLASTER)
	for i in maxi(1, roundi(w / 0.13)) + 1:
		var a := lerpf(x - w * 0.5, x + w * 0.5, float(i) / maxi(1, roundi(w / 0.13)))
		P.panel(b, f, a - 0.02, a + 0.02, y, y + h, 0.03, LACQUER[1])
	for yy: float in [y, y + h * 0.5, y + h]:
		P.panel(b, f, x - w * 0.5 - 0.02, x + w * 0.5 + 0.02, yy - 0.02, yy + 0.02, 0.035, LACQUER[1])


## A double door in red with a gold bar across.
static func doors(b: Models.Builder, f: Transform3D, x: float, y: float, w: float, h: float, open := false) -> void:
	P.panel(b, f, x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, y, y + h + 0.06, 0.02, LACQUER[0], Surf.BOARDS)
	P.panel(b, f, x - w * 0.5, x + w * 0.5, y, y + h, 0.035, K.HOLE if open else LACQUER[3], -1 if open else Surf.BOARDS)
	if not open:
		P.panel(b, f, x - w * 0.5, x + w * 0.5, y + h * 0.45, y + h * 0.45 + 0.06, 0.045, GOLD[3])
		P.panel(b, f, x - 0.015, x + 0.015, y, y + h, 0.05, LACQUER[0])


## A round opening in a wall, framed.
static func moon(b: Models.Builder, f: Transform3D, x: float, y: float, r: float, inside: Color) -> void:
	for e: Array in [[r + 0.07, 0.022, PLINTH[3]], [r, 0.034, inside]]:
		var ring := []
		for i in 13:
			var a := i * TAU / 12.0
			ring.append(f * Vector3(x + cos(a) * e[0], maxf(y + sin(a) * e[0], 0.0), e[1]))
		for i in 12:
			P.face(b, [f * Vector3(x, y, e[1]), ring[i], ring[i + 1]], e[2], f.basis.z, Surf.PLASTER if e[2] != inside else -1)


## A red paper lantern, hanging from `at`.
static func lantern(b: Models.Builder, at: Vector3, salt: int, s := 1.0) -> void:
	var m := K.mass(at.y - 0.6 * s, at.y - 0.1)
	K.cyl(b, at - Vector3(0, 0.26 * s, 0), at - Vector3(0, 0.16 * s, 0), 0.06 * s, 0.1 * s, K.GLOW.slice(0, 3) + K.GLOW.slice(1, 3), salt, m, 6, GOLD[1])
	K.cyl(b, at - Vector3(0, 0.16 * s, 0), at - Vector3(0, 0.05 * s, 0), 0.1 * s, 0.06 * s, K.GLOW.slice(0, 3) + K.GLOW.slice(1, 3), salt + 1, m, 6, null, GOLD[2])
	K.beam(b, at - Vector3(0, 0.05, 0), at, 0.045, GOLD, salt + 2)


## A stone lantern.
static func stone_lantern(b: Models.Builder, at: Vector3, salt: int) -> void:
	var m := K.mass(at.y - 0.2, at.y + 0.6)
	K.block(b, Transform3D(Basis(), at), Vector3(0.22, 0.07, 0.22), PLINTH, salt, m)
	K.block(b, Transform3D(Basis(), at + Vector3(0, 0.07, 0)), Vector3(0.1, 0.22, 0.1), PLINTH, salt + 1, m)
	K.block(b, Transform3D(Basis(), at + Vector3(0, 0.29, 0)), Vector3(0.18, 0.14, 0.18), [K.GLOW[2], K.GLOW[2], K.GLOW[3], K.GLOW[3], K.GLOW[4]], salt + 2, m)
	K.cyl(b, at + Vector3(0, 0.43, 0), at + Vector3(0, 0.55, 0), 0.2, 0.04, PLINTH, salt + 3, m, 4, PLINTH[0], PLINTH[3])


## A tree with a trunk of its own, `h` tall: pine, or anything Trees knows.
static func tree(b: Models.Builder, at: Vector3, h: float, kind := "pine") -> void:
	K.bush(b, at, h / 0.42, kind)


## A round-bellied glazed jar.
static func jar(b: Models.Builder, at: Vector3, s: float, ramp: Array, band: Variant, salt: int) -> void:
	var m := K.mass(at.y - 0.1, at.y + 0.6 * s)
	var p := [[0.0, 0.1], [0.24, 0.2], [0.4, 0.18], [0.5, 0.08], [0.57, 0.1]]
	for k in p.size() - 1:
		K.cyl(b, at + Vector3(0, p[k][0] * s, 0), at + Vector3(0, p[k + 1][0] * s, 0), p[k][1] * s, p[k + 1][1] * s, band if band != null and k == 1 else ramp, salt + k, m, 7, null, K.HOLE if k == p.size() - 2 else null)


## A flat round tray of basketwork with something in it.
static func tray(b: Models.Builder, at: Vector3, r: float, fill: Color, salt: int) -> void:
	K.cyl(b, at, at + Vector3(0, 0.06, 0), r * 0.9, r, DRY, salt, K.mass(at.y - 0.1, at.y + 0.1), 8, DRY[0], DRY[3])
	K.face_round(b, at + Vector3(0, 0.066, 0), Vector3.UP, r * 0.8, fill, salt + 1, 7)


## A person who belongs to the model and doesn't move: a robe, a head, two arms as they are given (from the shoulder).
## Built round the origin, facing +z; 0.5 tall.
static func person(b: Models.Builder, robe: Array, arms: Array, salt: int, sits := false, lean := 0.0) -> void:
	var skin := [Color("9c6a4a"), Color("b98058"), Color("cc946a"), Color("dba67c"), Color("e4b68e")]
	var ramp := [robe[0], robe[0], robe[1], robe[1], robe[2]]
	var h := 0.24 if sits else 0.36
	var top := Vector3(0, h, lean)
	K.cyl(b, Vector3(0, 0, 0.05 if sits else 0.0), top, 0.12 if sits else 0.1, 0.07, ramp, salt, K.mass(-0.1, h), 6)
	K.lump(b, top + Vector3(0, 0.0, lean * 0.15), Vector3(0.062, 0.13, 0.062), skin, salt + 1, null, 6, 2)
	K.lump(b, top + Vector3(0, 0.07, lean * 0.15 - 0.012), Vector3(0.066, 0.075, 0.062), [Color("2a2226"), Color("2a2226"), Color("3a2e2c"), Color("3a2e2c"), Color("4a3a34")], salt + 2, null, 6, 1)
	for k in arms.size():
		K.beam(b, top + Vector3((k * 2 - 1) * 0.07, -0.04, 0), arms[k], 0.045, ramp if k == 0 else ramp, salt + 3 + k)


## A tall narrow flag on a pole.
static func banner(b: Models.Builder, at: Vector3, h: float, dye: Array, salt: int) -> void:
	cane(b, at, at + Vector3(0, h, 0), 0.04, DRY, salt, 2)
	var f := Transform3D(Basis(), at + Vector3(0.03, 0, 0))
	P.panel(b, f, 0.0, 0.24, h * 0.4, h * 0.97, 0.0, dye[1], Surf.PLASTER)
	P.panel(b, f, 0.06, 0.18, h * 0.62, h * 0.8, 0.012, GOLD[3], Surf.PLASTER)


## A drum on its stand, the skin to the front.
static func drum(b: Models.Builder, at: Vector3, r: float, salt: int) -> void:
	var c := at + Vector3(0, r + 0.2, 0)
	K.cyl(b, c - Vector3(0, 0, 0.2), c + Vector3(0, 0, 0.2), r, r, LACQUER, salt, null, 10, LIME[1], LIME[3])
	K.face_round(b, c + Vector3(0, 0, 0.206), Vector3.BACK, r * 0.4, LACQUER[3], salt + 1, 8)
	for s: float in [-1.0, 1.0]:
		beam_pair(b, at, s * r * 0.8, 0.2, r * 0.7 + 0.1, salt + 2)


static func beam_pair(b: Models.Builder, at: Vector3, x: float, z: float, h: float, salt: int) -> void:
	for s: float in [-1.0, 1.0]:
		K.beam(b, at + Vector3(x * 1.15, 0, z * s), at + Vector3(x * 0.8, h, z * s * 0.6), 0.06, LACQUER, salt)


## Rammed earth: a block in visible stripes.
const RAMMED := [[Color("86683e"), Color("9a7a4a"), Color("ab8a56"), Color("b99862"), Color("c6a872")], [Color("9a7a4a"), Color("b08e5a"), Color("c0a06a"), Color("cdae7a"), Color("d8bc8a")]]

static func rammed(b: Models.Builder, xf: Transform3D, size: Vector3, salt: int, step := 0.16) -> void:
	var n := maxi(1, roundi(size.y / step))
	for k in n:
		K.block(b, xf.translated_local(Vector3(0, size.y * k / n, 0)), Vector3(size.x - 0.02 * (k % 2), size.y / n, size.z - 0.02 * (k % 2)), RAMMED[k % 2], salt + k, K.mass(-0.4, maxf(size.y, 0.8) + 0.2), 0.12)
