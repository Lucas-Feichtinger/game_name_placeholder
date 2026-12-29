extends RefCounted
## A skeleton with its movements, for people and war machines. The poses are worked out once, for every frame of every
## movement, and kept in a texture; shaders/figure.gdshader bends the meshes with it. So a figure is one mesh, moves
## without any script, and a battle of hundreds costs little more than the drawing.
## Every corner of a mesh belongs to one bone (UV2.x), laid out round that bone's joint; UV2.y says whether it takes one
## of the figure's own colours (TINTS).
## Use it with `const Rig := preload("res://scripts/rig.gd")`.

const FIXED := 0
const CLOTH := 1
const TRIM := 2
const SKIN := 3
const HAIR := 4
const BLEND := 0.16  # seconds from one movement into the next

static var clock := 0.0          # seconds of game time: stands still while the game is paused
static var _all: Array = []      # every rig there is, to tell them the time

var bones: Array = []            # [name, parent (-1: none), joint in the parent's frame, whether it keeps its own direction]
var moves := {}                  # name -> {secs, n, loop, pose: func(t from 0 to 1) -> Dictionary, row}
var _mat: ShaderMaterial
var _index := {}


func _init(bones_: Array) -> void:
	bones = bones_
	for i in bones.size():
		_index[bones[i][0]] = i
	_all.append(self)


## The time goes on for all of them, by the seconds the game went on.
static func go_on(dt: float) -> void:
	clock += dt
	for r in _all:
		if r._mat:
			r._mat.set_shader_parameter("clock", clock)
			r._mat.next_pass.set_shader_parameter("clock", clock)


func add(name: String, secs: float, n: int, loop: bool, pose: Callable) -> void:
	moves[name] = {"secs": secs, "n": n, "loop": loop, "pose": pose}


func bone(name: String) -> int:
	return _index[name]


func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/figure.gdshader")
		_mat.set_shader_parameter("surfaces", PixelArt.surfaces())
		_mat.set_shader_parameter("poses", _bake())
		_mat.set_shader_parameter("clock", clock)
		var rim := ShaderMaterial.new()
		rim.shader = load("res://shaders/figure_rim.gdshader")
		rim.set_shader_parameter("poses", _mat.get_shader_parameter("poses"))
		_mat.next_pass = rim
	return _mat


## What the shader needs to know to play a movement: where it starts in the texture, its frames (less than 0: once, then
## it stays on the last), when it began, how long it takes. `rate`: how much faster than usual.
func play(name: String, began: float, rate := 1.0) -> Vector4:
	var m: Dictionary = moves[name]
	if not m.has("row"):
		_rows()
	return Vector4(m["row"], m["n"] if m["loop"] else -m["n"], began, m["secs"] / rate)


func _rows() -> int:
	var row := 0
	for name: String in moves:
		moves[name]["row"] = row
		row += moves[name]["n"]
	return row


func _bake() -> ImageTexture:
	var wide := bones.size() * 3
	var data := PackedFloat32Array()
	data.resize(wide * _rows() * 4)
	var at := 0
	for name: String in moves:
		var m: Dictionary = moves[name]
		for f in m["n"]:
			for x: Transform3D in stand(m["pose"].call(float(f) / (m["n"] if m["loop"] else m["n"] - 1))):
				for k in 3:
					data[at] = x.basis.x[k]
					data[at + 1] = x.basis.y[k]
					data[at + 2] = x.basis.z[k]
					data[at + 3] = x.origin[k]
					at += 4
	return ImageTexture.create_from_image(Image.create_from_data(wide, data.size() / wide / 4, false, Image.FORMAT_RGBAF, data.to_byte_array()))


## Where every bone is in a pose. A pose is bone -> how it is turned (Vector3, radians), or [turned, shifted, scale].
## "move": [yaw, shift] takes the whole figure along, as for somebody who paces up and down.
func stand(pose: Dictionary) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var mv: Array = pose.get("move", [0.0, Vector3.ZERO])
	var all := Transform3D(Basis(Vector3.UP, mv[0]), mv[1])
	for b: Array in bones:
		var p: Variant = pose.get(b[0], Vector3.ZERO)
		var turn: Vector3 = p[0] if p is Array else p
		var shift: Vector3 = p[1] if p is Array else Vector3.ZERO
		var size: float = p[2] if p is Array and p.size() > 2 else 1.0
		var up: Transform3D = all if b[1] < 0 else out[b[1]]
		var x := up * Transform3D(Basis.from_euler(turn), b[2] + shift)
		if b[3]:  # what is held points where the pose says, however the arm is bent
			x.basis = all.basis * Basis.from_euler(turn)
		out.append(x)
		if size != 1.0:
			out[-1].basis = out[-1].basis.scaled(Vector3.ONE * maxf(size, 0.001))
	return out


## The place of a bone's joint, or of a point in its frame, at a moment of a movement: where an arrow leaves, where a
## stone hangs.
func point(name: String, t: float, bone_: String, p := Vector3.ZERO) -> Vector3:
	return stand(moves[name]["pose"].call(t))[_index[bone_]] * p


## Between the poses [[when from 0 to 1, pose], ...], easing in and out.
static func between(keys: Array, t: float) -> Dictionary:
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			return mix(keys[i - 1][1], keys[i][1], smoothstep(keys[i - 1][0], keys[i][0], t))
	return keys[-1][1]


static func mix(a: Dictionary, c: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k: String in a.keys() + c.keys():
		if out.has(k):
			continue
		if k == "move":
			var m0: Array = a.get(k, [0.0, Vector3.ZERO])
			var m1: Array = c.get(k, [0.0, Vector3.ZERO])
			out[k] = [lerpf(m0[0], m1[0], t), m0[1].lerp(m1[1], t)]
			continue
		var p := _full(a.get(k, Vector3.ZERO))
		var q := _full(c.get(k, Vector3.ZERO))
		out[k] = [p[0].lerp(q[0], t), p[1].lerp(q[1], t), lerpf(p[2], q[2], t)]
	return out


static func _full(p: Variant) -> Array:
	return [p, Vector3.ZERO, 1.0] if p is Vector3 else [p[0], p[1], p[2] if p.size() > 2 else 1.0]


# --- meshes --------------------------------------------------------------------------------

## Builds a part with `part` and gives it to a bone; `at` places it in the bone's frame.
func put(b: Models.Builder, bone_: String, part: Callable, tint := FIXED, at := Transform3D.IDENTITY) -> void:
	var first := b.verts.size()
	part.call()
	var id := Vector2(_index[bone_], tint)
	var nb := at.basis.inverse().transposed()
	for i in range(first, b.verts.size()):
		b.sizes[i] = id
		b.verts[i] = at * b.verts[i]
		b.normals[i] = (nb * b.normals[i]).normalized()


func commit(b: Models.Builder) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.verts
	arrays[Mesh.ARRAY_NORMAL] = b.normals
	arrays[Mesh.ARRAY_COLOR] = b.colors
	arrays[Mesh.ARRAY_TEX_UV] = b.uvs
	arrays[Mesh.ARRAY_TEX_UV2] = b.sizes
	arrays[Mesh.ARRAY_CUSTOM0] = _round_normals(b)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.surface_set_material(0, material())
	return mesh


## For every corner the mean of the normals that meet there: for the rim (figure_rim.gdshader).
static func _round_normals(b: Models.Builder) -> PackedFloat32Array:
	var sum := {}
	for i in b.verts.size():
		var key := [b.verts[i].snappedf(0.001), b.sizes[i].x]
		sum[key] = sum.get(key, Vector3.ZERO) + b.normals[i]
	var out := PackedFloat32Array()
	for i in b.verts.size():
		var n: Vector3 = sum[[b.verts[i].snappedf(0.001), b.sizes[i].x]].normalized()
		out.append_array([n.x, n.y, n.z])
	return out
