class_name Models
extends "res://scripts/models/kit.gd"
## Models built from primitives and sprite cards in code, one mesh each, all with the pixel-art material
## (shaders/world.gdshader, textures from PixelArt). Faces get a surface texture: given explicitly, or
## guessed from the colour (wood browns become planks, light walls plaster, greens leaves...).
## shortcut: hand-made models could replace these later; keep the names so the game code doesn't change.
## The parts live in scripts/models/: base.gd (palette, material, Builder), kit.gd (shared parts) and one script per
## group of buildings; building() dispatches into them.

const GrownCrops := preload("res://scripts/grown_crops.gd")
const WildThings := preload("res://scripts/wild_things.gd")
const Parts := preload("res://scripts/grown_parts.gd")
const EastParts := preload("res://scripts/grown_east.gd")


static var _files := {}  # path -> script of a model


## The script of a model, kept once it was needed: loaded anew each time it would be compiled anew, 40 ms for every look
## of a house.
static func file(name: String) -> GDScript:
	if not _files.has(name):
		_files[name] = load("res://scripts/models/%s.gd" % name)
	return _files[name]


## Compiles the scripts of all models now, while the game loads, and not when the first of a kind is built.
static func prepare(types: Dictionary) -> void:
	for id: String in types:
		var model: String = types[id].get("model", "")
		if model not in ["", "house"] and ResourceLoader.exists("res://scripts/models/grown/%s.gd" % model):
			file("grown/" + model)
	for name: String in ["grown/house1", "grown/house2", "grown/house3", "telchines_ship", "shipwreck"]:
		file(name)
	for kind: String in ["pirate", "raider", "wreck"]:  # they turn up by themselves, in the middle of a game
		ship(kind)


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
		var sizes: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		if arrays[Mesh.ARRAY_INDEX]:  # the corners stay where they are, the lists name them the other way round
			arrays[Mesh.ARRAY_INDEX] = _turn_over(arrays[Mesh.ARRAY_INDEX], sizes, true)
			for far in lods:
				lods[far] = _turn_over(lods[far].duplicate())  # without cards
		else:
			for what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[what] = _turn_over(arrays[what], sizes)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		mesh.surface_set_material(k, src.surface_get_material(k))
		simpler[k] = lods
	mesh.set_meta("lods", simpler)
	return mesh


## The second and third corner of every triangle, swapped. Not those of cards (the ones with a size): they turn to the
## camera by themselves, and turned over they would show it their unlit back.
## `named`: a is a list of corners and not the corners themselves.
static func _turn_over(a: Variant, sizes := PackedVector2Array(), named := false) -> Variant:
	for i in range(0, a.size(), 3):
		if sizes and sizes[a[i] if named else i].x > 0.0:
			continue
		var tmp: Variant = a[i + 1]
		a[i + 1] = a[i + 2]
		a[i + 2] = tmp
	return a


const SHAPES := 10
const DRESSES := 6
const LOOKS := SHAPES * DRESSES

# What houses are painted with (user, 2026-12-22: "i still would like the randomness of the tier 1 and two houses
# increased. a city full with them looks pretty boring"). Each list: the ramp the models use, then what it may become.
const ROOFS := [Parts.K.TILE,   # all of them red: brown is tier 1's
	[Color("8a3e30"), Color("b25442"), Color("ca6a54"), Color("d87f68"), Color("e29680")],   # bleached by the sun
	[Color("4e2024"), Color("6e2c2c"), Color("8a3834"), Color("a0463e"), Color("b2574c")],   # old and dark
	[Color("7a3420"), Color("a44826"), Color("c25e30"), Color("d47440"), Color("e08c56")],   # orange clay
	[Color("602822"), Color("86382c"), Color("a44a38"), Color("b85c48"), Color("c8705a")]]   # brick
## Tier 1 has these instead (user, 2026-12-25: "can we make the tier 1 houses all have brown tones as roof tiles so they stand
## out better?"): the red tiles begin with tier 2.
const BROWN_ROOFS := [[Color("3e2a20"), Color("563a2a"), Color("6e4c36"), Color("825c42"), Color("966e50")],   # burnt clay
	[Color("4a3626"), Color("664a32"), Color("806040"), Color("967450"), Color("aa8862")],   # nut
	[Color("332520"), Color("48342c"), Color("5e463a"), Color("725648"), Color("866858")],   # dark, old
	[Color("55402e"), Color("73583e"), Color("8f7050"), Color("a48462"), Color("b69876")],   # light, dusty
	[Color("4a2e22"), Color("68402e"), Color("84543c"), Color("986648"), Color("ac7a58")]]   # chestnut
const WALLS := [Parts.WHITE,
	[Color("93908c"), Color("b9b7b0"), Color("d6d5cd"), Color("e6e5dd"), Color("f0efe8")],   # fresh lime
	[Color("9a7a4a"), Color("bf9a5e"), Color("d6b374"), Color("e2c388"), Color("ead09a")],   # yellow
	[Color("946658"), Color("b88674"), Color("d0a08c"), Color("dcb2a0"), Color("e5c2b2")],   # rose
	[Color("857660"), Color("a4937a"), Color("bba98d"), Color("c9b89c"), Color("d5c6ac")]]   # bare earth
const PAINTS := [Parts.BLUE,
	[Color("34523c"), Color("44694a"), Color("57805a"), Color("6f966c"), Color("8cac84")],   # green
	[Color("5c2828"), Color("7a3430"), Color("96443a"), Color("aa5a4a"), Color("be7462")],   # ox blood
	[Color("7a5626"), Color("9c7030"), Color("b88a3e"), Color("cba052"), Color("dab56c")],   # saffron
	[Color("28545a"), Color("346c70"), Color("458484"), Color("5e9c98"), Color("7eb4ac")]]   # sea green
const CLOTHS := [[Color("7c2a30"), Color("b23c34"), Color("d0604a")], [Color("2c4766"), Color("477098"), Color("7a9fbd")],
	[Color("8a5a22"), Color("c08a34"), Color("dcae58")], [Color("34523c"), Color("57805a"), Color("8cac84")], [Color("4e3058"), Color("7a4c82"), Color("a478a6")]]
const UPPERS := [Parts.OCHRE, [Color("8e9084"), Color("a9ab9a"), Color("bec0ac"), Color("cccdb9"), Color("d8d9c8")],
	[Color("94584c"), Color("b27464"), Color("c68a78"), Color("d29c8a"), Color("dcb09f")], [Color("9a7a4a"), Color("bf9a5e"), Color("d6b374"), Color("e2c388"), Color("ead09a")]]
const STRAWS := [Parts.K.THATCH, [Color("544a38"), Color("70644a"), Color("8a7c5c"), Color("a0926c"), Color("b2a680")], [Color("6e5630"), Color("907244"), Color("ae8e54"), Color("c6a868"), Color("d8be80")]]
const EAST_ROOFS := [EastParts.JADE, [Color("2a3a48"), Color("3a5062"), Color("4e687c"), Color("658296"), Color("849eb0")],
	[Color("6a4420"), Color("8e6028"), Color("ae7c34"), Color("c69646"), Color("d8b062")], [Color("3a3432"), Color("524a46"), Color("6a605a"), Color("80766e"), Color("988e84")]]
const EAST_STRAWS := [EastParts.STRAW, [Color("6a5430"), Color("8a7040"), Color("a8884c"), Color("c4a45c"), Color("d8bc74")],
	[Color("4a3e30"), Color("64543e"), Color("7c6a4e"), Color("927e60"), Color("a69274")], [Color("4e5638"), Color("687046"), Color("828a56"), Color("9ca26a"), Color("b2b684")]]


## Which colours become which others, for one dress of a house. Dress 0 is what the model has by itself.
static func _dyes(model: String, shape: int, dress: int, tier := 2) -> Dictionary:
	var out := {}
	var swap := func(from: Array, to: Array) -> void:
		for i in from.size():
			out[(from[i] as Color).to_rgba32() >> 8] = to[i]
	if model == "jadehouse":
		swap.call(EAST_ROOFS[0], EAST_ROOFS[[0, 1, 0, 2, 0, 3][(dress + shape) % 6]])
		swap.call(EAST_STRAWS[0], EAST_STRAWS[(dress + shape) % EAST_STRAWS.size()])
		swap.call(EastParts.LIME, WALLS[[1, 2, 0, 4, 3][(dress * 2 + shape) % 5]])
		return out
	var roofs: Array = BROWN_ROOFS if tier == 1 else ROOFS
	swap.call(ROOFS[0], roofs[([0, 1, 2, 3, 4, 1][dress] + shape) % roofs.size()])
	if dress == 0:  # else as it was built
		return out
	swap.call(WALLS[0], WALLS[([0, 2, 4, 1, 3, 3][dress] + shape) % WALLS.size()])
	swap.call(PAINTS[0], PAINTS[([0, 3, 1, 4, 2, 2][dress] + shape) % PAINTS.size()])
	swap.call(CLOTHS[0], CLOTHS[(dress * 4 + shape) % CLOTHS.size()])
	swap.call(UPPERS[0], UPPERS[(dress + shape * 3) % UPPERS.size()])
	swap.call(STRAWS[0], STRAWS[(dress + shape) % STRAWS.size()])
	return out


## The same mesh in other colours; the trees beside it stay as they are.
static func _dyed(src: ArrayMesh, dyes: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for k in src.get_surface_count():
		var arrays := src.surface_get_arrays(k)
		if k == 0:
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i in colors.size():
				var to: Variant = dyes.get(colors[i].to_rgba32() >> 8)
				if to != null:
					colors[i] = Color(to, colors[i].a)
			arrays[Mesh.ARRAY_COLOR] = colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], src.get_meta("lods", {}).get(k, {}))
		mesh.surface_set_material(k, src.surface_get_material(k))
	mesh.set_meta("lods", src.get_meta("lods", {}))
	return mesh


## Which look the house on a tile gets, [variant, whether it is turned over]: random-looking but always the same there, so
## a save loads the same town. Not the shape its neighbour to the left or behind would have.
static func look_at(h: Vector2i) -> Array:
	var shape := posmod(hash(h), SHAPES)
	var beside := [posmod(hash(h - Vector2i(2, 0)), SHAPES) % 4, posmod(hash(h - Vector2i(0, 2)), SHAPES) % 4]  # % 4: the Jade isles have four
	if shape % 4 in beside:
		shape = (shape + 1 + posmod(hash(h * 7 + Vector2i(3, 5)), SHAPES - 1)) % SHAPES
		while shape % 4 in beside:
			shape = (shape + 1) % SHAPES
	return [shape + SHAPES * posmod(hash(h * 3 + Vector2i(11, 2)), DRESSES), posmod(hash(h * 5 + Vector2i(1, 17)), 2) == 1]


## A villa of tier 3 houses joined together, standing round the middle of its houses. shape: which of its 2x2 places are
## taken (World.villa_shape); look: 0 or 1, its mirror image. "spots": where the people of each place are.
static func villa(shape: int, look: int) -> Dictionary:
	var key := "villa%d_%d" % [shape, look]
	if not _cache.has(key):
		var wide := shape & 10 != 0
		var plan := shape
		if look == 1 and wide:
			plan = (shape & 5) << 1 | (shape & 10) >> 1
		var b := Builder.new()
		var spots: Array = file("grown/house3").villa(b, plan)
		var mesh := b.commit()
		if look == 1:
			mesh = _mirror(mesh)
			var turned := []
			for i in 4:
				var s: Vector3 = spots[i ^ 1 if wide else i]
				turned.append(s * Vector3(-1, 1, 1))
			spots = turned
		_cache[key] = {"mesh": mesh, "spots": spots}
	return _cache[key]


## The model for a building type ("house" uses the tier). Returns {"mesh": ArrayMesh, "spot": Vector3,
## "vents": where smoke rises (Smoke)}.
## variant: which of its looks a house has (tiers 1, 2 and the Jade isles), 0 to LOOKS - 1: the shape is variant % SHAPES,
## the rest says how it is dressed (yard, tree, colours; 0 plain). Every other model has one, and is made and kept once whatever is asked for.
## mirrored: left and right swapped (buildings placed with F).
## plot: the footprint's size on the ground (World.plot_size). Models laid out for the old hex plots are squeezed
## to fit it: each axis only as much as it needs, then shifted inside.
static func building(model: String, tier := 1, variant := 0, mirrored := false, plot := Vector2.ZERO) -> Dictionary:
	if model == "jadehouse":
		variant = variant % 4 + variant / SHAPES * SHAPES  # four shapes there
	elif model in ["citywall", "citygate"]:  # which neighbours it joins
		variant &= 63  # ... and how it is dressed (Main.fort_look)
	elif model != "house" or tier > 2:
		variant = 0
	else:
		variant = variant % LOOKS
	if mirrored:
		var mk := "%s%d_%d_m%s" % [model, tier, variant, plot]
		if not _cache.has(mk):
			var m: Dictionary = building(model, tier, variant, false, plot)
			_cache[mk] = {"mesh": _mirror(m["mesh"]), "spot": m["spot"] * Vector3(-1, 1, 1),
				"vents": m["vents"].map(func(v: Array) -> Array: return [v[0] * Vector3(-1, 1, 1), v[1]])}
		return _cache[mk]
	var key := "%s%d_%d%s" % [model, tier, variant, plot]
	var dress := variant / SHAPES if model in ["house", "jadehouse"] else 0
	if (dress or model == "house" and tier == 1) and not _cache.has(key):  # the plain one of the same yard, in other colours; Greek yards come in three kinds
		var bare := variant % SHAPES + (dress % 3 * SHAPES if model == "house" else 0)
		var from := "%s%d_%d%s_bare" % [model, tier, bare, plot]
		if not _cache.has(from):
			var made := Builder.new()
			file("grown/" + ("house%d" % tier if model == "house" else model)).build(made, tier, bare, 0)
			_cache[from] = {"mesh": made.commit(), "spot": made.spot, "vents": made.vents}
		_cache[key] = {"mesh": _dyed(_cache[from]["mesh"], _dyes(model, variant % SHAPES, dress, tier)), "spot": _cache[from]["spot"], "vents": _cache[from]["vents"]}
	if not _cache.has(key):
		var b := Builder.new()
		var grown := "grown/" + ("house%d" % mini(tier, 3) if model == "house" else model)  # the new models, one file each (tasks/modelling)
		if not ResourceLoader.exists("res://scripts/models/%s.gd" % grown):
			push_error("no model for %s" % model)
			return {"mesh": ArrayMesh.new(), "spot": Vector3.ZERO, "vents": []}
		file(grown).build(b, tier, variant, 0)  # it fits its plot by itself
		var mesh := b.commit()
		_cache[key] = {"mesh": mesh, "spot": b.spot, "vents": b.vents}
	return _cache[key]


## How far the middle of a plot's whole rectangle is from the middle of its tiles, on which its building stands: zero
## but for the harbour, whose pier is narrower than its quay.
static func off_middle(footprint: Array) -> Vector2:
	var lo := Vector2(INF, INF)
	var hi := -lo
	var sum := Vector2.ZERO
	for f: Variant in footprint:
		var p := Vector2(f[0], f[1])
		lo = lo.min(p)
		hi = hi.max(p)
		sum += p
	return ((lo + hi) * 0.5 - sum / footprint.size()) * Tile.SIZE


## The rowing boat of harbours and fisheries, afloat at y 0, its bow toward +z.
static func harbour_boat() -> ArrayMesh:
	if not _cache.has("harbour_boat"):
		var b := Builder.new()
		file("grown/harbour").boat(b)
		_cache["harbour_boat"] = b.commit()
	return _cache["harbour_boat"]








# --- nature, crops and animals -------------------------------------------------

## Plants, crops, rocks and animals scattered over the terrain (one mesh per kind, drawn many times).
## Kinds with a white base colour (tuft, bloom) are tinted per instance by the terrain.
static func decor(kind: String) -> ArrayMesh:
	if kind in ["tree", "olive"]:  # for the pictures in the build menu; those on the land come from Trees
		return Trees.mesh("pine", 3) if kind == "tree" else Trees.mesh("olive", 0)
	var key := "decor_" + kind
	if not _cache.has(key):
		var b := Builder.new()
		if GrownCrops.has(kind):  # what grows on the Jade isles
			GrownCrops.build(b, kind)
		if WildThings.has(kind):
			WildThings.build(b, kind)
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
			"fern":
				b.card(Vector3(0, 0.24, 0), Vector2(0.72, 0.6), Color.WHITE, C.FERN, Vector3(-0.2, 1, 0.3))
				b.card(Vector3(0.3, 0.16, 0.12), Vector2(0.5, 0.4), Color.WHITE, C.FERN, Vector3(-0.2, 1, 0.3))
			"plume":  # silver grass
				b.card(Vector3(0, 0.44, 0), Vector2(0.95, 0.98), Color.WHITE, C.PLUME, Vector3(-0.2, 1, 0.3))
				b.card(Vector3(0.36, 0.34, 0.14), Vector2(0.75, 0.76), Color.WHITE, C.PLUME, Vector3(-0.2, 1, 0.3))
			"azalea":
				b.card(Vector3(0, 0.34, 0), Vector2(0.95, 0.76), Color.WHITE, C.AZALEA, Vector3(-0.3, 1, 0.4))
				b.card(Vector3(0.38, 0.24, 0.12), Vector2(0.66, 0.54), Color.WHITE, C.AZALEA, Vector3(-0.3, 1, 0.4))
			"lotus":
				b.card(Vector3(0, 0.16, 0), Vector2(0.9, 0.72), Color.WHITE, C.LOTUS, Vector3(-0.2, 1, 0.3))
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
		_cache[key] = b.commit(LATER_FLAT if kind in TerrainChunk.LOW else LATER)
		if WildThings.HERBS.has(kind):
			_cache[key].surface_set_material(0, WildThings.material())
	return _cache[key]


## The trireme, bow pointing along +x.
## What is afloat and no ship of the players (those are in ship_models.gd): the Telchines' ships ("pirate", and "raider"
## without a sail), the Kraken; "wreck": a shipwreck adrift, its origin on the waterline.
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
	elif kind in ["pirate", "raider"]:
		file("telchines_ship").build(b, kind == "pirate")
	elif kind == "wreck":
		file("shipwreck").build(b)
	_cache["ship_" + kind] = b.commit()
	return _cache["ship_" + kind]
