extends SceneTree
## Renderiza una animación 3D (.fbx) a cuadros de silueta negra plena (00.png, 01.png, ...) + anim.json
## sin necesitar Blender, usando FBXDocument y SubViewport de Godot 4.8.
## Uso: godot --path . --script res://herramientas/render_fbx_silueta.gd -- <entrada.fbx> <carpeta_salida> [cuadros=16] [alto=234] [escala=0.6649]

func _init() -> void:
	call_deferred("_correr")


func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		push_error("Uso: -- <entrada.fbx> <carpeta_salida> [cuadros=16] [alto=234] [escala=0.6649]")
		quit(1)
		return
	var ruta_fbx := ProjectSettings.globalize_path(a[0])
	var dir_out := ProjectSettings.globalize_path(a[1])
	var cuadros := int(a[2]) if a.size() > 2 else 16
	var alto := int(a[3]) if a.size() > 3 else 234
	var escala_json := float(a[4]) if a.size() > 4 else 0.6649
	DirAccess.make_dir_recursive_absolute(dir_out)

	var doc := FBXDocument.new()
	var est := FBXState.new()
	if doc.append_from_file(ruta_fbx, est) != OK:
		push_error("No se pudo abrir FBX: " + ruta_fbx)
		quit(1)
		return
	var modelo: Node3D = doc.generate_scene(est)

	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	vp.add_child(modelo)

	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.albedo_color = Color.BLACK
	negro.cull_mode = BaseMaterial3D.CULL_DISABLED
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		m.material_override = negro

	var ap: AnimationPlayer = null
	var aps := modelo.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		ap = aps[0] as AnimationPlayer
	if ap == null or ap.get_animation_list().is_empty():
		push_error("El FBX no trae animaciones.")
		quit(1)
		return
	var anim_name: String = ""
	for n in ap.get_animation_list():
		if n != "RESET":
			anim_name = n
			break
	if anim_name == "":
		anim_name = ap.get_animation_list()[0]
	var anim_res: Animation = ap.get_animation(anim_name)
	var dur := maxf(anim_res.length, 0.1)
	print("Animación FBX: %s (%.2f s, %d cuadros)" % [anim_name, dur, cuadros])

	ap.play(anim_name)
	ap.pause()
	ap.seek(0.0, true)
	for i in 3:
		await process_frame

	# Calcular caja envolvente del personaje en cuadro 0
	var caja := AABB()
	var primera := true
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.global_transform * m.get_aabb()
		caja = b if primera else caja.merge(b)
		primera = false
	var altura_3d := maxf(caja.size.y, 0.1)
	var centro := caja.get_center()

	# Cámara ortográfica de costado mirando hacia +Z (perfil clásico del juego)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = altura_3d * 1.45
	vp.add_child(cam)
	cam.look_at_from_position(centro + Vector3(altura_3d * 3.5, 0.0, 0.0), centro, Vector3.UP)
	cam.near = 0.01
	cam.far = altura_3d * 12.0
	cam.current = true

	var imgs: Array[Image] = []
	var rect_union := Rect2i()
	var tiene_rect := false
	for i in cuadros:
		var f := float(i) / float(maxi(1, cuadros - 1))
		var t := dur * f
		ap.seek(t, true)
		# Completar giro real 3D de 180° (de perfil derecho a perfil izquierdo, pasando de frente)
		modelo.rotation.y = PI + f * (PI * 0.5)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		var r := img.get_used_rect()
		if r.size.x > 0 and r.size.y > 0:
			rect_union = r if not tiene_rect else rect_union.merge(r)
			tiene_rect = true
		imgs.append(img)

	if not tiene_rect:
		push_error("Render vacío: no se dibujó malla 3D.")
		quit(1)
		return

	# Recortar todos los cuadros al mismo recuadro común y escalar al alto pedido (234 px)
	var esc := float(alto) / float(rect_union.size.y)
	var out_w := maxi(16, int(round(rect_union.size.x * esc)))
	for i in imgs.size():
		var sub := imgs[i].get_region(rect_union)
		sub.resize(out_w, alto, Image.INTERPOLATE_LANCZOS)
		# Asegurar negro pleno puro con alfa limpio
		for y in alto:
			for x in out_w:
				var c := sub.get_pixel(x, y)
				sub.set_pixel(x, y, Color(0.0, 0.0, 0.0, c.a))
		sub.save_png(dir_out.path_join("%02d.png" % i))

	var meta := {
		"fps": 14,
		"bucle": false,
		"ancla": [int(out_w / 2.0), alto],
		"escala": escala_json,
	}
	var f := FileAccess.open(dir_out.path_join("anim.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	print("Renderizado %d cuadros (%dx%d) en %s" % [cuadros, out_w, alto, dir_out])
	quit(0)
