extends SceneTree
## Packs a baked house into one resource for the game. -- build/h1.bin ramps.png res://assets/models/name.res
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open(a[0], FileAccess.READ)
	var nv := f.get_32()
	var nt := f.get_32()
	var w := f.get_32()
	var h := f.get_32()
	var ll := f.get_32()
	var lt := f.get_32()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
	arr[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
	arr[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
	var rgb := f.get_buffer(nv * 3)
	var col := PackedColorArray()
	for i in nv:
		col.append(Color8(rgb[i * 3], rgb[i * 3 + 1], rgb[i * 3 + 2]))
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = f.get_buffer(nt * 12).to_int32_array()
	var looks := ImageTexture.create_from_image(Image.create_from_data(w, h, true, Image.FORMAT_RGBA8, f.get_buffer(ll)))
	var turns := ImageTexture.create_from_image(Image.create_from_data(w, h, true, Image.FORMAT_RGBA8, f.get_buffer(lt)))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/painted.gdshader")
	mat.set_shader_parameter("looks", looks)
	mat.set_shader_parameter("turns", turns)
	mat.set_shader_parameter("ramps", ImageTexture.create_from_image(Image.load_from_file(a[1])))
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, mat)
	im.generate_lods(60.0, 25.0, [])
	var lods := {}  # how coarse -> its triangles; kept beside the mesh, for the game sets it into others
	var count := []
	for i in im.get_surface_lod_count(0):
		lods[im.get_surface_lod_size(0, i)] = im.get_surface_lod_indices(0, i)
		count.append(im.get_surface_lod_indices(0, i).size() / 3)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	mesh.set_meta("lods", lods)
	var err := ResourceSaver.save(mesh, a[2], ResourceSaver.FLAG_COMPRESS)
	print("packed ", a[2], "  triangles ", nt, "  simpler versions ", count, lods.keys(), "  error ", err, "  ", FileAccess.get_file_as_bytes(a[2]).size() / 1024, " KB")
	quit()
