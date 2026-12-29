extends MeshInstance3D
## Marks on the ground for the squads that are picked: a frame round each with a point where its front is, the places they
## are marching to, a red frame round whom they fight; and while a line is drawn with the right button, every man's place on it.
## Use it with `const BattleMarks := preload("res://scripts/battle_marks.gd")`.

const MINE := Color("ffd860")
const FOE := Color("f0543c")
const THERE := Color("fff4c8")

var game: Node
var plan := []  # what is being drawn: Army.line_up
var _im := ImmediateMesh.new()
var _thick := 0.06


func setup(g: Node) -> void:
	game = g
	mesh = _im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16000.0


func _process(_dt: float) -> void:
	_im.clear_surfaces()
	var list: Array[Squad] = game._my_squads()
	if list.is_empty():
		return
	_thick = maxf(0.05, game.rig.dist * 0.0042)
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var foes := {}
	for s in list:
		_frame(s._anchor if s.fighting else s.plane_pos(), Vector2(sin(s.rotation.y), cos(s.rotation.y)), _half(s, s.abreast) * Vector2(s._wide, 1.0), Color(MINE, 0.85))
		if plan.is_empty() and s.ordered and not s.path.is_empty():
			var way := Vector2(sin(s.facing), cos(s.facing)) if not is_nan(s.facing) else s.look()
			_places(s, s.path[-1], way, s.abreast, Color(THERE, 0.5))
		if s.target is Squad and is_instance_valid(s.target):
			foes[s.target] = true
	for f: Squad in foes:
		_frame(f.plane_pos(), Vector2(sin(f.rotation.y), cos(f.rotation.y)), _half(f, f.abreast), Color(FOE, 0.75))
	for p: Array in plan:
		_places(p[0], p[1], p[2], p[3], Color(THERE, 0.95))
	_im.surface_end()


static func _half(s: Squad, across: int) -> Vector2:
	if s.stats().has("machine"):
		return Vector2(1.1, 1.3)
	var out := Vector2(0.2, 0.2)
	var n := maxi(s.men.size(), 1)
	for i in n:
		var p := Squad.place(i, n, s.form, across)
		out = out.max(p.abs())
	return out + Vector2(0.34, 0.34)


func _places(s: Squad, at: Vector2, way: Vector2, across: int, col: Color) -> void:
	_frame(at, way, _half(s, across), Color(col, col.a * 0.7))
	if s.stats().has("machine"):
		return
	var n := maxi(s.men.size(), 1)
	var right := Vector2(-way.y, way.x)
	for i in n:
		var p := Squad.place(i, n, s.form, across)
		var c := at - right * p.x + way * p.y
		var r := maxf(0.11, _thick * 1.3)
		_quad(c + way * r, c + right * r, c - way * r, c - right * r, col)


## Four corners and a point at the front.
func _frame(at: Vector2, way: Vector2, half: Vector2, col: Color) -> void:
	var right := Vector2(-way.y, way.x)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := at + right * half.x * sx + way * half.y * sz
			_line(c, c - right * sx * minf(half.x * 0.6, 0.4), col)
			_line(c, c - way * sz * minf(half.y * 0.6, 0.4), col)
	var tip := at + way * (half.y + 0.55)
	_line(tip, tip - way * 0.3 + right * 0.34, col)
	_line(tip, tip - way * 0.3 - right * 0.34, col)


func _line(a: Vector2, b: Vector2, col: Color) -> void:
	var d := (b - a).normalized() * _thick * 0.5
	var n := d.orthogonal()
	_quad(a - d + n, b + d + n, b + d - n, a - d - n, col)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	var on := []  # the four corners on the ground
	for p: Vector2 in [a, b, c, d]:
		on.append(Vector3(p.x, maxf(TerrainChunk.height_at(game.world, p), 0.0) + 0.06, p.y))
	for k: int in [0, 1, 2, 0, 2, 3]:
		_im.surface_set_color(col)
		_im.surface_add_vertex(on[k])
