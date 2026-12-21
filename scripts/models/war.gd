extends "res://scripts/models/kit.gd"
## War buildings: barracks, armourer, bowyer, watchtower and the pirates' stockade.


# --- war: barracks, armourer, bowyer, watchtower, and the pirates' stockade --------------------------------

const BRONZE := Color("b98d3e")


## A round shield standing or hung on edge: a bronze rim, a painted face and an emblem, facing yaw.
static func _shield(b: Builder, p: Vector3, yaw: float, r: float, face: Color, mark: Color) -> void:
	var f := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2)
	var out := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	for k in 3:
		var m := CylinderMesh.new()
		m.top_radius = [r, r * 0.84, r * 0.3][k]
		m.bottom_radius = m.top_radius
		m.height = 0.03
		m.radial_segments = 14
		m.rings = 1
		b.add(m, Transform3D(f, p + out * (k * 0.008)), [BRONZE, face, mark][k], S.PLAIN)


## A panoply on a cross-post: crested helmet, bronze cuirass, greaves at the foot, a shield leaning on it.
static func _panoply(b: Builder, p: Vector3, yaw: float, crest: Color, face: Color) -> void:
	b.box(Vector3(0.05, 0.85, 0.05), p, WOOD_DARK, yaw, S.PLAIN)
	b.box(Vector3(0.42, 0.04, 0.05), p + Vector3(0, 0.62, 0), WOOD_DARK, yaw, S.PLAIN)
	b.box(Vector3(0.26, 0.3, 0.16), p + Vector3(0, 0.36, 0), BRONZE, yaw, S.PLAIN)  # the cuirass
	b.box(Vector3(0.28, 0.06, 0.18), p + Vector3(0, 0.3, 0), BRONZE.darkened(0.15), yaw, S.PLAIN)
	b.ball(0.11, p + Vector3(0, 0.82, 0), BRONZE, 1.15, 10, S.PLAIN)  # the helmet and its crest
	b.box(Vector3(0.04, 0.1, 0.26), p + Vector3(0, 0.9, 0), crest, yaw, S.PLAIN)
	for s in [-1, 1]:
		b.box(Vector3(0.06, 0.2, 0.06), p + Basis(Vector3.UP, yaw) * Vector3(s * 0.07, 0, 0.1), BRONZE.darkened(0.08), yaw, S.PLAIN)
	_shield(b, p + Basis(Vector3.UP, yaw) * Vector3(0.24, 0.24, 0.1), yaw + 0.3, 0.2, face, Color("1e1a18"))


## A straw practice man: a post with a crossbar, a stuffed sack body and head, a battered old shield.
static func _dummy(b: Builder, p: Vector3, yaw: float, s: int) -> void:
	b.box(Vector3(0.05, 0.75, 0.05), p, WOOD_DARK, yaw, S.PLAIN)
	b.box(Vector3(0.36, 0.04, 0.04), p + Vector3(0, 0.55, 0), WOOD, yaw, S.PLAIN)
	b.ball(0.13, p + Vector3(0, 0.45, 0), Color("d8c08a"), 1.4, 8, S.PLAIN)
	b.ball(0.07, p + Vector3(0, 0.72, 0), Color("cdb47c"), 1.0, 6, S.PLAIN)
	for k in 3:  # straw poking out where the spears went in
		b.box(Vector3(0.012, 0.06, 0.012), p + Vector3(-0.05 + k * 0.05, 0.42 + _r(s, k) * 0.15, 0.13), Color("e8d49a"), yaw, S.PLAIN)
	if s % 2 == 0:
		_shield(b, p + Basis(Vector3.UP, yaw) * Vector3(-0.15, 0.4, 0.08), yaw, 0.15, Color("8a7a5a"), Color("5a4a3a"))


## An archery butt: straw bales with a painted target, arrows stuck in it.
static func _butt(b: Builder, p: Vector3, yaw: float, s: int) -> void:
	var f := Basis(Vector3.UP, yaw)
	b.box(Vector3(0.6, 0.22, 0.3), p, Color("d8c08a"), yaw, S.PLAIN)
	b.box(Vector3(0.55, 0.2, 0.28), p + Vector3(0, 0.22, 0), Color("cdb47c"), yaw, S.PLAIN)
	var face := p + f * Vector3(0, 0.25, 0.16)
	for k in 3:
		var m := CylinderMesh.new()
		m.top_radius = [0.2, 0.13, 0.06][k]
		m.bottom_radius = m.top_radius
		m.height = 0.02
		m.radial_segments = 12
		m.rings = 1
		b.add(m, Transform3D(f * Basis(Vector3.RIGHT, PI / 2), face + f * Vector3(0, 0, k * 0.006)), [Color("f0e6d2"), Color("b8302a"), Color("1e1a18")][k], S.PLAIN)
	for k in 4:
		var o := Vector3((_r(s, k) - 0.5) * 0.3, (_r(s, k + 9) - 0.5) * 0.28, 0.05)
		b.slab(Vector3(0.012, 0.012, 0.22), Transform3D(f, face + f * o), Color("c9a86a"), S.PLAIN)


## The barracks (strategeion): where citizens learn to fight in the phalanx. Over its six hexes: at the back, the
## soldiers' hall, plastered stone under a tiled roof with a pillared porch to the drill ground, shields hung
## along its wall and a rack of spears; at the back left a bronze trophy of captured armour beside a small altar
## of Ares; in front, the drill ground of beaten sand with straw men to thrust at, archery butts at the far end,
## a water trough, and the gate between two pillars hung with red banners.
static func _barracks(b: Builder) -> void:
	var hall := Vector3(0.95, 0, -1.1)
	_walls(b, Vector3(2.7, 0.8, 0.85), hall, LIME)
	b.box(Vector3(2.72, 0.16, 0.87), hall, Color("b8a890"), 0.0, S.STONE)  # a stone footing
	_gable(b, Vector3(2.7, 0.42, 0.85), hall + Vector3(0, 0.8, 0), ROOF, 0.16)
	b.box(Vector3(0.14, 0.4, 0.14), hall + Vector3(-1.0, 1.0, -0.15), HONEY, 0.0, S.STONE)  # the cook-fire chimney
	b.columns(hall + Vector3(-1.25, 0, 0.75), hall + Vector3(1.25, 0, 0.75), 6, 0.68, LIME.darkened(0.04), 0.06)
	b.box(Vector3(2.7, 0.06, 0.1), hall + Vector3(0, 0.68, 0.75), WOOD, 0.0, S.PLAIN)
	b.slab(Vector3(2.76, 0.04, 0.42), Transform3D(Basis(Vector3.RIGHT, 0.3), hall + Vector3(0, 0.79, 0.58)), ROOF, S.TILES)
	b.box(Vector3(2.7, 0.03, 0.4), hall + Vector3(0, 0, 0.6), Color("cfc3a6"), 0.0, S.PLAIN)  # the porch floor
	for k in 5:  # shields hung along the wall under the porch, each painted differently
		_shield(b, hall + Vector3(-1.05 + k * 0.52, 0.42, 0.44), 0.0, 0.14, [Color("e8e0c8"), Color("b8302a"), Color("1e1a18"), BRONZE, Color("e8e0c8")][k], [Color("1e1a18"), Color("e8e0c8"), Color("c9a03a"), Color("9a2e24"), Color("b8302a")][k])
	_door(b, hall + Vector3(0.1, 0, 0.43), 0.0, WOOD)
	for k in 7:  # a rack of spears leaning against the porch's end
		b.slab(Vector3(0.016, 1.0, 0.016), Transform3D(Basis(Vector3.BACK, 0.12), hall + Vector3(1.45 + k * 0.035, 0.48, 0.35 + (k % 2) * 0.05)), WOOD, S.PLAIN)
		b.box(Vector3(0.024, 0.06, 0.01), hall + Vector3(1.51 + k * 0.035, 0.98, 0.35 + (k % 2) * 0.05), Color("d8d2c4"), 0.0, S.PLAIN)
	b.box(Vector3(0.1, 0.06, 0.4), hall + Vector3(1.47, 0.55, 0.38), WOOD_DARK, 0.0, S.PLAIN)

	# the trophy and Ares's altar at the back left
	var tp := Vector3(-1.45, 0, -0.85)
	_panoply(b, tp, 0.4, Color("b8302a"), Color("1e1a18"))
	b.box(Vector3(0.3, 0.3, 0.3), tp + Vector3(0.55, 0, 0.15), HONEY, 0.2, S.STONE)
	b.box(Vector3(0.36, 0.05, 0.36), tp + Vector3(0.55, 0.3, 0.15), MARBLE, 0.2, S.PLAIN)
	b.ball(0.05, tp + Vector3(0.55, 0.38, 0.15), Color("f0a03a"), 1.5, 5, S.PLAIN)
	_cypress(b, tp + Vector3(-0.45, 0, -0.35), 1.3)
	_cypress(b, tp + Vector3(1.0, 0, -0.45), 1.1)

	# the drill ground: straw men in a row, archery butts at the far end, a water trough
	for k in 3:
		_dummy(b, Vector3(-1.75 + k * 0.55, 0, 0.55 + (k % 2) * 0.12), 0.0, k)
	_butt(b, Vector3(2.1, 0, 0.85), -1.3, 3)
	_butt(b, Vector3(2.15, 0, 0.1), -1.5, 7)
	for k in 3:  # spent arrows in the sand
		b.slab(Vector3(0.01, 0.01, 0.2), Transform3D(Basis(Vector3.UP, 1.4 + k * 0.2), Vector3(1.7 + k * 0.1, 0.02, 0.5 + k * 0.15)), Color("c9a86a"), S.PLAIN)
	b.box(Vector3(0.7, 0.18, 0.24), Vector3(0.1, 0, 0.25), HONEY, 0.0, S.STONE)  # the trough
	b.box(Vector3(0.62, 0.02, 0.17), Vector3(0.1, 0.17, 0.25), WATER, 0.0, S.PLAIN)
	_amphora(b, Vector3(0.55, 0, 0.18), 0.8)
	# the gate: two pillars with red banners at the front left
	for x in [-2.6, -1.9]:
		b.box(Vector3(0.16, 0.85, 0.16), Vector3(x, 0, 1.25), LIME, 0.0, S.PLASTER)
		b.box(Vector3(0.2, 0.05, 0.2), Vector3(x, 0.85, 1.25), MARBLE, 0.0, S.PLAIN)
		b.box(Vector3(0.14, 0.42, 0.02), Vector3(x, 0.38, 1.34), Color("a8322a"), 0.0, S.PLAIN)
		b.box(Vector3(0.06, 0.06, 0.025), Vector3(x, 0.56, 1.35), Color("c9a03a"), 0.0, S.PLAIN)
	_low_wall(b, Vector3(-1.82, 0, 1.3), Vector3(-0.6, 0, 1.55))
	_tufts(b, [Vector3(-2.8, 0, 0.3), Vector3(2.6, 0, 1.3), Vector3(-0.3, 0, 1.5), Vector3(2.5, 0, -1.4)])
	b.spot = Vector3(-0.6, 0, 0.95)  # the drill master, facing his straw men


## The armourer (hoplopoieion): a smithy for bronze. On the back hex the forge under a tiled roof on posts, its
## hearth glowing, leather bellows, a tall stone chimney; the anvil on its stump in front with a breastplate
## being beaten; on the right hex two finished panoplies on stands; on the left a lime-washed store with shields
## leaning on it; in the yard oxhide-shaped bronze ingots, a bundle of hides, the quench trough and a grindstone.
static func _armoury(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.0, 0, -1.25))
	_open_shed(b, f, 1.5, 0.9, 0.95, 1.3, LIME, 131)
	var hearth := f * Vector3(-0.35, 0, -0.15)
	b.box(Vector3(0.6, 0.35, 0.45), hearth, HONEY, 0.12, S.STONE)
	b.box(Vector3(0.42, 0.05, 0.3), hearth + Vector3(0, 0.35, 0), Color("e8702a"), 0.12, S.PLAIN)  # the coals
	b.ball(0.08, hearth + Vector3(0.05, 0.42, 0.02), Color("f6b04a"), 0.7, 6, S.PLAIN)
	b.box(Vector3(0.22, 1.4, 0.22), hearth + Vector3(-0.15, 0.3, -0.18), HONEY.darkened(0.05), 0.12, S.STONE)  # the chimney
	for i in 3:
		b.ball(0.07 + i * 0.04, hearth + Vector3(-0.12 + i * 0.05, 1.85 + i * 0.2, -0.2), Color(0.55, 0.53, 0.52).lightened(i * 0.12), 0.8, 6, S.PLAIN)
	b.ball(0.13, f * Vector3(-0.85, 0.22, -0.1), Color("7a5232"), 0.6, 8, S.PLAIN)  # the bellows, leather bags
	b.ball(0.13, f * Vector3(-0.85, 0.22, 0.15), Color("6a4628"), 0.6, 8, S.PLAIN)
	var anvil := f * Vector3(0.35, 0, 0.35)
	b.cyl(0.14, 0.28, anvil, Color("7a5a3a"), 0.13, 8, S.PLAIN)
	b.box(Vector3(0.3, 0.1, 0.14), anvil + Vector3(0, 0.28, 0), Color("4a4a50"), 0.12, S.PLAIN)
	b.box(Vector3(0.18, 0.05, 0.12), anvil + Vector3(0.02, 0.38, 0), BRONZE, 0.12, S.PLAIN)  # a breastplate taking shape
	_tool(b, f * Vector3(0.62, 0, 0.1), 0.2, Color("4a4a50"))
	b.box(Vector3(1.2, 0.04, 0.14), f * Vector3(0.1, 0.6, -0.35), WOOD, 0.12, S.PLAIN)  # a shelf of helmets
	for k in 4:
		b.ball(0.08, f * Vector3(-0.35 + k * 0.28, 0.7, -0.35), BRONZE.lightened(k * 0.03), 1.15, 8, S.PLAIN)
	# finished armour on the right hex
	_panoply(b, Vector3(0.75, 0, -0.15), -0.5, Color("b8302a"), Color("e8e0c8"))
	_panoply(b, Vector3(1.05, 0, 0.4), -0.7, Color("1e1a18"), Color("b8302a"))
	# the store on the left hex, shields stacked against it
	var st := Transform3D(Basis(Vector3.UP, PI / 3), Vector3(-0.95, 0, 0.05))
	_cottage(b, st, 0.85, 0.65, 0.62, 0.3, 133, LIME, Color("6f8590"), false, -0.15, [0.22])
	for k in 4:
		_shield(b, Vector3(-0.55 + k * 0.05, 0.17, 0.45 + k * 0.04), 0.5, 0.17, [Color("e8e0c8"), BRONZE, Color("b8302a"), Color("1e1a18")][k], Color("c9a03a"))
	# the yard: bronze ingots in the oxhide shape, hides, the quench trough and a grindstone
	for k in 4:
		var p := Vector3(-0.35 + (k % 2) * 0.32, (k / 2) * 0.05, 1.05 + (k / 2) * 0.05)
		b.box(Vector3(0.26, 0.05, 0.16), p, BRONZE.darkened(0.1), 0.0, S.PLAIN)
		for c in [-1, 1]:
			for d in [-1, 1]:
				b.box(Vector3(0.06, 0.05, 0.05), p + Vector3(c * 0.13, 0, d * 0.08), BRONZE.darkened(0.15), 0.0, S.PLAIN)
	for k in 3:
		b.slab(Vector3(0.42, 0.03, 0.3), Transform3D(Basis(Vector3.UP, 0.3 + k * 0.2), Vector3(0.45, 0.02 + k * 0.03, 1.15)), Color("a87a52").darkened(k * 0.07), S.PLAIN)
	b.box(Vector3(0.55, 0.18, 0.25), Vector3(0.62, 0, 0.55), HONEY, 0.4, S.STONE)
	b.box(Vector3(0.48, 0.02, 0.18), Vector3(0.62, 0.17, 0.55), Color("4a6070"), 0.4, S.PLAIN)
	b.cyl(0.04, 0.3, Vector3(-0.3, 0, 0.55), WOOD_DARK, -1.0, 6, S.PLAIN)  # the grindstone on its frame
	b.add(_wheel_stone(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.3, 0.32, 0.55)), STONE, S.PLAIN)
	_crate(b, Vector3(0.0, 0, 1.55), 0.3)
	_tufts(b, [Vector3(-0.9, 0, 1.0), Vector3(1.0, 0, 1.0), Vector3(0.0, 0, -2.0)])
	b.spot = f * Vector3(0.35, 0, 0.62)  # at the anvil


## The bowyer (toxopoios): bows of seasoned wood, sinew and horn. On the back hex an open shed with strung bows
## and quivers hung on its back wall and the bowyer's bench; on the left a rack where staves season in bundles;
## on the right a shaving horse with a stave clamped in it and a glue pot warming on a small fire; in front a
## straw butt full of arrows for testing, a basket of feathers and a stack of hides.
static func _bowyer(b: Builder) -> void:
	var f := Transform3D(Basis(Vector3.UP, -0.1), Vector3(0.05, 0, -1.2))
	_open_shed(b, f, 1.4, 0.85, 0.95, 1.3, MUD, 141)
	for k in 4:  # strung bows on the back wall: the curved stave and its straight string
		var x := -0.5 + k * 0.33
		for j in 7:
			var a := (j - 3) / 3.0
			_fb(b, f, Vector3(0.03, 0.08, 0.025), Vector3(x + (1.0 - a * a) * 0.06, 0.55 + a * 0.22, -0.36), Color("7a5232").lightened(k * 0.04))
		_fb(b, f, Vector3(0.006, 0.46, 0.006), Vector3(x, 0.55, -0.35), Color("e8e0c8"))
	for k in 2:  # quivers on pegs
		_fb(b, f, Vector3(0.09, 0.3, 0.07), Vector3(0.42 + k * 0.16, 0.28, -0.33), Color("6a4a2e"))
		for j in 3:
			_fb(b, f, Vector3(0.01, 0.07, 0.01), Vector3(0.39 + k * 0.16 + j * 0.03, 0.47, -0.33), Color("e8e0c8"))
	_fb(b, f, Vector3(0.9, 0.06, 0.3), Vector3(-0.1, 0.36, 0.05), WOOD)  # the bench, a stave and horn laid on it
	for x in [-0.45, 0.25]:
		_fb(b, f, Vector3(0.06, 0.36, 0.25), Vector3(x, 0.18, 0.05), WOOD_DARK)
	_fb(b, f, Vector3(0.7, 0.03, 0.04), Vector3(-0.1, 0.41, 0.05), Color("a87a4a"))
	_fb(b, f, Vector3(0.14, 0.04, 0.05), Vector3(0.2, 0.41, 0.12), Color("e0d8c0"))
	# the seasoning rack on the left hex
	var rk := Vector3(-0.95, 0, 0.05)
	for x in [-0.35, 0.35]:
		b.box(Vector3(0.06, 0.9, 0.06), rk + Vector3(x, 0, 0), WOOD_DARK, 0.5, S.PLAIN)
	b.box(Vector3(0.85, 0.05, 0.06), rk + Vector3(0, 0.86, 0), WOOD_DARK, 0.5, S.PLAIN)
	for k in 4:  # bundles of staves leaning on the bar, tied with cord
		var p := rk + Basis(Vector3.UP, 0.5) * Vector3(-0.27 + k * 0.18, 0, 0.12)
		for j in 4:
			b.slab(Vector3(0.025, 0.9, 0.025), Transform3D(Basis(Vector3.RIGHT, -0.18), p + Vector3((j - 1.5) * 0.025, 0.44, 0.0)), Color("a8865a").darkened(_r(k, j) * 0.15), S.PLAIN)
		b.box(Vector3(0.12, 0.03, 0.06), p + Vector3(0, 0.45, -0.07), Color("c8b88e"), 0.5, S.PLAIN)
	# the shaving horse and glue pot on the right hex
	var hs := Vector3(0.9, 0, -0.1)
	b.box(Vector3(0.75, 0.08, 0.14), hs + Vector3(0, 0.3, 0), WOOD, -0.4, S.PLAIN)
	for x in [-0.3, 0.3]:
		b.box(Vector3(0.05, 0.3, 0.2), hs + Basis(Vector3.UP, -0.4) * Vector3(x, 0, 0), WOOD_DARK, -0.4, S.PLAIN)
	b.box(Vector3(0.12, 0.2, 0.12), hs + Basis(Vector3.UP, -0.4) * Vector3(0.12, 0.38, 0), WOOD_DARK, -0.4, S.PLAIN)  # the clamp head
	b.slab(Vector3(0.9, 0.03, 0.04), Transform3D(Basis(Vector3.UP, -0.4) * Basis(Vector3.BACK, 0.15), hs + Basis(Vector3.UP, -0.4) * Vector3(0.1, 0.46, 0)), Color("b8905a"), S.PLAIN)
	var gp := Vector3(0.95, 0, 0.6)
	for k in 3:  # three stones round a small fire, the glue pot on them
		b.ball(0.06, gp + Vector3(cos(k * 2.1) * 0.12, 0.04, sin(k * 2.1) * 0.12), STONE, 0.8, 6, S.PLAIN)
	b.ball(0.05, gp + Vector3(0, 0.05, 0), Color("e8702a"), 0.8, 5, S.PLAIN)
	b.cyl(0.09, 0.14, gp + Vector3(0, 0.1, 0), Color("3a3230"), 0.1, 8, S.PLAIN)
	b.cyl(0.075, 0.01, gp + Vector3(0, 0.24, 0), Color("a87a2a"), -1.0, 8, S.PLAIN)
	b.ball(0.05, gp + Vector3(0.05, 0.38, 0), Color(0.75, 0.74, 0.72), 0.8, 5, S.PLAIN)
	# the front: a test butt full of arrows, feathers, hides
	_butt(b, Vector3(-0.35, 0, 1.45), 0.15, 11)
	_basket(b, Vector3(0.4, 0, 1.15))
	for k in 4:
		b.card(Vector3(0.4 + (k - 1.5) * 0.04, 0.2, 1.15), Vector2(0.07, 0.1), Color("f2ede0") if k % 2 else Color("6a6a70"), C.TUFT, Vector3.UP)
	for k in 3:
		b.slab(Vector3(0.4, 0.03, 0.28), Transform3D(Basis(Vector3.UP, 0.8 + k * 0.25), Vector3(0.45, 0.02 + k * 0.03, 0.65)), Color("a87a52").darkened(k * 0.06), S.PLAIN)
	for k in 6:  # rough staves split from the log, waiting to be shaved
		b.slab(Vector3(0.05, 0.05, 0.85), Transform3D(Basis(Vector3.UP, 1.2 + k * 0.03), Vector3(0.75 + (k % 3) * 0.06, 0.03 + (k / 3) * 0.05, 1.45 + (k % 3) * 0.02)), WOOD.lightened(0.1 - k * 0.03), S.PLAIN)
	b.cyl(0.13, 0.5, Vector3(1.05, 0, 0.85), WOOD_DARK, 0.13, 8, S.PLANKS)  # the log they come from
	for k in 3:  # finished bows on a peg stand, waiting to be strung
		b.slab(Vector3(0.02, 0.62, 0.02), Transform3D(Basis(Vector3.BACK, 0.12 - k * 0.12), Vector3(-0.95 + k * 0.12, 0.33, 1.25)), Color("6b4a2b"), S.PLAIN)
	b.box(Vector3(0.45, 0.05, 0.08), Vector3(-0.83, 0.55, 1.22), WOOD_DARK, 0.0, S.PLAIN)
	_tufts(b, [Vector3(-0.85, 0, 0.9), Vector3(0.95, 0, 1.1), Vector3(-0.2, 0, -2.0)])
	b.spot = f * Vector3(-0.1, 0, 0.35)  # at the bench


## The watchtower (pyrgos): a square tower of fitted honey-coloured ashlar on the left hex, slit windows,
## a timber floor on corbels at the top behind merlons, a beacon brazier, its archer up there (the worker);
## a wooden stair up its side; on the right hex the guards' hut, a bench, a water jar, firewood and arrows.
static func _watchtower(b: Builder) -> void:
	var t := Vector3(-0.8, 0, 0)
	var h := 2.3
	b.box(Vector3(1.0, h, 1.0), t, MUD.lightened(0.08), 0.0, S.PLASTER)  # lime render over rubble
	b.box(Vector3(1.1, 0.45, 1.1), t, Color("a89a82"), 0.0, S.ROCK)  # a battered foot of rough stones
	for p in [Vector3(-0.3, 1.1, 0.505), Vector3(0.505, 1.75, -0.2), Vector3(0.2, 0.62, 0.505)]:  # flaked render showing the stones
		b.box(Vector3(0.22 if p.z > 0.5 else 0.02, 0.16, 0.02 if p.z > 0.5 else 0.22), t + p, Color("a89a82"), 0.0, S.ROCK)
	for y in [0.7, 1.4]:  # slit windows on the two faces the camera sees
		b.box(Vector3(0.06, 0.22, 0.02), t + Vector3(0, y, 0.505), INTERIOR, 0.0, S.PLAIN)
		b.box(Vector3(0.02, 0.22, 0.06), t + Vector3(0.505, y, 0.1), INTERIOR, 0.0, S.PLAIN)
	b.box(Vector3(1.24, 0.08, 1.24), t + Vector3(0, h, 0), WOOD_DARK, 0.0, S.PLANKS)  # the fighting floor on corbels
	for k in 4:
		b.box(Vector3(0.08, 0.1, 0.1), t + Vector3(-0.45 + k * 0.3, h - 0.1, 0.56), WOOD_DARK, 0.0, S.PLAIN)
	for i in 4:  # merlons round the top, gaps between
		for side in 4:
			var o := Vector3(-0.5 + i * 0.33, 0, 0.58)
			var p := Basis(Vector3.UP, side * PI / 2) * o
			b.box(Vector3(0.18, 0.24, 0.08), t + Vector3(p.x, h + 0.08, p.z), HONEY.lightened(0.04), side * PI / 2, S.STONE)
	b.cyl(0.1, 0.12, t + Vector3(0.42, h + 0.08, -0.42), Color("4a4a50"), 0.14, 8, S.PLAIN)  # the beacon brazier
	b.ball(0.08, t + Vector3(0.42, h + 0.24, -0.42), Color("f0a03a"), 1.3, 6, S.PLAIN)
	for k in 8:  # the stair up the right side, on stone brackets
		b.box(Vector3(0.24, 0.05, 0.3), t + Vector3(0.62, 0.25 + k * 0.26, 0.35 - k * 0.1), WOOD, 0.0, S.PLANKS)
	b.box(Vector3(0.04, 0.45, 0.04), t + Vector3(0.74, 2.0, -0.4), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.02, 0.32, 0.5), t + Vector3(0.01, h + 0.5, 0), Color("a8322a"), 0.0, S.PLAIN)  # a red pennant on a pole
	b.box(Vector3(0.04, 0.75, 0.04), t + Vector3(-0.42, h + 0.08, 0.42), WOOD_DARK, 0.0, S.PLAIN)
	b.box(Vector3(0.02, 0.18, 0.28), t + Vector3(-0.42, h + 0.62, 0.56), Color("a8322a"), 0.0, S.PLAIN)
	# the guards' hut on the right hex
	var hut := Transform3D(Basis(Vector3.UP, -0.25), Vector3(0.85, 0, -0.2))
	_cottage(b, hut, 0.85, 0.6, 0.55, 0.28, 151, MUD, Color("6f8590"), false, 0.0, [-0.28])
	b.box(Vector3(0.5, 0.14, 0.14), Vector3(0.7, 0, 0.45), WOOD, -0.25, S.PLAIN)  # a bench and the guards' things
	_amphora(b, Vector3(1.25, 0, 0.3), 0.9)
	_woodpile(b, Vector3(1.2, 0, -0.7), 2, 3)
	for k in 5:
		b.slab(Vector3(0.012, 0.36, 0.012), Transform3D(Basis(Vector3.BACK, 0.25 - k * 0.1), Vector3(0.25 + k * 0.03, 0.18, 0.55)), Color("c9a86a"), S.PLAIN)
	_tufts(b, [Vector3(-1.4, 0, 0.6), Vector3(0.2, 0, 0.75), Vector3(1.5, 0, 0.2)])
	b.spot = t + Vector3(0, h + 0.04, 0.2)  # the archer on top


## The pirates' stockade on an island they hold: a ring of pointed logs with a gate, a watch platform under a
## black flag, an upturned boat for a hut, a longhouse roofed with patched sails, their loot heaped about
## (amphorae, crates, a chest of silver), oars racked against the wall and a fire with a cauldron.
static func _stockade(b: Builder) -> void:
	var n := 76
	for k in n:  # the palisade: an unbroken oval of pointed logs, lower at the front, a gap for the gate
		var a := k * TAU / n
		if absf(wrapf(a - PI / 2, -PI, PI)) < 0.22:
			continue
		var p := Vector3(cos(a) * 2.75, 0, sin(a) * 1.5)
		var h := (0.62 if sin(a) > 0.3 else 0.9) + _r(k, 300) * 0.18
		var c := Color("7a5a42").darkened(_r(k, 301) * 0.25)
		b.cyl(0.1, h, p, c, 0.09, 6, S.PLANKS)
		b.cyl(0.085, 0.16, p + Vector3(0, h, 0), c.lightened(0.1), 0.0, 6, S.PLAIN)  # the sharpened point, fresh wood
	for y in [0.22, 0.5]:  # rails lashed along the inside
		for k in 24:
			var a0 := k * TAU / 24
			var a1 := (k + 1) * TAU / 24
			if absf(wrapf((a0 + a1) * 0.5 - PI / 2, -PI, PI)) < 0.35:
				continue
			var p0 := Vector3(cos(a0) * 2.62, y, sin(a0) * 1.38)
			var p1 := Vector3(cos(a1) * 2.62, y, sin(a1) * 1.38)
			b.slab(Vector3(0.05, 0.05, p0.distance_to(p1)), Transform3D(Basis.looking_at(p1 - p0), (p0 + p1) * 0.5), Color("4e3828"), S.PLAIN)
	for s in [-1, 1]:  # the gate posts, taller, a skull-white boar's jaw over the way in
		b.cyl(0.1, 1.2, Vector3(s * 0.45, 0, 1.48), Color("5a4030"), 0.09, 6, S.PLANKS)
	b.box(Vector3(1.0, 0.08, 0.1), Vector3(0, 1.1, 1.48), Color("5a4030"), 0.0, S.PLAIN)
	# the watch platform and the black flag
	var wp := Vector3(-1.9, 0, -0.45)
	for c in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
		b.box(Vector3(0.07, 1.3, 0.07), wp + Vector3(c.x, 0, c.y), Color("5a4030"), 0.0, S.PLAIN)
	b.box(Vector3(0.7, 0.06, 0.7), wp + Vector3(0, 1.3, 0), Color("6a5040"), 0.0, S.PLANKS)
	b.box(Vector3(0.05, 0.9, 0.05), wp + Vector3(0.28, 1.3, -0.28), Color("3a2a1e"), 0.0, S.PLAIN)
	b.box(Vector3(0.02, 0.32, 0.5), wp + Vector3(0.28, 1.9, -0.05), Color("1e1a1a"), 0.0, S.PLAIN)
	b.box(Vector3(0.025, 0.08, 0.1), wp + Vector3(0.28, 2.0, -0.02), Color("e8e0c8"), 0.0, S.PLAIN)
	# the upturned boat on posts: their hut
	var hull := Vector3(0.75, 0, -0.75)
	for x in [-0.6, 0.6]:
		b.box(Vector3(0.08, 0.45, 0.08), hull + Vector3(x, 0, 0), Color("5a4030"), 0.0, S.PLAIN)
	b.add(_boat_hull(), Transform3D(Basis(Vector3.BACK, PI), hull + Vector3(0, 0.75, 0)), Color("3a2e26"), S.PLANKS)
	b.box(Vector3(1.5, 0.05, 0.08), hull + Vector3(0, 0.5, 0.3), Color("a8322a"), 0.0, S.PLAIN)  # a red wale stripe
	# the longhouse of patched sails at the back right
	var lh := Transform3D(Basis(Vector3.UP, 0.15), Vector3(1.75, 0, 0.0))
	_fb(b, lh, Vector3(0.9, 0.5, 0.8), Vector3(0, 0.25, 0), Color("7a6a58"), S.PLANKS)
	for side in [-1, 1]:
		_fb(b, lh * Transform3D(Basis(Vector3.RIGHT, side * 0.7), Vector3()), Vector3(1.0, 0.04, 0.6), Vector3(0, 0.62 + 0.0, side * 0.2), Color("d8c8a8"))
	for k in 3:  # patches of red and black sailcloth
		_fb(b, lh * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3()), Vector3(0.22, 0.045, 0.2), Vector3(-0.3 + k * 0.3, 0.64, 0.2), [Color("a8322a"), Color("2e2a2a"), Color("6a2a22")][k])
	# the loot, the fire and the oars
	for k in 4:
		_amphora(b, Vector3(-0.6 + k * 0.2, 0, 0.25 + (k % 2) * 0.12), 0.8)
	_crate(b, Vector3(0.2, 0, 0.55), 0.4, Color("6a5040"))
	_crate(b, Vector3(0.25, 0.24, 0.5), 0.9, Color("7a6048"))
	b.box(Vector3(0.36, 0.22, 0.24), Vector3(-0.95, 0, 0.75), Color("5a3a22"), 0.3, S.PLAIN)  # the chest of silver, open
	b.box(Vector3(0.3, 0.04, 0.18), Vector3(-0.95, 0.22, 0.75), Color("d8d8d0"), 0.3, S.PLAIN)
	b.box(Vector3(0.36, 0.22, 0.04), Vector3(-0.98, 0.22, 0.62), Color("5a3a22"), 0.3, S.PLAIN)
	var fire := Vector3(0.5, 0, 0.05)
	for k in 6:
		b.ball(0.06, fire + Vector3(cos(k) * 0.18, 0.03, sin(k) * 0.18), STONE, 0.7, 6, S.PLAIN)
	b.ball(0.08, fire + Vector3(0, 0.06, 0), Color("e8702a"), 0.8, 6, S.PLAIN)
	b.cyl(0.13, 0.16, fire + Vector3(0, 0.15, 0), Color("2e2a2a"), 0.1, 8, S.PLAIN)
	for s in [-1, 1]:
		b.slab(Vector3(0.03, 0.55, 0.03), Transform3D(Basis(Vector3.BACK, s * 0.35), fire + Vector3(s * 0.15, 0.25, 0)), Color("4a3a2a"), S.PLAIN)
	for k in 5:  # oars racked against the palisade
		b.slab(Vector3(0.03, 1.1, 0.05), Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(-0.2 + k * 0.12, 0.52, -1.25)), Color("8a6a48"), S.PLAIN)
		b.box(Vector3(0.1, 0.25, 0.02), Vector3(-0.2 + k * 0.12, 0.0, -1.15), Color("8a6a48"), 0.0, S.PLAIN)
	_tufts(b, [Vector3(-2.4, 0, 0.6), Vector3(2.5, 0, -0.7), Vector3(-0.5, 0, -1.0), Vector3(1.2, 0, 1.0)])
	b.spot = Vector3(0, 0, 0)


static func _boat_hull() -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(1.6, 0.4, 0.75)
	return m
