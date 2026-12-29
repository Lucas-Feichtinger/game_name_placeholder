extends SceneTree
## The new models (scripts/models/grown/, tasks/modelling): limits from STYLE.md and KIT.md.
## Run: godot --headless --path . --script res://tests/test_models.gd -- [model]   (no name: all of them)
## A model changed on purpose? Look at it, then renew its line in the record:  ... -- --record <building> [<building>...]

const DIR := "res://scripts/models/grown/"
const RECORD := "res://tests/fixtures/model_shapes.txt"
const ROUNDING := [0.001, 0.01, 0.01, 0.002]  # what other rounding may add to shape, facing, colour and texture; measured: 0.00003, 0.0009, 0, 0.00006
const GrownKit := preload("res://scripts/grown_kit.gd")
const MOST := {1: 150, 2: 1200, 4: 2000, 6: 2800, 8: 3500, 14: 4000}  # triangles close up, by tiles of the plot
## Exceptions an entry of BUILDINGS.md allows ("Check:"): model -> {what: value}
const EXCEPT := {"porcelainkiln": {"specks": 0.6}, "bathhouse": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "gymnasium": {"tile": 0.0, "plot": 0.25, "specks": 0.6}, "vinehut": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "winepress": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "olivepress": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "sheepfold": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "murexhut": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "dyeworks": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "kiln": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "goathut": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "parchmenter": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "architects": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "coppermine": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "smelter": {"tile": 0.0, "plot": 0.25, "specks": 0.6}, "toolsmith": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "quarry": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "sculptor": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "tinmine": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "foundry": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "barracks": {"tile": 0.05, "plot": 0.25, "specks": 0.6, "solid": 3400}, "armoury": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "bowyer": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "stockade": {"tile": 0.05, "plot": 0.25, "specks": 0.6, "solid": 3400}, "lacquerhut": {"tile": 0.05, "plot": 0.25, "specks": 0.65, "solid": 2300}, "lacquerworks": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "jademine": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "jadecarver": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "citywall": {"tile": 0.4, "plot": 0.4, "solid": 900, "out": 80, "idle": true}, "citygate": {"tile": 0.4, "plot": 0.4, "solid": 900, "out": 80, "idle": true}, "citytower": {"solid": 1400, "out": 80, "idle": true}, "harbourtower": {"out": 30}, "lumberjack": {"tile": 0.2, "plot": 0.3}, "harbour": {"tile": 0.0, "plot": 0.2, "solid": 5600}, "house1": {"tile": 0.15, "plot": 0.4}, "house2": {"tile": 0.15, "plot": 0.4}, "house3": {"tile": 0.15, "plot": 0.4, "specks": 0.6, "solid": 3100}, "agora": {"tile": 0.05, "plot": 0.25, "specks": 0.6, "solid": 3300}, "barn": {"tile": 0.05, "plot": 0.25}, "mill": {"tile": 0.05, "plot": 0.25}, "bakery": {"tile": 0.05, "plot": 0.25, "specks": 0.6}, "flaxhut": {"tile": 0.05, "plot": 0.25}, "weaver": {"tile": 0.05, "plot": 0.25}, "tailor": {"tile": 0.05, "plot": 0.25}, "sailmaker": {"tile": 0.05, "plot": 0.25}, "clayshed": {"tile": 0.05, "plot": 0.25}, "potter": {"tile": 0.05, "plot": 0.25, "specks": 0.65}, "limequarry": {"tile": 0.05, "plot": 0.25}, "stonemason": {"tile": 0.05, "plot": 0.25}, "shipwright": {"tile": 0.05, "plot": 0.25}, "bambooworks": {"tile": 0.1, "plot": 0.3, "specks": 0.65, "solid": 2200}, "paddyhut": {"tile": 0.1, "plot": 0.3}, "bamboohut": {"tile": 0.1, "plot": 0.3}, "incensehut": {"tile": 0.1, "plot": 0.3}, "jadehouse": {"tile": 0.1, "plot": 0.35, "specks": 0.6, "solid": 2900}, "shrine": {"tile": 0.1, "plot": 0.35}, "silkworms": {"tile": 0.1, "plot": 0.3}, "mulberryhut": {"tile": 0.1, "plot": 0.3}, "earthpit": {"tile": 0.1, "plot": 0.3}, "rammersyard": {"tile": 0.1, "plot": 0.3}, "shennong": {"tile": 0.1, "plot": 0.3}, "jiaodi": {"tile": 0.1, "plot": 0.3, "specks": 0.65}, "fort": {"tile": 0.1, "plot": 0.3, "specks": 0.65}, "warworkshop": {"tile": 0.1, "plot": 0.3, "specks": 0.65, "solid": 3300}, "mirrormaker": {"tile": 0.1, "plot": 0.3}, "pearlfishery": {"tile": 0.1, "plot": 0.3, "specks": 0.6},
	 "storehouse": {"tile": 0.15, "plot": 0.4},
	"temple": {"tile": 0.1, "plot": 0.4, "specks": 0.6}, "fishery": {"tile": 0.1, "plot": 0.3}, "olivehut": {"tile": 0.15, "plot": 0.3}}  # user, 2026-12-22: "too cramped": open ground between the work places

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _initialize() -> void:
	if "--record" in OS.get_cmdline_user_args():
		_recorded(Array(OS.get_cmdline_user_args()))
		quit()
		return
	_textures()
	_recorded()
	_one_of_each()
	_work_spots()
	_vents()
	var names: Array = OS.get_cmdline_user_args()
	if names.is_empty():
		for f in DirAccess.get_files_at(DIR):
			if f.ends_with(".gd"):
				names.append(f.get_basename())
	var types: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/buildings.json"))
	for model: String in names:
		var id := ""
		for t: String in types:
			if types[t].get("model", t) == model:
				id = t
		if model.begins_with("house"):  # house1, house2: the looks of a tier
			id = "house"
		if World.OUTPOSTS.any(func(o: Dictionary) -> bool: return o["model"] == model):
			continue  # fills an island of its own: tests/test_outposts.gd
		if World.SITES.values().any(func(o: Dictionary) -> bool: return o["model"] == model):
			continue  # and tests/test_places.gd
		check(id != "", "%s: a building uses it" % model)
		if id == "":
			continue
		var foot: Array = types[id]["footprint"]
		var plot := Vector2(0, 0)
		for c: Array in foot:
			plot = plot.max(Vector2(c[0] + 1, c[1] + 1))
		plot *= Tile.SIZE
		_one(model, plot, foot.size(), Models.off_middle(foot))
		if model == "jadehouse":  # its other looks, and those of tiers 12 and 13
			for look in range(1, 12):
				_one(model, plot, foot.size(), Vector2.ZERO, 11 + look / 4, look % 4)
	print("tests: %d failure(s)" % failures)
	quit(1 if failures else 0)


func _one(model: String, plot: Vector2, tiles: int, off := Vector2.ZERO, tier := 1, look := 0) -> void:
	var b := Models.Builder.new()
	load(DIR + model + ".gd").build(b, tier, look, 0)
	var again := Models.Builder.new()
	load(DIR + model + ".gd").build(again, tier, look, 0)
	check(b.verts == again.verts and b.colors == again.colors, "%s: the same every time it is built" % model)
	for k in b.verts.size():  # measured from the middle of the plot's rectangle
		b.verts[k] -= Vector3(off.x, 0, off.y)
	for k in b.green.verts.size() if b.green else 0:
		b.green.verts[k] -= Vector3(off.x, 0, off.y)
	b.spot -= Vector3(off.x, 0, off.y)
	var solid := 0
	var specks := 0
	var lightest := 0.0
	var half := plot * 0.5
	var out := 0
	var cell := 0.2
	var nx := int(round(plot.x / cell))
	var nz := int(round(plot.y / cell))
	var cover := {}
	var i := 0
	while i < b.verts.size():
		var p0 := b.verts[i]
		var p1 := b.verts[i + 1]
		var p2 := b.verts[i + 2]
		if b.sizes[i].x == 0.0:
			solid += 1
			if (p1 - p0).cross(p2 - p0).length() * 0.5 < 0.006:
				specks += 1
			if int(round((1.0 - b.colors[i].a) * 20.0)) == PixelArt.Surf.PLAIN and b.colors[i].v > lightest and not Color(b.colors[i], 1.0) in GrownKit.GLOW:
				lightest = b.colors[i].v
			for p: Vector3 in [p0, p1, p2]:
				if absf(p.x) > half.x + 0.1 or absf(p.z) > half.y + 0.1:
					out += 1
			if maxf(p0.y, maxf(p1.y, p2.y)) > 0.12:
				_mark(cover, p0, p1, p2, half, cell, nx, nz)
		i += 3
	for g: Models.Builder in [b.green] if b.green else []:
		for k in range(0, g.verts.size(), 6):
			var c := g.verts[k]
			if c.y > 0.12:
				cover[Vector2i(int((c.x + half.x) / cell), int((c.z + half.y) / cell))] = true
	var tris := solid + (b.green.verts.size() / 3 if b.green else 0) / 4  # leaf cards count for less: they are cheap
	var most: int = EXCEPT.get(model, {}).get("solid", MOST.get(tiles, 2000))
	check(solid <= most, "%s: %d solid triangles, at most %d" % [model, solid, most])
	check(float(specks) / maxi(solid, 1) < EXCEPT.get(model, {}).get("specks", 0.40), "%s: specks %d of %d" % [model, specks, solid])
	check(lightest <= 0.921, "%s: lightest tone %.3f, at most 0.92" % [model, lightest])
	check(out <= EXCEPT.get(model, {}).get("out", 0), "%s: %d corners off the plot" % [model, out])
	# cover per tile
	var per := plot / Tile.SIZE
	var whole := 0
	for ty in int(per.y):
		for tx in int(per.x):
			var n := 0
			var all := 0
			for x in range(int(tx * Tile.SIZE / cell), int((tx + 1) * Tile.SIZE / cell)):
				for z in range(int(ty * Tile.SIZE / cell), int((ty + 1) * Tile.SIZE / cell)):
					all += 1
					n += 1 if cover.has(Vector2i(x, z)) else 0
			whole += n
			var letter := "ABCDEFGHIJKLMNOPQRSTUVWX"[ty * int(round(per.x)) + tx]
			print("  %s tile %s: %d%% covered" % [model, letter, 100 * n / all])
			var least: float = EXCEPT.get(model, {}).get("tile", 0.55)
			check(n >= all * least, "%s: tile %s covered %d%%, at least %d%%" % [model, letter, 100 * n / all, int(least * 100)])
	var most_free: float = EXCEPT.get(model, {}).get("plot", 0.65)
	check(whole >= nx * nz * most_free, "%s: plot covered %d%%, at least %d%%" % [model, 100 * whole / (nx * nz), int(most_free * 100)])
	check(EXCEPT.get(model, {}).get("idle", false) or absf(b.spot.x) < half.x - 0.1 and absf(b.spot.z) < half.y - 0.1, "%s: the worker stands on the plot" % model)
	print("  %s: %d solid triangles, %d leaf cards, specks %d%%, lightest %.2f" % [model, solid, (b.green.verts.size() / 6 if b.green else 0), 100 * specks / maxi(solid, 1), lightest])
	var mesh: ArrayMesh = Models.building(model, tier, look, false, plot)["mesh"]
	check(mesh.get_surface_count() >= 1, "%s: the game makes a mesh of it" % model)
	check(Models.building(model, tier, look, true, plot)["mesh"].get_surface_count() >= 1, "%s: mirrored" % model)


## The record of every model, so that work on shared pieces changes none by accident. It allows for the last digit of a sine,
## which not every computer rounds alike (2026-12-28: exact hashes failed on 18 of 64 models that nobody had changed).
func _recorded(renew: Array = []) -> void:
	check(FileAccess.file_exists(RECORD), "the models are recorded")
	if not FileAccess.file_exists(RECORD):
		return
	var w := World.new()
	w.load_types()
	var lines := FileAccess.get_file_as_string(RECORD).replace("\r", "").strip_edges().split("\n")
	var checked := 0
	for i in range(1, lines.size()):
		var cols := lines[i].split("\t")
		if cols.size() < 6 or int(cols[5]) <= 0:
			continue  # fields, roads and trees have no mesh of their own
		var what := "%s tier %s variant %s" % [cols[0], cols[2], cols[3]]
		Models._cache.clear()
		var mesh: ArrayMesh = Models.building(cols[1], int(cols[2]), int(cols[3]), false, w.plot_size(cols[0]))["mesh"]
		var got := fingerprint(mesh)
		if cols[0] in renew or "all" in renew:
			lines[i] = "\t".join(cols.slice(0, 4) + PackedStringArray([str(points(mesh)), str(mesh.get_surface_count())]) + PackedStringArray(Array(got).map(func(v: float) -> String: return "%.5f" % v)))
			print("recorded: ", what)
			continue
		checked += 1
		check(cols.size() == 18, "%s: a whole line in the record" % what)
		if cols.size() != 18:
			continue
		check(points(mesh) == int(cols[4]) and mesh.get_surface_count() == int(cols[5]), "%s has %d points in %d surfaces, recorded %s in %s" % [what, points(mesh), mesh.get_surface_count(), cols[4], cols[5]])
		var want := PackedFloat64Array(Array(cols.slice(6)).map(func(v: String) -> float: return float(v)))
		check(differs(got, want) == "", "%s is not as recorded: %s. Changed on purpose? Then run with -- --record %s" % [what, differs(got, want), cols[0]])
		for change: String in ["moved", "repainted", "swapped"]:
			check(differs(fingerprint(_changed(mesh, change)), want) != "", "%s: one small piece %s is noticed" % [what, change])
	Models._cache.clear()
	if renew:
		var f := FileAccess.open(RECORD, FileAccess.WRITE)
		f.store_string("\n".join(lines) + "\n")
	print("  models compared with the record: %d" % checked)


## What differs by more than rounding does, or "".
static func differs(got: PackedFloat64Array, want: PackedFloat64Array) -> String:
	var bits := PackedStringArray()
	for k in 4:
		var most := 0.0
		for x in [[0, 1, 2], [3, 4, 5], [6, 7, 8, 9], [10, 11]][k]:
			most = maxf(most, absf(got[x] - want[x])) if is_finite(got[x]) else INF
		if not most <= ROUNDING[k]:  # also what is no number at all
			bits.append("%s by %.4f" % [["shape", "facing", "colour", "texture"][k], most])
	return ", ".join(bits)


## What a mesh is, in 12 numbers: position, normal, colour and texture place of every point, summed up. Each point counts with
## a weight of its own, so one moved, repainted or swapped piece shows, wherever it is.
static func fingerprint(mesh: ArrayMesh) -> PackedFloat64Array:
	var sum := PackedFloat64Array()
	sum.resize(12)
	var n := 0
	for k in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(k)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var colours: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		for i in at.size():
			var w := 0.5 + fposmod(n * 0.6180339887, 1.0)
			n += 1
			sum[0] += at[i].x * w
			sum[1] += at[i].y * w
			sum[2] += at[i].z * w
			sum[3] += normals[i].x * w
			sum[4] += normals[i].y * w
			sum[5] += normals[i].z * w
			sum[6] += colours[i].r * w
			sum[7] += colours[i].g * w
			sum[8] += colours[i].b * w
			sum[9] += colours[i].a * w
			sum[10] += uv[i].x * w
			sum[11] += uv[i].y * w
	return sum


static func points(mesh: ArrayMesh) -> int:
	var n := 0
	for k in mesh.get_surface_count():
		n += mesh.surface_get_array_len(k)
	return n


## The same mesh with its middle triangle a hundredth higher or a little darker, or trading places with the first one.
static func _changed(mesh: ArrayMesh, change: String) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var first := at.size() / 6 * 3
	for i in range(first, first + 3):
		match change:
			"moved":
				at[i].y += 0.01
			"repainted":
				colours[i] = Color(colours[i].r * 0.9, colours[i].g * 0.9, colours[i].b * 0.9, colours[i].a)
			"swapped":
				var was := at[i]
				at[i] = at[i - first]
				at[i - first] = was
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_COLOR] = colours
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	for k in range(1, mesh.get_surface_count()):
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(k))
	return out


## Every surface texture is painted out to its last texel: the stone once had a black stripe.
func _textures() -> void:
	for name: String in PixelArt.Surf:
		var img: Image = PixelArt._surface(PixelArt.Surf[name])
		var bare := 0
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a < 1.0 or img.get_pixel(x, y).v < 0.05:
					bare += 1
		check(bare == 0, "the %s texture is painted all over: %d texels are not" % [name, bare])


## Only houses of tier 1 and 2, and those of the Jade isles, have more than one look; every other model is made and kept once.
func _one_of_each() -> void:
	var w := World.new()
	w.load_types()
	for id: String in w.types:
		if not w.types[id].has("model"):
			continue
		var model: String = w.types[id]["model"]
		var plot := w.plot_size(id)
		for tier in ([1, 2, 3] if id == "house" else [1]):
			var several: bool = (id == "house" and tier < 3) or id == "jadehouse"
			for mirrored in [false, true]:
				var kept := {}
				for look in 4:
					kept[Models.building(model, tier, look, mirrored, plot)["mesh"]] = true
				check(kept.size() == (4 if several or id in ["wall", "gate"] else 1), "%s tier %d is kept %d time(s)" % [id, tier, kept.size()])


## Whoever works at one of the old models stands in the clear: no solid piece through his body.
func _work_spots() -> void:
	var w := World.new()
	w.load_types()
	for id: String in ["bathhouse", "incensemaker", "coppermine", "lacquerfarm"]:
		var m: Dictionary = Models.building(w.types[id]["model"], 1, 0, false, w.plot_size(id))
		var spot: Vector3 = m["spot"]
		var wide := 0.6 if w.types[id]["work"] == "carry" else 0.1  # a carrier walks half a step to both sides
		var body := AABB(Vector3(spot.x - wide, 0.08, spot.z - 0.08), Vector3(wide * 2.0, 0.6, 0.16))
		var hit := 0
		var mesh: ArrayMesh = m["mesh"]
		for k in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(k)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var cards: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
			for i in range(0, v.size(), 3):
				if cards[i].x == 0.0 and _cuts(body, [v[i], v[i + 1], v[i + 2]]):
					hit += 1
		check(hit == 0, "%s: the worker stands clear, %d pieces go through him" % [id, hit])
		var half := w.plot_size(id) * 0.5
		check(absf(spot.x) < half.x and absf(spot.z) < half.y, "%s: ... and on the plot" % id)


## Whether a triangle reaches into a box: what is left of it when cut at the box's six sides.
func _cuts(box: AABB, tri: PackedVector3Array) -> bool:
	for side: Plane in [Plane(Vector3.RIGHT, box.end.x), Plane(Vector3.LEFT, -box.position.x), Plane(Vector3.UP, box.end.y),
			Plane(Vector3.DOWN, -box.position.y), Plane(Vector3.BACK, box.end.z), Plane(Vector3.FORWARD, -box.position.z)]:
		tri = Geometry3D.clip_polygon(tri, side)
		if tri.is_empty():
			return false
	return true


## Smoke rises out of something: right under each vent the model reaches up to it, mirrored or not.
func _vents() -> void:
	var w := World.new()
	w.load_types()
	var smoking := 0
	for id: String in w.types:
		if not w.types[id].has("model"):
			continue
		for turned in [false, true]:
			for variant in (4 if w.is_house(id) else 1):
				var m := Models.building(w.types[id]["model"], 11 if id == "jadehouse" else 1, variant, turned, w.plot_size(id))
				for v: Array in m["vents"]:
					smoking += 1
					check(Smoke.KINDS.has(v[1]), "%s: smoke of a known kind" % id)
					var top := -INF
					for k in (m["mesh"] as ArrayMesh).get_surface_count():
						for p: Vector3 in m["mesh"].surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
							if Vector2(p.x - v[0].x, p.z - v[0].z).length() < 0.42 and p.y < v[0].y + 0.15:
								top = maxf(top, p.y)
					check(v[0].y - top < 0.25, "%s%s: smoke starts on a chimney or a fire, not %.2f over the nearest thing" % [id, " mirrored" if turned else "", v[0].y - top])
	check(smoking >= 30, "fires smoke: %d" % smoking)


## Every cell whose middle lies under this triangle, where the triangle is higher than 0.12.
func _mark(cover: Dictionary, a: Vector3, b: Vector3, c: Vector3, half: Vector2, cell: float, nx: int, nz: int) -> void:
	var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
	var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
	var A := Vector2(a.x, a.z)
	var B := Vector2(b.x, b.z)
	var C := Vector2(c.x, c.z)
	var area := (B - A).cross(C - A)
	if absf(area) < 1e-6:  # standing upright: the cells along its foot
		for t in 5:
			var p := A.lerp(B if A.distance_to(B) > A.distance_to(C) else C, t / 4.0)
			if maxf(a.y, maxf(b.y, c.y)) > 0.12:
				cover[Vector2i(int((p.x + half.x) / cell), int((p.y + half.y) / cell))] = true
		return
	for x in range(maxi(0, int((lo.x + half.x) / cell)), mini(nx, int((hi.x + half.x) / cell) + 1)):
		for z in range(maxi(0, int((lo.y + half.y) / cell)), mini(nz, int((hi.y + half.y) / cell) + 1)):
			var p := Vector2((x + 0.5) * cell - half.x, (z + 0.5) * cell - half.y)
			var u := (p - A).cross(C - A) / -area
			var v := (B - A).cross(p - A) / area
			u = (C - A).cross(p - A) / area * -1.0 if false else ((p - A).cross(C - A)) / ((B - A).cross(C - A))
			if u >= -0.02 and v >= -0.02 and u + v <= 1.04:
				var y := a.y + (b.y - a.y) * u + (c.y - a.y) * v
				if y > 0.12:
					cover[Vector2i(x, z)] = true
