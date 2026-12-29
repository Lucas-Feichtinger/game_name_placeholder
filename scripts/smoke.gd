class_name Smoke
extends MeshInstance3D
## A thread of smoke or steam over a fire (shaders/smoke.gdshader moves it). Models say where: Models.Builder.vent().
## It rises only while the fire burns, and fades in and out.

const PUFFS := 9
const FADE := 2.5         # seconds until a fire that goes out has stopped smoking
const SEEN := 210.0       # farther off than this it is not drawn
## kind -> [colour, how high it goes]
const KINDS := {"wood": [Color("c9c4be"), 1.0], "coal": [Color("8d8783"), 1.35], "steam": [Color("f0efea"), 0.75], "hearth": [Color("d3cec6"), 0.6], "verdigris": [Color("8fae96"), 1.1]}

static var _mat: ShaderMaterial
static var _puffs: ArrayMesh

var burning := false
var lit := 0.0:
	set(v):
		lit = v
		visible = v > 0.01
		set_instance_shader_parameter("lit", v)


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/smoke.gdshader")
	return _mat


## One thread over a vent of a model ([place, kind]).
static func over(vent: Array, number: int) -> Smoke:
	var s := Smoke.new()
	s.position = vent[0]
	s.mesh = _mesh()
	s.material_override = material()
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.custom_aabb = AABB(Vector3(-3, -0.5, -3), Vector3(6, 4, 6))  # the shader moves the puffs, the engine doesn't know
	s.visibility_range_end = SEEN
	s.set_instance_shader_parameter("seed", fposmod(number * 0.618, 1.0))
	s.set_instance_shader_parameter("tone", KINDS[vent[1]][0])
	s.set_instance_shader_parameter("tall", KINDS[vent[1]][1])
	s.lit = 0.0
	return s


func burn(on: bool) -> void:
	if on == burning:
		return
	burning = on
	if is_inside_tree():
		create_tween().tween_property(self, "lit", 1.0 if on else 0.0, FADE)
	else:
		lit = 1.0 if on else 0.0


static func _mesh() -> ArrayMesh:
	if _puffs == null:
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var which := PackedVector2Array()
		for i in PUFFS:
			for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
				verts.append(Vector3.ZERO)
				uvs.append(c)
				which.append(Vector2(float(i) / PUFFS, 0))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = verts
		a[Mesh.ARRAY_TEX_UV] = uvs
		a[Mesh.ARRAY_TEX_UV2] = which
		_puffs = ArrayMesh.new()
		_puffs.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _puffs
