extends SceneTree
## El comienzo: la escena termina sola, devuelve el control y no se repite al morir.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_apertura.gd -- --captura=prueba --ancho=3060

func _initialize() -> void:
	call_deferred("_correr")


func _ver(bien: bool, que: String) -> int:
	print("ok     " if bien else "MAL    ", que)
	return 0 if bien else 1


func _correr() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ancho="):            # el de la pantalla, con 1080 de alto (teléfono: 2340 o 3060)
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
			root.content_scale_size = Vector2i(int(a.trim_prefix("--ancho=")), 1080)
	var j := Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	var n: Nino = j.nino
	var mal := 0
	var alto := INF
	var cuadros := 0
	var mira := Vector2.INF
	var salto := 0.0                             # lo más que se corre la cámara en un cuadro
	var salto_fin := 0.0                         # y desde que se levanta hasta 2 s después del control
	var despues := 0
	var control := Vector2.ZERO                  # dónde estaba la cámara al volver el control
	while cuadros < 1300 and despues < 120:
		await process_frame
		var c := j.camara.get_screen_center_position() - j.camara.offset   # sin el temblor del golpe
		if j.apertura and cuadros > 5:
			salto = maxf(salto, c.distance_to(mira))
			if j.apertura._fase in ["levanta", "fin"]:
				salto_fin = maxf(salto_fin, c.distance_to(mira))
			if j.apertura._fase == "fin":
				if despues == 0:
					control = c
				despues += 1
		mira = c
		alto = minf(alto, n.global_position.y)
		cuadros += 1
	mal += _ver(cuadros < 1300, "la escena termina sola (%.1f s)" % (cuadros / 60.0))
	mal += _ver(salto < 25.0 and salto_fin < 8.0, "la cámara nunca salta (%.1f px por cuadro; al levantarse %.1f)" % [salto, salto_fin])
	mal += _ver(mira.distance_to(control) < 12.0, "al volver el control la cámara ya está quieta (%.1f px)" % mira.distance_to(control))
	mal += _ver(n.global_position.y - alto > 600.0 and n.global_position.y - alto < 950.0, "cae de alto, no mortal (%d px)" % (n.global_position.y - alto))
	mal += _ver(n.activo and not n.trepando and n.guion == 0.0, "vuelve el control")
	var x := n.global_position.x
	Input.action_press("derecha")
	for i in 60: await physics_frame
	Input.action_release("derecha")
	mal += _ver(n.global_position.x > x + 200.0, "corre para adelante")
	Input.action_press("izquierda")
	for i in 400: await physics_frame
	Input.action_release("izquierda")
	mal += _ver(n.global_position.x > -80.0 and n.global_position.y < 900.0, "el pie del peñasco lo frena (x %d)" % n.global_position.x)
	n.morir()
	for i in 200: await physics_frame
	mal += _ver(n.activo and n.global_position.x > 0.0 and n.global_position.y > 700.0, "al morir vuelve al punto de control (%d, %d)" % [n.global_position.x, n.global_position.y])
	print("errores: ", mal)
	quit(mal)
