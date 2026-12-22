extends RefCounted
## What makes the Greek islands rich to look at, on top of the woods, scrub and grass that Wild itself sows: lavender,
## rockrose, asphodel, poppies, thistles and acanthus, capers on the cliffs, figs and Judas trees, date palms and
## tamarisks by the water, driftwood and wrecks on the beaches, and here and there what is left of an older temple.
## It also says what stone an island is made of. Its dice are its own, so the rest of the land stays as it was.

enum Stone { LIME, VOLCANO, MARBLE }


## The stone of an island: volcanic on Kythos and a few of the smaller ones, marble where marble is found.
static func stone(w: World, i: int) -> int:
	var isle: Dictionary = w.islands[i]
	if isle.get("region", "west") != "west":
		return Stone.LIME
	if isle["name"] == "Kythos":
		return Stone.VOLCANO
	if "marble" in isle["fertility"]:
		return Stone.MARBLE
	if isle["name"] != "Thera" and float(isle["radius"]) < 75.0 and Wild.pick(Vector2i(isle["center"]), 700) < 0.22:
		return Stone.VOLCANO
	return Stone.LIME


static func more(m: Wild, h: Vector2i) -> void:
	var keep := m.r.state
	m.r.seed = hash(h) + 77
	_more(m, h)
	m.r.state = keep


static func _more(m: Wild, h: Vector2i) -> void:
	var w := m.world
	var r := m.r
	var t: int = w.terrain[h]
	var k := h.y * w.cols + h.x
	var mid := Tile.to_plane(h)
	var wood: float = w.fields["wood"][k]
	var wet: float = w.fields["wet"][k]
	var coast: float = w.fields["coast"][k]
	var bank := m.land.bank_at(mid)
	var slope := m.land.rise_at(mid, 0.7).length()
	if t == World.T.RIVER:
		return
	if t == World.T.ROCK:
		if slope > 0.5 and r.randf() < 0.14:
			m.plant("caper", m.near(mid), r.randf_range(0.6, 1.0), h)
		return
	if slope > 1.0:
		if r.randf() < 0.42:
			m.plant("caper", mid - m.land.rise_at(mid, 0.5).normalized() * r.randf_range(0.0, 0.5), r.randf_range(0.7, 1.1), h)
		return
	if t == World.T.SAND:
		_beach(m, h, mid, coast, slope)
		return
	if t == World.T.FOREST:
		if wood < 0.06 and Wild.pick(h, 215) < 0.09:
			m.tree("judas" if Wild.pick(h, 216) < 0.6 else "fig", m.near(mid, 0.5), h, 7)
		if r.randf() < 0.2:
			m.plant("acanthus" if r.randf() < 0.6 else "rockrose", m.near(mid), r.randf_range(0.7, 1.0), h)
		return
	# open meadow
	if bank < 3.2:
		if bank > 0.9 and slope < 0.5 and Wild.chief(h, 3, 213):
			var one := Wild.pick(h, 214)
			if one < 0.5:
				m.tree("fig" if one < 0.25 else "datepalm", m.near(mid, 0.4), h, 7)
		if bank > 0.6 and r.randf() < 0.24:
			m.plant("acanthus", m.near(mid), r.randf_range(0.8, 1.15), h)
	if coast > 6.0 and slope < 0.22 and wood < -0.04 and bank > 4.0 and Wild.chief(h, 13, 212) and Wild.pick(h, 217) < 0.7:
		m.put("plant:ruin%d" % int(Wild.pick(h, 218) * 3.0), Vector3(mid.x, m.land.height_at(mid) - 0.04, mid.y), (Wild.pick(h, 219) - 0.5) * 1.4, 1.0, h)
		for n in 3:
			m.plant("acanthus" if n else "poppies", mid + Vector2.from_angle(n * 2.1 + 0.4) * r.randf_range(0.9, 1.3), r.randf_range(0.8, 1.1), h)
		return
	if Wild.chief(h, 4, 210) and Wild.pick(h, 211) < 0.4:
		m.tree("fig" if Wild.pick(h, 211) < 0.16 else "judas", m.near(mid, 0.5), h, 7)
	# drifts, each of one kind, in places of their own
	var hill := Wild.drift("thicket", mid * 0.8 + Vector2(510, 130))
	if hill > 0.63 and wet < 0.62:
		for n in 2:
			if r.randf() < (hill - 0.57) * 5.0:
				m.plant("lavender", m.near(mid), r.randf_range(0.8, 1.2), h)
	var rosy := Wild.drift("thicket", mid * 0.9 + Vector2(-300, 720))
	if rosy > 0.66 and r.randf() < 0.55:
		m.plant("rockrose", m.near(mid), r.randf_range(0.75, 1.15), h)
	var spikes := Wild.drift("bloom", mid * 0.8 + Vector2(90, -410))
	if spikes > 0.64:
		for n in 2:
			if r.randf() < 0.3:
				m.plant("asphodel", m.near(mid), r.randf_range(0.8, 1.2), h)
	var red := Wild.drift("bloom", mid * 0.7 + Vector2(-800, 60))
	if red > 0.65 and coast > 3.0:
		for n in 2:
			if r.randf() < (red - 0.58) * 4.0:
				m.plant("poppies", m.near(mid), r.randf_range(0.65, 0.95), h)
	if Wild.drift("golden", mid) - wet * 0.22 > 0.44 and r.randf() < 0.07:
		m.plant("thistle", m.near(mid), r.randf_range(0.8, 1.15), h)


static func _beach(m: Wild, h: Vector2i, mid: Vector2, coast: float, slope: float) -> void:
	var r := m.r
	if coast > 0.9 and coast < 2.6 and slope < 0.4:
		if Wild.chief(h, 11, 204) and Wild.pick(h, 205) < 0.6:
			m.put("plant:wreck", Vector3(mid.x, m.land.height_at(mid) - 0.05, mid.y), Wild.pick(h, 206) * TAU, 1.0, h)
			return
		if Wild.chief(h, 3, 201) and Wild.pick(h, 207) < 0.5:
			var p := m.near(mid, 0.4)
			m.put("plant:driftwood%d" % int(Wild.pick(h, 208) * 2.0), Vector3(p.x, m.land.height_at(p) - 0.02, p.y), r.randf() * TAU, r.randf_range(0.8, 1.2), h)
			return
	if coast > 2.3 and Wild.chief(h, 3, 202):
		var one := Wild.pick(h, 203)
		if one < 0.6:
			m.tree("tamarisk" if one < 0.38 else "datepalm", m.near(mid, 0.5), h, 7)
			return
	if coast > 1.7 and r.randf() < 0.12:
		m.plant("daffodil", m.near(mid), r.randf_range(0.8, 1.1), h)
	elif coast > 2.6 and r.randf() < 0.1:
		m.plant("thistle", m.near(mid), r.randf_range(0.7, 0.95), h)
