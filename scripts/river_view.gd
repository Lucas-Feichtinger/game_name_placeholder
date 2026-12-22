class_name RiverView
## Draws the rivers: a ribbon of water along each river's line, a little wider than the bed, so the banks cut its edge.

const COLUMNS := 6


static func make(world: World, gain: Vector3) -> Node3D:
	var root := Node3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/river.gdshader")
	mat.set_shader_parameter("bank_map", world.land.bank_map)
	mat.set_shader_parameter("sun_gain", gain)
	mat.set_shader_parameter("east_x", world.land.east_x)
	for r in world.rivers:
		var mi := MeshInstance3D.new()
		mi.mesh = _ribbon(r, world)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root


static func _ribbon(r: Dictionary, world: World) -> ArrayMesh:
	var line: PackedVector2Array = r["line"]
	var level: PackedFloat32Array = r["level"]
	var half: PackedFloat32Array = r["half"]
	var n := line.size()
	# how hard the water falls at each point, and the foam it throws up below a fall
	var fall := PackedFloat32Array()
	fall.resize(n)
	var foam := PackedFloat32Array()
	foam.resize(n)
	for k in n:
		var a := maxi(0, k - 1)
		var b := mini(n - 1, k + 1)
		fall[k] = clampf((level[a] - level[b]) / maxf(0.1, line[a].distance_to(line[b])) * 0.75, 0.0, 1.0)
	for k in n:
		for back in range(1, 5):
			if k >= back:
				foam[k] = maxf(foam[k], fall[k - back] * (1.1 - back * 0.22))
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var along := 0.0
	for k in n:
		if k:
			along += Vector3(line[k].x, level[k], line[k].y).distance_to(Vector3(line[k - 1].x, level[k - 1], line[k - 1].y))
		var dir := (line[mini(n - 1, k + 1)] - line[maxi(0, k - 1)]).normalized()
		var side := dir.orthogonal()
		var wide := half[k] + lerpf(0.55, 0.12, clampf(fall[k] * 2.5, 0.0, 1.0))  # under the banks, but not out of a cliff's face
		var sea := clampf(1.0 - world.field_at("coast", line[k]) / 6.0, 0.0, 1.0)
		for c in COLUMNS + 1:
			var u := c / float(COLUMNS) * 2.0 - 1.0
			var p := line[k] + side * u * wide
			verts.append(Vector3(p.x, level[k], p.y))
			uvs.append(Vector2(u * wide / half[k], along))
			colors.append(Color(fall[k], foam[k], sea))
	var idx := PackedInt32Array()
	for k in n - 1:
		for c in COLUMNS:
			var a := k * (COLUMNS + 1) + c
			var b := a + COLUMNS + 1
			idx.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
