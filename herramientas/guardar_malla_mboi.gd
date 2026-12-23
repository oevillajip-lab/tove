extends SceneTree
## Convierte lo que midió preparar_mboi_tui.py en la malla del juego (mitos/mboi_tui/malla.res, o la carpeta que se diga).


func _initialize() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var cuerpo := PackedFloat32Array(d["cuerpo"])
	var puntos := PackedVector2Array()
	for i in cuerpo.size() / 4:
		puntos.append(Vector2(cuerpo[i * 4] * 1000.0, cuerpo[i * 4 + 2] * 1000.0))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = puntos
	a[Mesh.ARRAY_CUSTOM0] = cuerpo
	a[Mesh.ARRAY_CUSTOM1] = PackedFloat32Array(d["rigido"])
	if d.has("pico"):                     # cuánto es de la mandíbula cada punto
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array(d["pico"].map(func(k): return Vector2(k, 0.0)))
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(d["caras"])
	var m := ArrayMesh.new()
	var f := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES | f << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | f << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	m.set_meta("largo", d["largo"])
	if d.has("bisagra"):
		m.set_meta("bisagra", Vector2(d["bisagra"][0], d["bisagra"][1]))
	m.set_meta("hombro", d["hombro"])
	print(ResourceSaver.save(m, "res://mitos/%s/malla.res" % (OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "mboi_tui"), ResourceSaver.FLAG_COMPRESS), " puntos ", puntos.size())
	quit()
