class_name Models
extends "res://scripts/models/kit.gd"
## Models built from primitives and sprite cards in code, one mesh each, all with the pixel-art material
## (shaders/world.gdshader, textures from PixelArt). Faces get a surface texture: given explicitly, or
## guessed from the colour (wood browns become planks, light walls plaster, greens leaves...).
## shortcut: hand-made models could replace these later; keep the names so the game code doesn't change.
## The parts live in scripts/models/: base.gd (palette, material, Builder), kit.gd (shared parts) and one script per
## group of buildings; building() dispatches into them.

const Civic := preload("res://scripts/models/civic.gd")
const War := preload("res://scripts/models/war.gd")
const Rustic := preload("res://scripts/models/rustic.gd")
const Town := preload("res://scripts/models/town.gd")
const Country := preload("res://scripts/models/country.gd")
const GrownCrops := preload("res://scripts/grown_crops.gd")
const WildThings := preload("res://scripts/wild_things.gd")
const East := preload("res://scripts/models/east.gd")
const Parts := preload("res://scripts/grown_parts.gd")
const EastParts := preload("res://scripts/grown_east.gd")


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


const SHAPES := 8
const DRESSES := 6
const LOOKS := SHAPES * DRESSES

# What houses are painted with (user, 2026-12-22: "i still would like the randomness of the tier 1 and two houses
# increased. a city full with them looks pretty boring"). Each list: the ramp the models use, then what it may become.
const ROOFS := [Parts.K.TILE,
	[Color("7a4a38"), Color("a0654a"), Color("bb7f5c"), Color("cd9670"), Color("dcac86")],   # bleached by the sun
	[Color("4c2826"), Color("683630"), Color("80453a"), Color("965646"), Color("a96a54")],   # old and dark
	[Color("6c4c34"), Color("8e6844"), Color("a88256"), Color("bc9868"), Color("ccac7e")],   # yellow clay
	[Color("544238"), Color("70584a"), Color("8a6e5a"), Color("9f8468"), Color("b09a78")]]   # grey with lichen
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
static func _dyes(model: String, shape: int, dress: int) -> Dictionary:
	var out := {}
	var swap := func(from: Array, to: Array) -> void:
		for i in from.size():
			out[(from[i] as Color).to_rgba32() >> 8] = to[i]
	if model == "jadehouse":
		swap.call(EAST_ROOFS[0], EAST_ROOFS[[0, 1, 0, 2, 0, 3][(dress + shape) % 6]])
		swap.call(EAST_STRAWS[0], EAST_STRAWS[(dress + shape) % EAST_STRAWS.size()])
		swap.call(EastParts.LIME, WALLS[[1, 2, 0, 4, 3][(dress * 2 + shape) % 5]])
		return out
	swap.call(ROOFS[0], ROOFS[([0, 1, 2, 3, 4, 1][dress] + shape) % ROOFS.size()])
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
	if shape % 4 in [posmod(hash(h - Vector2i(2, 0)), 4), posmod(hash(h - Vector2i(0, 2)), 4)]:  # % 4: the Jade isles have four
		shape = (shape + 1 + posmod(hash(h * 7 + Vector2i(3, 5)), 3)) % SHAPES
	return [shape + SHAPES * posmod(hash(h * 3 + Vector2i(11, 2)), DRESSES), posmod(hash(h * 5 + Vector2i(1, 17)), 2) == 1]


## A villa of tier 3 houses joined together, standing round the middle of its houses. shape: which of its 2x2 places are
## taken (World.villa_shape); look: 0 or 1, its mirror image. "spots": where the people of each place are.
static func villa(shape: int, look: int) -> Dictionary:
	var key := "villa%d_%d" % [shape, look]
	if not _cache.has(key):
		var file: GDScript = load("res://scripts/models/grown/house3.gd")
		var wide := shape & 10 != 0
		var plan := shape
		if look == 1 and wide:
			plan = (shape & 5) << 1 | (shape & 10) >> 1
		var b := Builder.new()
		var spots: Array = file.villa(b, plan)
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
	if model == "jadehouse" and tier < 13:
		variant = variant % 4 + variant / SHAPES * SHAPES  # four shapes there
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
	var dress := variant / SHAPES
	if dress and not _cache.has(key):  # the plain one of the same yard, in other colours; Greek yards come in three kinds
		var bare := variant % SHAPES + (dress % 3 * SHAPES if model == "house" else 0)
		var from := "%s%d_%d%s_bare" % [model, tier, bare, plot]
		if not _cache.has(from):
			var made := Builder.new()
			load("res://scripts/models/grown/%s.gd" % ("house%d" % tier if model == "house" else model)).build(made, tier, bare, 0)
			_cache[from] = {"mesh": made.commit(), "spot": made.spot, "vents": made.vents}
		_cache[key] = {"mesh": _dyed(_cache[from]["mesh"], _dyes(model, variant % SHAPES, dress)), "spot": _cache[from]["spot"], "vents": _cache[from]["vents"]}
	if not _cache.has(key):
		var b := Builder.new()
		var grown := "res://scripts/models/grown/%s.gd" % ("house%d" % mini(tier, 3) if model == "house" else model)  # the new models, one file each (tasks/modelling)
		var new := ResourceLoader.exists(grown)
		if new:
			load(grown).build(b, tier, variant, 0)
		else:
			match model:
				"bathhouse": Civic._bathhouse(b)
				"gymnasium": Civic._gymnasium(b)
				"murexhut": Country._murexhut(b)
				"vinehut": Rustic._vinefarm(b)
				"sheepfold": Country._sheepfarm(b)
				"goathut": Country._goatfarm(b)
				"kiln": Country._charcoal(b)
				"coppermine": Country._coppermine(b)
				"tinmine": Country._tinmine(b)
				"quarry": Country._marblequarry(b, MARBLE)
				"smelter": Civic._furnace(b, Color("7a3a2a"))
				"foundry": Civic._furnace(b, Color("5a4a3a"))
				"architects": Civic._architects(b)
				"lacquerhut": East._lacquergrove(b)
				"jademine": Country._jademine(b)
				"barracks": War._barracks(b)
				"armoury": War._armoury(b)
				"bowyer": War._bowyer(b)
				"watchtower": War._watchtower(b)
				"stockade": War._stockade(b)
				"lacquerworks": East._lacquerworks(b)
				"jadecarver": East._jadecarver(b)
				"winepress": Town._winepress(b)
				"olivepress": Town._oilpress(b)
				"dyeworks": Town._dyeworks(b)
				"parchmenter": Town._parchment(b)
				"sculptor": Town._studio(b)
				"toolsmith": Town._smithy(b)
				_: push_error("no model for %s" % model)
		if plot != Vector2.ZERO and not new:  # new models fit their plot by themselves
			b.fit(plot - Vector2(0.1, 0.1))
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
		load("res://scripts/models/grown/harbour.gd").boat(b)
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
	elif kind == "junk":
		load("res://scripts/grown_ships.gd").junk(b)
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
