class_name Models
extends "res://scripts/models/kit.gd"
## Models built from primitives and sprite cards in code, one mesh each, all with the pixel-art material
## (shaders/world.gdshader, textures from PixelArt). Faces get a surface texture: given explicitly, or
## guessed from the colour (wood browns become planks, light walls plaster, greens leaves...).
## shortcut: hand-made models could replace these later; keep the names so the game code doesn't change.
## The parts live in scripts/models/: base.gd (palette, material, Builder), kit.gd (shared parts) and one script per
## group of buildings; building() dispatches into them.

const Houses := preload("res://scripts/models/houses.gd")
const Civic := preload("res://scripts/models/civic.gd")
const War := preload("res://scripts/models/war.gd")
const Rustic := preload("res://scripts/models/rustic.gd")
const Town := preload("res://scripts/models/town.gd")
const Country := preload("res://scripts/models/country.gd")
const East := preload("res://scripts/models/east.gd")
const Grown := preload("res://scripts/grown.gd")


# --- buildings ---------------------------------------------------------------

## A mirror image of a model: x flipped, and each triangle's winding reversed so its faces still face out.
static func _mirror(src: ArrayMesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var simpler := {}
	for k in src.get_surface_count():
		var arrays := src.surface_get_arrays(k)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in verts.size():
			verts[i].x = -verts[i].x
			normals[i].x = -normals[i].x
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		var lods: Dictionary = src.get_meta("lods", {}).get(k, {}).duplicate()
		if arrays[Mesh.ARRAY_INDEX]:
			arrays[Mesh.ARRAY_INDEX] = _turn_over(arrays[Mesh.ARRAY_INDEX])
			for far in lods:
				lods[far] = _turn_over(lods[far])
		else:
			var sizes: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
			for what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[what] = _turn_over(arrays[what], sizes)
			# the vertex slots themselves swapped, so these index lists already wind the other way
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		mesh.surface_set_material(k, _mirrored_skin(src.surface_get_material(k)))
		simpler[k] = lods
	mesh.set_meta("lods", simpler)
	return mesh


## The second and third corner of every triangle, swapped. Not those of cards (the ones with a size): they turn to the
## camera by themselves, and turned over they would show it their unlit back.
static func _turn_over(a: Variant, sizes := PackedVector2Array()) -> Variant:
	for i in range(0, a.size(), 3):
		if sizes and sizes[i].x > 0.0:
			continue
		var tmp: Variant = a[i + 1]
		a[i + 1] = a[i + 2]
		a[i + 2] = tmp
	return a


## The skin of a sculpted model knows which way each spot faces: on its mirror image that is mirrored too.
static func _mirrored_skin(m: ShaderMaterial) -> ShaderMaterial:
	if m in [material(), Trees.material()]:
		return m
	if not _cache.has(m):
		_cache[m] = m.duplicate()
		_cache[m].set_shader_parameter("flip", -1.0)
	return _cache[m]


## Adds a sculpted model (assets/models, see tools/houses) to a mesh, as a surface of its own, with its simpler
## versions for far away.
static func _add_sculpted(mesh: ArrayMesh, sculpted: String, at: Vector3) -> void:
	var src: ArrayMesh = load("res://assets/models/%s.res" % sculpted)
	var arrays := src.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] += at
	arrays[Mesh.ARRAY_VERTEX] = verts
	var k := mesh.get_surface_count()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], src.get_meta("lods", {}))
	mesh.surface_set_material(k, src.surface_get_material(0))
	var kept: Dictionary = mesh.get_meta("lods", {}) if mesh.has_meta("lods") else {}
	kept[k] = src.get_meta("lods", {})
	mesh.set_meta("lods", kept)


## The model for a building type ("house" uses the tier). Returns {"mesh": ArrayMesh, "spot": Vector3}.
## mirrored: left and right swapped (buildings placed with F).
## plot: the footprint's size on the ground (World.plot_size). Models laid out for the old hex plots are squeezed
## to fit it: each axis only as much as it needs, then shifted inside.
static func building(model: String, tier := 1, variant := 0, mirrored := false, plot := Vector2.ZERO) -> Dictionary:
	if mirrored:
		var mk := "%s%d_%d_m%s" % [model, tier, variant, plot]
		if not _cache.has(mk):
			var m: Dictionary = building(model, tier, variant, false, plot)
			_cache[mk] = {"mesh": _mirror(m["mesh"]), "spot": m["spot"] * Vector3(-1, 1, 1)}
		return _cache[mk]
	var key := "%s%d_%d%s" % [model, tier, variant, plot]
	if not _cache.has(key):
		var b := Builder.new()
		match model:
			"house": Houses._house(b, tier, variant)
			"warehouse": Civic._warehouse(b)
			"harbour": Grown.harbour(b)
			"storehouse": Grown.warehouse(b)
			"temple": Grown.temple(b)
			"agora": Civic._agora(b)
			"bathhouse": Civic._bathhouse(b)
			"gymnasium": Civic._gymnasium(b)
			"shipwright": Civic._shipwright(b)
			"fishery": Grown.fishery(b)
			"murexhut": Country._murexhut(b)
			"barn": Rustic._grainfarm(b)
			"vinehut": Rustic._vinefarm(b)
			"olivehut": Grown.olive(b)
			"flaxhut": Country._flaxfarm(b)
			"sheepfold": Country._sheepfarm(b)
			"goathut": Country._goatfarm(b)
			"clayshed": Country._claypit(b)
			"lumberjack": Grown.lumberjack(b)
			"kiln": Country._charcoal(b)
			"coppermine": Country._coppermine(b)
			"tinmine": Country._tinmine(b)
			"quarry": Country._marblequarry(b, MARBLE)
			"limequarry": Country._limequarry(b, Color("d9cfae"))
			"smelter": Civic._furnace(b, Color("7a3a2a"))
			"foundry": Civic._furnace(b, Color("5a4a3a"))
			"architects": Civic._architects(b)
			"jadehouse": East._jadehouse(b, tier)
			"shrine": East._shrine(b)
			"paddyhut": East._paddyfarm(b)
			"bamboohut": East._bamboocamp(b)
			"incensehut": East._herbgarden(b)
			"lacquerhut": East._lacquergrove(b)
			"mulberryhut": East._mulberryfarm(b)
			"saltpans": East._saltworks(b)
			"jademine": Country._jademine(b)
			"weaver": Rustic._weaver(b)
			"potter": Rustic._potter(b)
			"mill": Rustic._mill(b)
			"bakery": Rustic._bakery(b)
			"barracks": War._barracks(b)
			"armoury": War._armoury(b)
			"bowyer": War._bowyer(b)
			"watchtower": War._watchtower(b)
			"stockade": War._stockade(b)
			"porcelainkiln": East._porcelainworks(b)
			"incensemaker": East._incenseworks(b)
			"lacquerworks": East._lacquerworks(b)
			"silkworms": East._silkworms(b)
			"silkweaver": East._silkweaver(b)
			"jadecarver": East._jadecarver(b)
			"winepress": Town._winepress(b)
			"olivepress": Town._oilpress(b)
			"sailmaker": Town._sailloft(b)
			"tailor": Town._tailor(b)
			"dyeworks": Town._dyeworks(b)
			"parchmenter": Town._parchment(b)
			"stonemason": Town._masonyard(b, Color("d9cfae"))
			"sculptor": Town._studio(b)
			"toolsmith": Town._smithy(b)
			_: push_error("no model for %s" % model)
		var hut := model == "house" and tier == 1
		if plot != Vector2.ZERO and not hut:
			b.fit(plot - Vector2(0.1, 0.1))
		var mesh := b.commit()
		if hut:
			_add_sculpted(mesh, "house1_%d" % variant, Houses.HUT_AT[variant])
		_cache[key] = {"mesh": mesh, "spot": b.spot}
	return _cache[key]


## The stone pier from a harbour out to where ships tie up: a mole of rough blocks with a flagstone top,
## from the quay (z = 0) out along +z, reaching down to the sea bed (top at y = 0, depth below).
## A fishing rowboat, afloat at y 0: a planked hull, thwarts, oars shipped and a heap of net.
static func rowboat() -> ArrayMesh:
	if not _cache.has("rowboat"):
		var b := Builder.new()
		b.slab(Vector3(0.38, 0.16, 0.95), Transform3D(Basis(), Vector3(0, 0.02, 0)), Color("6e4a2e"), S.PLAIN)
		b.slab(Vector3(0.24, 0.16, 0.24), Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 0.02, 0.47)), Color("6e4a2e"), S.PLAIN)  # the bow
		b.slab(Vector3(0.3, 0.03, 0.85), Transform3D(Basis(), Vector3(0, 0.08, 0)), Color("4f7a8a"), S.PLAIN)  # painted inside
		b.slab(Vector3(0.4, 0.03, 0.97), Transform3D(Basis(), Vector3(0, 0.11, 0)), Color("8a6040"), S.PLAIN)  # gunwale
		for z in [-0.2, 0.15]:
			b.slab(Vector3(0.36, 0.03, 0.07), Transform3D(Basis(), Vector3(0, 0.12, z)), WOOD, S.PLAIN)
		for x in [-0.08, 0.08]:
			b.slab(Vector3(0.025, 0.02, 0.9), Transform3D(Basis(Vector3.UP, x), Vector3(x, 0.15, -0.05)), WOOD, S.PLAIN)  # oars
		b.ball(0.12, Vector3(0, 0.12, -0.33), Color("8a8a78"), 0.5, 6, S.PLAIN)  # the net
		_cache["rowboat"] = b.commit()
	return _cache["rowboat"]


static func pier(depth: float, length := 2.0) -> ArrayMesh:
	var key := "pier%d_%d" % [roundi(depth * 10.0), roundi(length * 4.0)]
	if not _cache.has(key):
		var b := Builder.new()
		var d := snappedf(depth, 0.1) + 0.2
		var l := snappedf(length, 0.25)
		b.box(Vector3(0.75, d, l), Vector3(0, -d + 0.06, l * 0.5), RUBBLE, 0.0, S.STONE)
		b.box(Vector3(0.7, 0.03, l), Vector3(0, 0.06, l * 0.5), Color("e6dcc4"), 0.0, S.FLAGS)
		for k in maxi(2, roundi(l / 0.8)):
			b.cyl(0.06, 0.2, Vector3(-0.28, 0.09, l - 0.12 - k * 0.8), STONE, 0.05, 6)
		b.box(Vector3(0.05, 0.6, 0.05), Vector3(0.25, 0.09, l - 0.1), WOOD_DARK, 0.0, S.PLANKS)  # a lamp at the end
		b.cyl(0.08, 0.1, Vector3(0.25, 0.69, l - 0.1), Color("caa24a"), 0.1, 6, S.PLAIN)
		_cache[key] = b.commit()
	return _cache[key]








# --- nature, crops and animals -------------------------------------------------

## Plants, crops, rocks and animals scattered over the terrain (one mesh per kind, drawn many times).
## Kinds with a white base colour (tuft, bloom) are tinted per instance by the terrain.
static func decor(kind: String) -> ArrayMesh:
	if kind in ["tree", "olive"]:  # for the pictures in the build menu; those on the land come from Trees
		return Trees.mesh("pine", 3) if kind == "tree" else Trees.mesh("olive", 0)
	var key := "decor_" + kind
	if not _cache.has(key):
		var b := Builder.new()
		match kind:
			"tuft":
				b.card(Vector3(0, 0.14, 0), Vector2(0.4, 0.34), Color.WHITE, C.TUFT, Vector3.UP)
			"bloom":
				b.card(Vector3(0, 0.16, 0), Vector2(0.34, 0.28), Color.WHITE, C.BLOOM, Vector3.UP)
			"clump":  # tall dry grass
				b.card(Vector3(0, 0.3, 0), Vector2(0.75, 0.66), Color.WHITE, C.CLUMP, Vector3(-0.2, 1, 0.3))
				b.card(Vector3(0.28, 0.22, 0.12), Vector2(0.56, 0.48), Color.WHITE, C.CLUMP, Vector3(-0.2, 1, 0.3))
			"broom":  # Spanish broom, golden in flower
				b.card(Vector3(0, 0.42, 0), Vector2(1.0, 0.95), Color.WHITE, C.BROOM, Vector3(-0.3, 1, 0.4))
				b.card(Vector3(0.36, 0.3, 0.16), Vector2(0.72, 0.68), Color.WHITE, C.BROOM, Vector3(-0.3, 1, 0.4))
			"scrub":  # evergreen maquis: mastic, kermes oak, arbutus
				b.card(Vector3(0, 0.42, 0), Vector2(1.06, 0.98), Color.WHITE, C.SCRUB, Vector3(-0.3, 1, 0.4))
				b.card(Vector3(-0.4, 0.28, 0.14), Vector2(0.74, 0.66), Color.WHITE, C.SCRUB, Vector3(-0.3, 1, 0.4))
			"oleander":
				b.card(Vector3(0, 0.46, 0), Vector2(1.0, 1.0), Color.WHITE, C.OLEANDER, Vector3(-0.3, 1, 0.4))
				b.card(Vector3(0.34, 0.34, -0.12), Vector2(0.8, 0.8), Color.WHITE, C.OLEANDER, Vector3(-0.3, 1, 0.4))
			"reeds":
				b.card(Vector3(0, 0.42, 0), Vector2(0.85, 0.98), Color.WHITE, C.REED, Vector3(0, 1, 0.3))
				b.card(Vector3(0.36, 0.32, 0.14), Vector2(0.7, 0.8), Color.WHITE, C.REED, Vector3(0, 1, 0.3))
			"thyme":
				b.card(Vector3(0, 0.1, 0), Vector2(0.62, 0.56), Color.WHITE, C.THYME, Vector3(-0.2, 1, 0.3))
			"drywall0", "drywall1", "drywall2", "drywall3":  # a short piece of wall, so it can follow a curve
				_drystone(b, -0.28, 0.28, int(kind.right(1)))
			"gate":  # stone gateposts, a plank gate with a brace
				for x in [-0.27, 0.27]:  # rough standing stones as posts, mossy on top
					_rock(b, Transform3D(), Vector3(x, 0.22, 0), Vector3(0.14, 0.5, 0.15), Color("b3a48a"), 3 if x < 0 else 5)
					_rock(b, Transform3D(), Vector3(x, 0.45, 0), Vector3(0.1, 0.04, 0.1), MOSS, 7)
				for yy in [0.1, 0.29]:
					b.box(Vector3(0.43, 0.045, 0.025), Vector3(0, yy, 0), WOOD, 0.0, S.PLAIN)
				for i in 5:
					b.box(Vector3(0.06, 0.3, 0.02), Vector3(-0.17 + i * 0.085, 0.05, 0.02), WOOD.lightened(0.06 * (i % 2)), 0.0, S.PLAIN)
				b.slab(Vector3(0.45, 0.035, 0.02), Transform3D(Basis(Vector3.BACK, 0.42), Vector3(0, 0.22, -0.015)), WOOD_DARK, S.PLAIN)
				for yy in [0.12, 0.31]:
					b.box(Vector3(0.05, 0.03, 0.035), Vector3(-0.21, yy, 0.0), Color("4a4a48"), 0.0, S.PLAIN)  # hinges
			"vine":  # a row of vines on stakes, with grapes
				for x in [-0.6, 0.0, 0.6]:
					b.box(Vector3(0.04, 0.48, 0.04), Vector3(x, 0, 0), WOOD, 0.0, S.PLANKS)
				b.box(Vector3(1.3, 0.02, 0.02), Vector3(0, 0.42, 0), WOOD, 0.0, S.PLAIN)
				for i in 6:
					b.card(Vector3(-0.55 + i * 0.22, 0.32, 0), Vector2(0.3, 0.34), LEAF if i % 2 else Color("6f9447"), C.LEAF, Vector3(0, 1, 0.4))
				for x in [-0.42, 0.04, 0.46]:
					b.ball(0.045, Vector3(x, 0.18, 0.08), Color("5b3a6a"), 1.4, 5, S.PLAIN)
			"wheat":  # a piece of a sown row of ripe wheat: thin straw stalks, each with a heavy bearded ear nodding at the top
				for i in 17:
					var x := -0.26 + i * 0.032 + (_r(i, 81) - 0.5) * 0.03
					var z := (0.05 if i % 2 else -0.05) + (_r(i, 82) - 0.5) * 0.05
					var tall := 0.36 + _r(i, 83) * 0.14
					var lean := Basis(Vector3.BACK, (_r(i, 84) - 0.5) * 0.25) * Basis(Vector3.RIGHT, (_r(i, 85) - 0.5) * 0.25)
					var straw := Color("c9a34e").darkened(_r(i, 86) * 0.15)
					b.slab(Vector3(0.016, tall, 0.016), Transform3D(lean, Vector3(x, 0, z) + lean * Vector3(0, tall * 0.5, 0)), straw, S.PLAIN)
					var top := Vector3(x, 0, z) + lean * Vector3(0, tall, 0)
					var nod := lean * Basis(Vector3.RIGHT, 0.35)  # the ear bends over with its weight
					b.slab(Vector3(0.036, 0.11, 0.03), Transform3D(nod, top + nod * Vector3(0, 0.05, 0)), Color("e2bb55").lightened(_r(i, 87) * 0.12), S.PLAIN)
					b.slab(Vector3(0.008, 0.07, 0.008), Transform3D(nod, top + nod * Vector3(0, 0.13, 0)), Color("ecd28a"), S.PLAIN)  # the awns
				for i in 2:  # a few green-gold leaves low down
					b.slab(Vector3(0.05, 0.1, 0.008), Transform3D(Basis(Vector3.UP, _r(i, 88) * 3.0) * Basis(Vector3.BACK, 0.5), Vector3(-0.12 + i * 0.24, 0.05, 0)), Color("a8a048"), S.PLAIN)
			"flax":
				for i in 2:
					b.card(Vector3(-0.1 + i * 0.2, 0.2, 0), Vector2(0.3, 0.4), Color("7f9a58"), C.TUFT, Vector3.UP)
				b.card(Vector3(0, 0.34, 0.02), Vector2(0.3, 0.2), Color("8fa8e0"), C.BLOOM, Vector3.UP)
			"block":
				b.box(Vector3(0.45, 0.3, 0.35), Vector3.ZERO, Color("e8e3d8"), 0.0, S.MARBLE)
			"clay":
				b.ball(0.3, Vector3.ZERO, Color("9a6235"), 0.5, 6, S.DIRT)
			"sheep":
				b.box(Vector3(0.45, 0.25, 0.28), Vector3(0, 0.15, 0), Color("f2efe6"), 0.0, S.LEAVES)
				b.box(Vector3(0.14, 0.14, 0.14), Vector3(0.28, 0.3, 0), Color("3b3028"), 0.0, S.PLAIN)
				for p in [Vector3(-0.15, 0, -0.08), Vector3(0.15, 0, 0.08)]:
					b.box(Vector3(0.05, 0.15, 0.05), p, Color("3b3028"), 0.0, S.PLAIN)
			"goat":
				b.box(Vector3(0.42, 0.22, 0.2), Vector3(0, 0.18, 0), Color("a87a4a"), 0.0, S.PLAIN)
				b.box(Vector3(0.12, 0.14, 0.12), Vector3(0.26, 0.34, 0), Color("8a5e34"), 0.0, S.PLAIN)
				b.box(Vector3(0.03, 0.1, 0.03), Vector3(0.25, 0.48, 0.03), Color("e8e0c8"), 0.0, S.PLAIN)
				for p in [Vector3(-0.14, 0, -0.06), Vector3(0.14, 0, 0.06)]:
					b.box(Vector3(0.05, 0.18, 0.05), p, Color("6b4a2b"), 0.0, S.PLAIN)
			"rice":
				b.card(Vector3(0, 0.16, 0), Vector2(0.34, 0.34), Color("8cc05a"), C.TUFT, Vector3.UP)
			"bamboo":
				for p in [Vector3(-0.15, 0, 0), Vector3(0.12, 0, 0.1), Vector3(0.02, 0, -0.15)]:
					b.cyl(0.04, 1.4, p, Color("7fae4a"), -1, 5, S.PLAIN)
					b.card(p + Vector3(0, 1.3, 0), Vector2(0.4, 0.4), Color("5f9a3a"), C.LEAF, Vector3.UP)
			"herb":
				b.card(Vector3(0, 0.12, 0), Vector2(0.3, 0.26), Color("5f8f3a"), C.BUSH, Vector3.UP)
				b.card(Vector3(0, 0.16, 0.01), Vector2(0.26, 0.2), Color("c0503a"), C.BLOOM, Vector3.UP)
			"lacquertree":
				_tree(b, Vector3.ZERO, 0.5, Color("6a7a3a"), C.LEAF, 7)
			"mulberry":
				_bush(b, Vector3.ZERO, 1.0, Color("5f8f3a"))
				b.ball(0.04, Vector3(0.12, 0.25, 0.1), Color("3a1a3a"), 1.0, 4, S.PLAIN)
		_cache[key] = b.commit()
	return _cache[key]


## The trireme, bow pointing along +x.
## Ships by kind: trade trireme, war trireme (red sail, shields), pirates (black sail), the Kraken.
static func ship(kind: String) -> ArrayMesh:
	if _cache.has("ship_" + kind):
		return _cache["ship_" + kind]
	var b := Builder.new()
	if kind == "kraken":
		var skin := Color("6a3f6e")
		b.ball(1.5, Vector3(0, 0.4, 0), skin, 1.25, 12)
		for e in [-1, 1]:
			b.ball(0.28, Vector3(1.25, 0.9, e * 0.55), Color("e9d36a"), 1.0, 8)
			b.ball(0.14, Vector3(1.48, 0.95, e * 0.55), Color("1e1a1a"), 1.0, 6)
		for i in 7:  # tentacles arching out of the water
			var a := i * TAU / 7.0 + 0.5
			var dir := Vector3(cos(a), 0, sin(a))
			for j in 9:
				var f := j / 8.0
				b.ball(0.42 - f * 0.28, dir * (1.4 + f * 3.0) + Vector3(0, sin(f * PI) * 2.2, 0), skin.lightened(f * 0.15), 1.0, 8)
	elif kind == "gaulos":
		_gaulos(b)
	else:
		var hull: Color = {"trade": Color("6e4a2e"), "warship": Color("5a3a26"), "pirate": Color("2e2a2a"), "raider": Color("3a2e26")}[kind]
		var sail: Color = {"trade": Color("f2ead6"), "warship": Color("b8432e"), "pirate": Color("26221f"), "raider": Color("6a2a22")}[kind]
		var stripe: Color = {"trade": ROOF, "warship": Color("e9d9b0"), "pirate": Color("a8322a"), "raider": Color("1e1a18")}[kind]
		var length := 3.4 if kind == "warship" else 3.0
		b.box(Vector3(length, 0.3, 0.6), Vector3(0, -0.15, 0), hull)
		b.box(Vector3(length * 0.9, 0.12, 0.66), Vector3(0, 0.15, 0), hull.lightened(0.2))
		b.box(Vector3(0.5, 0.2, 0.3), Vector3(length * 0.55, -0.1, 0), Color("b08a3a") if kind == "warship" else Color("8a7f6a"))  # ram
		b.box(Vector3(0.08, 1.8, 0.08), Vector3(0, 0.25, 0), WOOD)
		b.box(Vector3(0.05, 1.0, 1.2), Vector3(0.05, 0.85, 0), sail)
		b.box(Vector3(0.06, 0.15, 1.22), Vector3(0.06, 1.3, 0), stripe)
		for i in 6:
			for side in [-1, 1]:
				b.box(Vector3(0.05, 0.04, 0.6), Vector3(-1.0 + i * 0.35, 0.05, side * 0.55), Color("c9a06a"))
				if kind == "warship":
					b.cyl(0.13, 0.04, Vector3(-0.9 + i * 0.35, 0.3, side * 0.34), Color("c9a03a") if i % 2 else Color("b8432e"), 0.13, 8)
		b.box(Vector3(0.3, 0.5, 0.3), Vector3(-length * 0.47, 0.15, 0), hull.lightened(0.15))  # stern
		if kind in ["pirate", "raider"]:
			b.box(Vector3(0.02, 0.3, 0.4), Vector3(0, 1.9, 0), Color("1e1a1a"))  # flag
	_cache["ship_" + kind] = b.commit()
	return _cache["ship_" + kind]


## The gaulos, the round merchant ship: a deep tubby hull with no oars, a stern curling up into a goose neck, a
## low prow, one broad square sail with brails, two steering oars at the stern, amphorae and bales on deck.
static func _gaulos(b: Builder) -> void:
	var hull := Color("7a5232")
	var L := 3.3
	for k in 7:  # the hull in slices: fat amidships, rising at both ends
		var x := -L * 0.5 + (k + 0.5) * L / 7.0
		var f := 1.0 - pow(absf(x) / (L * 0.5), 2.0)
		var rise := (1.0 - f) * 0.25
		b.box(Vector3(L / 7.0 + 0.02, 0.42 + rise, 0.3 + f * 0.55), Vector3(x, -0.12 + rise * 0.5, 0), hull.lightened(0.04 * (k % 2)))
	b.box(Vector3(L * 0.86, 0.06, 0.82), Vector3(0, 0.12, 0), Color("a88058"))  # the deck
	b.box(Vector3(L * 0.86, 0.06, 0.05), Vector3(0, 0.12, 0.43), Color("e9d9b0"))  # a painted wale
	b.box(Vector3(L * 0.86, 0.06, 0.05), Vector3(0, 0.12, -0.43), Color("e9d9b0"))
	for k in 6:  # the stern curling up and forward: the goose neck
		var a := k / 5.0 * 2.2
		b.box(Vector3(0.14, 0.14, 0.14), Vector3(-L * 0.5 - 0.05 + sin(a) * 0.3 - 0.15, 0.2 + (1.0 - cos(a)) * 0.35, 0), hull.darkened(0.1))
	b.ball(0.08, Vector3(-L * 0.5 + 0.05, 0.95, 0), Color("c9a03a"), 1.0, 6)  # its gilded head
	b.box(Vector3(0.35, 0.18, 0.18), Vector3(L * 0.52, 0.12, 0), hull.darkened(0.05))  # the low prow
	for e in [-1, 1]:  # painted eyes on the bow
		b.box(Vector3(0.12, 0.08, 0.02), Vector3(L * 0.42, 0.02, e * 0.44), Color("f2ead6"))
		b.box(Vector3(0.05, 0.05, 0.025), Vector3(L * 0.43, 0.02, e * 0.445), Color("1e1a18"))
	for e in [-1, 1]:  # steering oars
		b.box(Vector3(0.7, 0.04, 0.05), Vector3(-L * 0.38, 0.0, e * 0.5), WOOD_DARK)
		b.box(Vector3(0.22, 0.04, 0.12), Vector3(-L * 0.65, -0.15, e * 0.5), WOOD_DARK)
	b.box(Vector3(0.1, 2.2, 0.1), Vector3(0.15, 0.2, 0), WOOD)  # the mast, yard and a broad square sail
	b.box(Vector3(0.08, 0.08, 1.9), Vector3(0.18, 1.95, 0), WOOD)
	b.box(Vector3(0.05, 1.25, 1.8), Vector3(0.22, 1.3, 0), Color("f0e2c0"))
	for k in 4:  # brails: lines down the sail, and a dyed band
		b.box(Vector3(0.06, 1.25, 0.02), Vector3(0.25, 1.3, -0.68 + k * 0.45), Color("d2c09a"))
	b.box(Vector3(0.06, 0.16, 1.81), Vector3(0.25, 1.75, 0), Color("a8322a"))
	for k in 5:  # amphorae in rows and a couple of bales
		b.cyl(0.08, 0.22, Vector3(-0.6 + (k % 3) * 0.22, 0.15, -0.18 + (k / 3) * 0.3), CLAY, 0.04, 8)
	b.box(Vector3(0.35, 0.2, 0.3), Vector3(0.85, 0.25, 0.12), Color("d8c79a"))
	b.box(Vector3(0.3, 0.18, 0.28), Vector3(0.95, 0.25, -0.2), Color("c9b48a"))
	b.box(Vector3(0.45, 0.3, 0.6), Vector3(-1.15, 0.3, 0), Color("8a6a48"))  # a little stern cabin
