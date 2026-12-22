extends RefCounted
## Shared pieces for models grown the way the trees are: many small parts, each with its own facing,
## colour from a ramp by its height in the mass. The models in `scripts/models/grown/` are built of it, and of `scripts/grown_parts.gd`.

const Trees := preload("res://scripts/trees.gd")
const S := PixelArt.Surf

const PLASTER := [Color("8a7a62"), Color("b09a78"), Color("cbb892"), Color("e0d0ae"), Color("f0e6d0")]
const MUD := [Color("7a6248"), Color("9a7c58"), Color("b8946c"), Color("d0ae84"), Color("e2c49a")]
const STONE := [Color("6a6670"), Color("8b857f"), Color("aaa08c"), Color("bdb094"), Color("cfc3a4")]
const TILE := [Color("6a3024"), Color("8c4030"), Color("a84e36"), Color("c06040"), Color("d47850")]
const ROOF := [Color("4a2320"), Color("672f29"), Color("823c32"), Color("9a4b3c"), Color("b05c49")]  # old tiles burnt dark: the Spartans' fort
const THATCH := [Color("6a5430"), Color("8a7040"), Color("a8884c"), Color("c4a45c"), Color("d8bc74")]
const WOOD := [Color("41302f"), Color("5f4433"), Color("82603f"), Color("a47f52"), Color("c49f6a")]
const BARK := [Color("3a2f33"), Color("54423a"), Color("6e5745"), Color("887055"), Color("a08768")]
const CLAY := [Color("6a3828"), Color("8a4a32"), Color("a85c3c"), Color("c4744c"), Color("d89068")]
const CLOTH := [Color("7f7680"), Color("a69a8c"), Color("c5b79c"), Color("d6c9ab"), Color("e4d8bb")]
const REED := [Color("6a5830"), Color("867244"), Color("a08850"), Color("b89c60"), Color("ccb474")]
const DARK := Color("2a2226")
const EARTH := [Color("4a3636"), Color("634a3c"), Color("7f6048"), Color("987658"), Color("af8d6b")]
const SACK := [Color("8c7c66"), Color("b3a07c"), Color("d0be94"), Color("dac79a"), Color("e6d4a8")]
const GRAIN := [Color("7c5a34"), Color("a57d3a"), Color("c69c45"), Color("d9b559"), Color("e8cb76")]
const METAL := [Color("3a3d4a"), Color("505460"), Color("6a6e76"), Color("868a8e"), Color("a2a5a4")]  # KIT.md: IRON
const GLOW := [Color("a83a24"), Color("d0562a"), Color("ec7c30"), Color("f2a044"), Color("f4c062")]
const RED := [Color("7c2a30"), Color("7c2a30"), Color("b23c34"), Color("b23c34"), Color("d0604a")]
const NET := [Color("3a3430"), Color("4e463c"), Color("665a4a"), Color("7c6e58"), Color("908068")]  # fishing nets, tarred
const HOLE := Color("33272b")  # the inside of openings: never pure black


static func rnd(i: int, s: int) -> float:
	return float(posmod(hash(Vector2i(i, s)), 10007)) / 10007.0


## A shrub grown like a small tree: a dark lump covered with many leaf sprays.
static func bush(b: Models.Builder, at: Vector3, s: float, kind := "oak") -> void:
	if b.green == null:
		b.green = Models.Builder.new()
	var t := Models.Builder.new()
	var form: int = Trees.count(kind) - 1
	Trees._grow(t, kind, form, 1)
	var high := 0.0
	for v in t.verts:
		high = maxf(high, v.y)
	var tall := 0.42 * s
	for i in t.verts.size():
		b.green.verts.append(at + t.verts[i] * tall / maxf(high, 0.01))
		b.green.colors.append(t.colors[i])
		b.green.sizes.append(t.sizes[i] * tall / maxf(high, 0.01))
	b.green.normals.append_array(t.normals)
	b.green.uvs.append_array(t.uvs)


# --- the kit of tasks/modelling/KIT.md: big pieces, shaded by height in their mass --------------------------
# What the models in scripts/models/grown/ use.

## A gradient from y = low (darkest) to y = high (lightest). Everything drawn with it is shaded between the two.
class Mass:
	var low := 0.0
	var high := 1.0

	func _init(lo := 0.0, hi := 1.0) -> void:
		low = lo
		high = maxf(hi, lo + 0.01)

	func tall(y: float) -> float:
		return clampf((y - low) / (high - low), 0.0, 1.0)


static func mass(low: float, high: float) -> Mass:
	return Mass.new(low, high)


## STYLE.md: half by the height in the mass, a little by how far it faces up, the rest chance. The sun is not in it:
## the game's light shades the side away from it by itself.
static func shade(ramp: Array, m: Mass, y: float, up: float, salt: int, jitter := 0.2) -> Color:
	var light := 0.10 + 0.50 * m.tall(y) + 0.28 * (up * 0.5 + 0.5) + (rnd(salt, 24) - 0.5) * jitter
	return ramp[clampi(int(light * ramp.size()), 0, ramp.size() - 1)]


## The pixel texture a ramp is painted with, so that every piece has the grain of its stuff, as a leaf spray has
## its leaves (user, 2026-12-22: "its not a pixel style i want"). Plain only for metal, embers and openings.
static func surface_of(col: Color) -> int:
	for e: Array in [[WOOD, S.PLANKS], [BARK, S.BOARDS], [CLOTH, S.PLASTER], [SACK, S.PLASTER], [RED, S.PLASTER], [GRAIN, S.THATCH],
			[THATCH, S.THATCH], [REED, S.THATCH], [STONE, S.ROCK], [EARTH, S.DIRT], [TILE, S.TILES], [ROOF, S.TILES], [PLASTER, S.PLASTER], [MUD, S.PLASTER], [CLAY, S.PLASTER], [NET, S.THATCH]]:
		if Color(col, 1.0) in e[0]:
			return e[1]
	return S.PLAIN


## One face of four (or three) corners, counter-clockwise from outside, lit as if it faced `facing`. Its texture
## follows from its colour (`surface_of`) unless `surf` is given, laid in world units like the other solid faces.
static func piece(b: Models.Builder, p: Array, col: Color, facing: Vector3, surf := -1) -> void:
	col.a = PixelArt.code(surface_of(col) if surf < 0 else surf)
	var n := facing.normalized()
	var corners: Array = [0, 2, 1] if p.size() == 3 or p[3] == p[2] else [0, 2, 1, 0, 3, 2]  # three corners: one triangle
	var fn: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0])
	if fn.length() < 1e-6 and p.size() > 3:
		fn = ((p[2] as Vector3) - p[0]).cross((p[3] as Vector3) - p[0])
	fn = fn.normalized() if fn.length() > 1e-6 else n
	var tx := Vector3.UP.cross(fn)
	tx = Vector3.RIGHT if tx.length() < 0.05 else tx.normalized()
	var ty := fn.cross(tx)
	for k: int in corners:
		b.verts.append(p[k])
		b.normals.append(n)
		b.colors.append(col)
		b.uvs.append(Vector2((p[k] as Vector3).dot(tx), (p[k] as Vector3).dot(ty)))
		b.sizes.append(Vector2.ZERO)


## A box standing on xf.origin (the middle of its foot). Its sides lean up a little toward the light; no underside.
static func block(b: Models.Builder, xf: Transform3D, size: Vector3, ramp: Array, salt: int, m: Mass = null, jitter := 0.2) -> void:
	var h := size * 0.5
	var o := Vector3(0, h.y, 0)
	if m == null:
		m = Mass.new((xf * Vector3.ZERO).y, (xf * Vector3(0, size.y, 0)).y)
	var k := 0
	for f: Array in [[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP], [Vector3.RIGHT, Vector3.FORWARD, Vector3.UP],
			[Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD]]:
		var n: Vector3 = f[0]
		var r: Vector3 = f[1] * h
		var u: Vector3 = f[2] * h
		var c := o + n * h
		var wn: Vector3 = (xf.basis * n).normalized()
		var col := shade(ramp, m, (xf * c).y, wn.y, salt + k, jitter)
		piece(b, [xf * (c - r - u), xf * (c + r - u), xf * (c + r + u), xf * (c - r + u)], col, wn + Vector3(0, 0.35, 0))
		k += 1


## A round body along any axis, r0 at `a`, r1 at `c`. caps: a colour, a ramp (shaded as facing up) or null for open.
static func cyl(b: Models.Builder, a: Vector3, c: Vector3, r0: float, r1: float, ramp: Array, salt: int, m: Mass = null,
		sides := 8, cap_a: Variant = null, cap_c: Variant = null, jitter := 0.2) -> void:
	var d := (c - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	if m == null:
		m = Mass.new(minf(a.y, c.y) - maxf(r0, r1) * absf(u.y + v.y), maxf(a.y, c.y) + maxf(r0, r1))
	var turn := rnd(salt, 3) * TAU
	for s in sides:
		var a0 := turn + s * TAU / sides
		var a1 := turn + (s + 1) * TAU / sides
		var o0 := u * cos(a0) + v * sin(a0)
		var o1 := u * cos(a1) + v * sin(a1)
		var w0 := 0.94 + rnd(s, salt + 5) * 0.12
		var w1 := 0.94 + rnd((s + 1) % sides, salt + 5) * 0.12
		var q := [a + o0 * r0 * w0, a + o1 * r0 * w1, c + o1 * r1 * w1, c + o0 * r1 * w0]
		var n := (o0 + o1).normalized()
		var mid: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
		piece(b, q, shade(ramp, m, mid.y, n.y, salt + s * 7, jitter), n + Vector3(0, 0.3, 0))
	for e: Array in [[a, -d, r0, cap_a], [c, d, r1, cap_c]]:
		if e[3] == null:
			continue
		var at: Vector3 = e[0]
		var n: Vector3 = e[1]
		var r: float = e[2]
		var col: Color = e[3] if e[3] is Color else shade(e[3], m, at.y, maxf(n.y, 0.4), salt + 90)
		for s in sides:
			var a0 := turn + s * TAU / sides
			var a1 := turn + (s + 1) * TAU / sides
			var p0 := at + (u * cos(a0) + v * sin(a0)) * r * (0.94 + rnd(s, salt + 5) * 0.12)
			var p1 := at + (u * cos(a1) + v * sin(a1)) * r * (0.94 + rnd((s + 1) % sides, salt + 5) * 0.12)
			if n.dot(d) > 0.0:
				piece(b, [at, p0, p1], col, n)
			else:
				piece(b, [at, p1, p0], col, n)


## A round body standing up: KIT.md's drum.
static func drum(b: Models.Builder, at: Vector3, r0: float, r1: float, h: float, ramp: Array, salt: int, top: Variant = null, sides := 9, m: Mass = null) -> void:
	cyl(b, at, at + Vector3(0, h, 0), r0, r1, ramp, salt, m, sides, null, top)


## A timber, pole or leg: square, closed at both ends.
static func beam(b: Models.Builder, from: Vector3, to: Vector3, thick: float, ramp: Array, salt: int, m: Mass = null) -> void:
	var x := (to - from).normalized()
	var z := x.cross(Vector3.UP if absf(x.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := z.cross(x)
	var foot := (from + to) * 0.5 - y * thick * 0.5
	if m == null:
		m = Mass.new(minf(from.y, to.y), maxf(from.y, to.y) + thick)
	block(b, Transform3D(Basis(x, y, z), foot), Vector3((to - from).length() + thick * 0.4, thick, thick), ramp, salt, m, 0.15)
	var cap := Transform3D(Basis(x, y, z), foot)  # the underside, so a beam in the air is closed
	var hx := ((to - from).length() + thick * 0.4) * 0.5
	var hz := thick * 0.5
	piece(b, [cap * Vector3(-hx, 0, -hz), cap * Vector3(hx, 0, -hz), cap * Vector3(hx, 0, hz), cap * Vector3(-hx, 0, hz)], shade(ramp, m, foot.y, -0.5, salt + 9), -y + Vector3(0, 0.3, 0))


## A soft half-round shape on the ground: sack, heap of chips, a mule's body.
static func lump(b: Models.Builder, at: Vector3, size: Vector3, ramp: Array, salt: int, m: Mass = null, sides := 7, rings := 3) -> void:
	if m == null:
		m = Mass.new(at.y, at.y + size.y)
	for k in rings:
		for s in sides:
			var q := []
			for e: Array in [[s, k], [s + 1, k], [s + 1, k + 1], [s, k + 1]]:
				var v: float = float(e[1]) / rings * PI * 0.5
				var a: float = e[0] * TAU / sides + salt
				var wob := 0.92 + rnd(int(e[0]) % sides + int(e[1]) * 9, salt) * 0.16
				q.append(at + Vector3(cos(a) * cos(v) * size.x, sin(v) * size.y, -sin(a) * cos(v) * size.z) * Vector3(wob, 1.0 if e[1] == rings else wob, wob))
			var mid: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
			var n: Vector3 = ((mid - at) / size).normalized()
			piece(b, q, shade(ramp, m, mid.y, n.y, salt + s * 3 + k * 11, 0.3), n + Vector3(0, 0.2, 0))


## A field stone: a squashed lump of a few broad faces.
static func rock(b: Models.Builder, at: Vector3, size: Vector3, salt: int, ramp := STONE) -> void:
	lump(b, at, size, ramp, salt, null, 5, 2)


## A mound with a frayed foot: chips, sawdust, grain.
static func heap(b: Models.Builder, at: Vector3, r: float, h: float, ramp: Array, salt: int) -> void:
	lump(b, at, Vector3(r, h, r * 0.9), ramp, salt, null, 9, 2)


## Cloth from a top edge (t0 to t1) down to a foot (f0 to f1), in folds: a tent side, an awning, a hide.
static func sheet(b: Models.Builder, t0: Vector3, t1: Vector3, f0: Vector3, f1: Vector3, sag: float, ramp: Array, salt: int, m: Mass = null, cols := 5, rows := 3) -> void:
	if m == null:
		m = Mass.new(minf(f0.y, f1.y), maxf(t0.y, t1.y))
	var out := (t1 - t0).cross(f0 - t0).normalized()
	var at := func(i: float, k: float) -> Vector3:
		var top: Vector3 = t0.lerp(t1, i / cols)
		var foot: Vector3 = f0.lerp(f1, i / cols)
		var fold := (0.5 if int(i) % 2 == 0 else -0.5) * 0.045 * sin(k / rows * PI) if i > 0 and i < cols else 0.0
		return top.lerp(foot, k / rows) - out * (sag * sin(k / rows * PI) - fold)
	for i in cols:
		for k in rows:
			var q := [at.call(float(i), float(k)), at.call(float(i + 1), float(k)), at.call(float(i + 1), float(k + 1)), at.call(float(i), float(k + 1))]
			var mid: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
			var n: Vector3 = ((q[1] as Vector3) - q[0]).cross((q[3] as Vector3) - q[0]).normalized()
			if n.dot(out) < 0.0:
				n = -n
			var col := shade(ramp, m, mid.y, n.y, salt + i * 5 + k * 17, 0.25)
			piece(b, q, col, n + Vector3(0, 0.25 * (1 if i % 2 else 0), 0))


## A flat round face, `sides` triangles: a cut log end, a millstone, a lid.
static func face_round(b: Models.Builder, at: Vector3, n: Vector3, r: float, col: Color, salt: int, sides := 7) -> void:
	n = n.normalized()
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var turn := rnd(salt, 3) * TAU
	for s in sides:
		var a0 := turn + s * TAU / sides
		var a1 := turn + (s + 1) * TAU / sides
		piece(b, [at, at + (u * cos(a0) + v * sin(a0)) * r, at + (u * cos(a1) + v * sin(a1)) * r], col, n + Vector3(0, 0.2, 0))


## A trunk lying from a to c: bark round it, the cut ends pale with a darker heart. `ends`: 2 both, 1 only at c.
static func trunk(b: Models.Builder, a: Vector3, c: Vector3, r: float, salt: int, m: Mass = null, ends := 2, sides := 7) -> void:
	cyl(b, a, c, r, r * 0.93, BARK, salt, m, sides, null, null, 0.45)  # bark: each side its own tone
	var d := (c - a).normalized()
	for e: Array in [[c + d * 0.003, d, r * 0.93], [a - d * 0.003, -d, r]].slice(0, ends):
		var light: Color = WOOD[4] if rnd(salt, 31 + int(e[1].z * 5.0)) < 0.6 else WOOD[3]
		face_round(b, e[0], e[1], e[2], light, salt, sides)
		if r >= 0.15:  # a darker heart, where it is big enough to be seen
			face_round(b, e[0] + e[1] * 0.004, e[1], e[2] * 0.4, WOOD[2], salt + 1, 4)


## A fire in a ring of stones: crossed sticks, embers and a few flames.
static func fire(b: Models.Builder, at: Vector3, s: float, salt: int) -> void:
	for i in 7:
		var a := i * TAU / 7.0 + rnd(i, salt) * 0.3
		rock(b, at + Vector3(cos(a), 0, sin(a)) * 0.2 * s, Vector3(0.09, 0.07, 0.08) * s, salt + i)
	for i in 3:
		var a := i * PI / 3.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a)) * 0.15 * s
		beam(b, at - d + Vector3(0, 0.03, 0), at + d + Vector3(0, 0.07, 0), 0.05 * s, BARK, salt + 10 + i)
	lump(b, at, Vector3(0.11, 0.05, 0.1) * s, GLOW, salt + 20, null, 6, 1)
	for i in 3:  # flames: upright slivers in the lightest tones
		var o := Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.04 * s
		var w := Vector3(0.035, 0, 0) * s
		var tip := at + o + Vector3(0, (0.2 + rnd(i, salt) * 0.08) * s, 0)
		piece(b, [at + o - w + Vector3(0, 0.04, 0), at + o + w + Vector3(0, 0.04, 0), tip], GLOW[3 + i % 2], Vector3(0, 0.6, 1))


## A tool: "axe" (head at `to`) or "saw" (a long blade from `from` to `to`, a handle across each end).
static func tool(b: Models.Builder, from: Vector3, to: Vector3, kind: String, salt: int) -> void:
	match kind:
		"axe":
			beam(b, from, to, 0.04, WOOD, salt)
			var d := (to - from).normalized()
			var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.BACK).normalized()
			var head := Transform3D(Basis(side, d, side.cross(d)), to - d * 0.06 + side * 0.03)
			block(b, head, Vector3(0.17, 0.11, 0.035), METAL, salt + 1)
		"saw":
			var d := (to - from).normalized()
			var up := Vector3(1, 0, 0).cross(d).normalized() if absf(d.x) < 0.9 else Vector3.BACK
			var blade := [METAL[2], METAL[3], METAL[3], METAL[4], METAL[4]]  # bright steel, so it shows against wood
			block(b, Transform3D(Basis(up.cross(d).normalized(), d, up), (from + to) * 0.5 - d * (to - from).length() * 0.5), Vector3(0.12, (to - from).length(), 0.014), blade, salt + 2)
			for e: Vector3 in [from, to]:
				var across := up.cross(d).normalized() * 0.16
				beam(b, e - across, e + across, 0.045, WOOD, salt + 3)
