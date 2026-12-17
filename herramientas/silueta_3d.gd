extends SceneTree
## Saca la silueta negra de costado de un modelo 3D (glb), sin Blender.
## Uso: godot --path . --script res://herramientas/silueta_3d.gd -- <modelo.glb> <salida.png> [alto_px] [elevacion_grados]
## La cámara es ortográfica y mira de costado, apenas desde arriba (elevación) para
## que se vea la ronda de leña. La imagen queda recortada al borde, con el suelo abajo.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		push_error("Uso: -- <modelo.glb> <salida.png> [alto_px] [elevacion_grados]")
		quit(1)
		return
	var alto := int(a[2]) if a.size() > 2 else 600
	var elev := float(a[3]) if a.size() > 3 else 12.0
	await process_frame

	var doc := GLTFDocument.new()
	var est := GLTFState.new()
	if doc.append_from_file(a[0], est) != OK:
		push_error("No se pudo leer " + a[0])
		quit(1)
		return
	var modelo: Node3D = doc.generate_scene(est)

	var vp := SubViewport.new()
	vp.size = Vector2i(alto * 3, alto * 3)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	vp.add_child(modelo)

	# Todo negro y sin luz: solo importa la forma.
	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.albedo_color = Color.BLACK
	negro.cull_mode = BaseMaterial3D.CULL_DISABLED
	var caja := AABB()
	var primera := true
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		m.material_override = negro
		var b: AABB = m.global_transform * m.get_aabb()
		caja = b if primera else caja.merge(b)
		primera = false

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var lado := maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
	cam.size = lado * 1.6
	var centro := caja.get_center()
	var dir := Vector3(0, sin(deg_to_rad(elev)), cos(deg_to_rad(elev)))
	vp.add_child(cam)
	cam.look_at_from_position(centro + dir * lado * 4.0, centro, Vector3.UP)
	cam.near = 0.01
	cam.far = lado * 10.0
	cam.current = true

	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var usado := img.get_used_rect()
	img = img.get_region(usado)
	img.resize(int(img.get_width() * float(alto) / img.get_height()), alto, Image.INTERPOLATE_LANCZOS)
	img.save_png(a[1])
	print("Silueta guardada: %s (%dx%d)" % [a[1], img.get_width(), img.get_height()])
	quit(0)
