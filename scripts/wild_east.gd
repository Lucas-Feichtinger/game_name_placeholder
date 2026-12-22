extends RefCounted
## What grows and lies on the Jade isles, where it differs from the Greek islands (see Wild, whose things it adds to):
## pillars of karst with crooked pines on their heads, bamboo groves, camphor and cedar woods with a maple or a ginkgo
## glowing in them, willows and lotus along the rivers, ferns, silver grass and azaleas, fan palms and round boulders
## on the beaches. An island with jade in it is highland (pines, cedars, maples), the others are lowland.

const BLOOMS := [Color("8a6cc4"), Color("f0c83c"), Color("e8789c"), Color("f6f2ea"), Color("8a6cc4"), Color("e05c50")]  # iris, chrysanthemum, peony, lily


static func highland(w: World, i: int) -> bool:
	return "jade" in w.islands[i]["fertility"]


## What a wood is made of at a place: bamboo stands in groves of its own.
static func grove(p: Vector2) -> bool:
	return Wild.drift("bloom", p * 0.42 + Vector2(900, 0)) > 0.53


# --- stone ---------------------------------------------------------------------------------

## A pillar, `tall` high, and what has taken root on its heads.
static func pillar(m: Wild, at: Vector3, tall: float, h: Vector2i, salt: int) -> void:
	var shape := int(Wild.pick(h, salt) * Rocks.KARST.size())
	var turn := Wild.pick(h, salt + 1) * TAU
	var size := tall * lerpf(0.4, 0.52, Wild.pick(h, salt + 2))
	var up := tall / (1.72 * size)
	m.put("rock:karst%d" % shape, at, turn, size, h, Color.WHITE, Color(0.1, 0, 0, 0), up)
	var n := 0
	for c: Array in Rocks.KARST[shape]:
		var o := Vector3(c[0], 0, c[1]).rotated(Vector3.UP, turn) * size
		var head := at + o + Vector3(0, c[4] * size * up - 0.12 * size, 0)
		n += 1
		if head.y - at.y < 1.2 or Wild.pick(h, salt + 10 + n) < 0.12:
			continue
		var small := clampf(tall * 0.085, 0.42, 0.85)
		m.put("tree:cloudpine%d" % int(Wild.pick(h, salt + 20 + n) * 4.0), head, Wild.pick(h, salt + 30 + n) * TAU, small, h)
		for k in 2:
			var a := Wild.pick(h, salt + 40 + n * 2 + k) * TAU
			m.put("plant:" + ("azalea" if Wild.pick(h, salt + 60 + n + k) < 0.3 else "fern"), head + Vector3(cos(a), -0.1, sin(a)) * size * 0.14, a, small * 1.3, h)


## The planned pillars (IslandMaker's towers) stand over their steep little summits.
static func towers(m: Wild, tiles: Array[Vector2i]) -> void:
	var here := {}
	for h in tiles:
		here[h] = true
	for s: IslandMaker.Summit in m.world.summits:
		var h := Tile.from_plane(s.at)
		if not here.has(h) or not m.world.island.has(h) or m.world.region(m.world.island[h]) != "east":
			continue
		if Vector2(s.sides[0].x, s.sides[0].y).length() < 2.2:
			continue  # an ordinary mountain
		pillar(m, Vector3(s.at.x, m.land.natural_at(s.at) - s.top - 0.3, s.at.y), s.top * 1.3 + 1.0, h, 300)


## In the sea: a pillar, eaten away at the waterline, with its rubble.
static func stack(m: Wild, mid: Vector2, h: Vector2i) -> void:
	var tall := m.r.randf_range(3.4, 6.4)
	pillar(m, Vector3(mid.x, -0.7, mid.y), tall, h, 300)
	for k in m.r.randi_range(1, 3):
		var p := mid + Vector2.from_angle(m.r.randf() * TAU) * tall * m.r.randf_range(0.34, 0.5)
		if m.land.height_at(p) < 0.0:
			var s := m.r.randf_range(0.6, 1.2)
			m.put("rock:round%d" % (m.r.randi() % Rocks.KINDS["round"]), Vector3(p.x, -0.2 * s, p.y), m.r.randf() * TAU, s, h, Color.WHITE, Color(1, 0, 0, 0))


## Boulders in the meadow and on the beach, rounded and mossy, two or three in company.
static func boulders(m: Wild, h: Vector2i, mid: Vector2, coast: float) -> void:
	var beach: bool = m.world.terrain[h] == World.T.SAND
	var stony := Wild.drift("stony", mid) + (0.12 if m.world.shelf.get(h, 0) >= 4 else 0.0)
	if not Wild.chief(h, 3 if beach else 2, 3):
		if beach and coast < 2.6 and m.r.randf() < 0.05:
			m.rock("chips", m.near(mid), m.r.randf_range(0.5, 0.9), 0.02, h, INF, 1.0)
		return
	if m.r.randf() > (0.42 if beach else (stony - 0.44) * 3.0):
		return
	var p := m.near(mid, 0.5)
	var size := m.r.randf_range(0.8, 1.9)
	m.rock("round", p, size, 0.1, h, m.r.randf() * TAU, 1.0 if beach else 0.0)
	for n in m.r.randi_range(1, 2):
		m.rock("round", p + Vector2.from_angle(m.r.randf() * TAU) * size * 0.75, size * m.r.randf_range(0.3, 0.5), 0.08, h, m.r.randf() * TAU, 0.7 if beach else 0.1)


# --- plants --------------------------------------------------------------------------------

static func plants(m: Wild, h: Vector2i) -> void:
	var w := m.world
	var r := m.r
	var t: int = w.terrain[h]
	var k := h.y * w.cols + h.x
	var mid := Tile.to_plane(h)
	var wood: float = w.fields["wood"][k]
	var wet: float = w.fields["wet"][k]
	var peak: float = w.fields["peak"][k]
	var coast: float = w.fields["coast"][k]
	var high := highland(w, w.island[h])
	var bank := m.land.bank_at(mid)
	if bank < 2.6:
		_riverside(m, mid, h)
		if t == World.T.RIVER:
			return
	var slope := m.land.rise_at(mid, 0.7).length()
	if t == World.T.ROCK:
		if peak > 1.1 and peak < 9.0 and r.randf() < 0.3:
			m.tree("cloudpine", m.near(mid), h, 0, r.randf() < 0.3)
		if r.randf() < 0.4:
			m.plant("fern" if r.randf() < 0.7 else "azalea", m.near(mid), r.randf_range(0.6, 1.0), h)
		return
	if slope > 1.0:  # the lip of a cliff: a pine leaning out, ferns hanging over it
		var up := m.land.rise_at(mid, 0.5).normalized()
		if Wild.chief(h, 2, 9) and r.randf() < 0.7:
			m.tree("cloudpine", mid + up * 0.7, h, 0, false, 0.8)
		elif r.randf() < 0.5:
			m.plant("fern" if r.randf() < 0.7 else "azalea", mid + up * r.randf_range(0.5, 0.9), r.randf_range(0.8, 1.2), h)
		return
	if t == World.T.SAND:
		if coast > 2.0 and Wild.chief(h, 2, 5) and r.randf() < 0.55:
			m.tree("palm", m.near(mid, 0.5), h, 4)
			if r.randf() < 0.6:
				m.plant("fern", m.near(mid), r.randf_range(0.8, 1.1), h)
		elif coast > 2.4 and r.randf() < 0.24:
			m.plant("plume" if r.randf() < 0.6 else "tuft", m.near(mid), r.randf_range(0.6, 0.9), h, Color.WHITE)
		elif coast > 1.8 and r.randf() < 0.06:
			m.plant("bloom", m.near(mid), 1.0, h, Color("e88cb4"))  # beach roses
		return
	if t == World.T.FOREST:
		var bamboo := grove(mid) and peak < 0.8
		for n in (3 if bamboo else 2):
			var p := m.near(mid, 0.85)
			var deep := w.field_at("wood", p)
			if deep < 0.012:
				if r.randf() < 0.5:
					m.plant("fern" if r.randf() < 0.6 else "azalea", p, r.randf_range(0.8, 1.2), h)
				continue
			if n == 1 and not bamboo and r.randf() < 0.15:
				continue
			var edge := Wild.pick(h, 50 + n) if deep < 0.07 else 1.0
			m.tree("bamboo" if bamboo else _tree(m, high, peak, edge < 0.35), p, h, n, not bamboo and edge > 0.35 and edge < 0.55)
		if r.randf() < 0.4:
			m.plant("fern", m.near(mid), r.randf_range(0.7, 1.1), h)
		return
	# open meadow
	if wood > -0.09 and r.randf() < 0.36:
		m.plant("azalea" if r.randf() < 0.4 else "fern", m.near(mid), r.randf_range(0.8, 1.2), h)
		if r.randf() < 0.22:
			m.tree("bamboo" if grove(mid) else _tree(m, high, peak, true), m.near(mid), h, 0, true)
	if bank > 0.9 and bank < 3.4 and slope < 0.5 and Wild.chief(h, 1, 7) and Wild.pick(h, 8) < 0.55:
		m.tree("willow", m.near(mid, 0.4), h, 3)
	var thicket := Wild.drift("thicket", mid)
	if thicket > 0.65:
		for n in 2:
			if r.randf() < (thicket - 0.58) * 4.0:
				m.plant("azalea" if r.randf() < 0.55 else "fern", m.near(mid), r.randf_range(0.8, 1.25), h)
	elif Wild.chief(h, 3, 5):  # trees standing alone
		var one := r.randf()
		var kind := "camphor" if one < 0.3 else "plum" if one < 0.58 else "ginkgo" if one < 0.74 else "maple" if one < 0.88 else "cloudpine"
		m.tree(kind, m.near(mid, 0.5), h, 4)
	var silver := Wild.drift("golden", mid) - wet * 0.2 + 0.08
	if silver > 0.6:
		for n in 2:
			if r.randf() < (silver - 0.56) * 3.6:
				m.plant("plume", m.near(mid), r.randf_range(0.7, 1.15), h)
	elif r.randf() < 0.32:
		m.plant("tuft", m.near(mid), r.randf_range(0.9, 1.4), h, Color("6f9a4e").lerp(Color("a4b264"), clampf(1.1 - wet, 0.0, 1.0)))
	var bloom := Wild.drift("bloom", mid)
	if bloom > 0.61:
		var tint: Color = BLOOMS[int(Wild.drift("strike", mid * 3.0) * 11.0) % BLOOMS.size()]
		for n in 3:
			if r.randf() < (bloom - 0.56) * 4.0:
				m.plant("bloom", m.near(mid), r.randf_range(0.9, 1.3), h, tint if r.randf() < 0.85 else Color("f6f2ea"))


## A tree of the woods. `rim`: at the edge, where the bright ones stand.
static func _tree(m: Wild, high: bool, peak: float, rim: bool) -> String:
	var pick := m.r.randf()
	if peak > 0.5:
		return "cloudpine" if pick < 0.6 else "cedar"
	if rim:
		return ("maple" if pick < 0.6 else "ginkgo" if pick < 0.75 else "plum") if high else ("plum" if pick < 0.5 else "maple" if pick < 0.7 else "ginkgo" if pick < 0.85 else "camphor")
	if high:
		return "cedar" if pick < 0.5 else "cloudpine" if pick < 0.72 else "maple" if pick < 0.88 else "camphor"
	return "camphor" if pick < 0.7 else "cedar" if pick < 0.88 else "maple" if pick < 0.94 else "ginkgo"


## Lotus on the quiet water, reeds in the shallows, iris, ferns and wet stones on the banks.
static func _riverside(m: Wild, mid: Vector2, h: Vector2i) -> void:
	var r := m.r
	for n in 4:
		var p := m.near(mid)
		var d := m.land.bank_at(p)
		if m.land.rise_at(p, 0.4).length() > 0.9 or m.land.rise_at(p, 1.4).length() > 0.5:
			continue
		if d > -0.3 and d < 0.28 and r.randf() < 0.3:
			m.plant("reeds", p, r.randf_range(0.75, 1.15), h)
		elif d > 0.35 and d < 1.2 and r.randf() < 0.1:
			m.rock("round", p, r.randf_range(0.4, 0.8), 0.12, h, r.randf() * TAU, 0.2)
		elif d > 0.4 and d < 2.2 and r.randf() < 0.36:
			var one := r.randf()
			m.plant("bloom" if one < 0.35 else "fern" if one < 0.75 else "azalea", p, r.randf_range(0.8, 1.2), h, Color("8a6cc4") if one < 0.35 else Color.WHITE)
	if world_water(m, h) and r.randf() < 0.3:
		var p := m.near(mid, 0.6)
		if m.land.bank_at(p) < -0.45 and m.land.rise_at(p, 1.4).length() < 0.4:
			m.put("plant:lotus", Vector3(p.x, m.world.water[h] - 0.02, p.y), r.randf() * TAU, r.randf_range(0.8, 1.1), h)


static func world_water(m: Wild, h: Vector2i) -> bool:
	return m.world.water.has(h)
