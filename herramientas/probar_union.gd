extends SceneTree
## Los mundos 3 a 6 van de corrido: se pasa de uno a otro caminando (del 3 al 4, por la liana).
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_union.gd -- --captura=prueba [--fotos=/tmp/f]
var errores := 0
var n: Nino
var fotos := ""


func _initialize() -> void:
	call_deferred("_probar")


func _cuadros(k: int) -> void:
	for i in k:
		await physics_frame


func comprobar(ok: bool, mensaje: String) -> void:
	print("ok     " if ok else "FALLA  ", mensaje)
	errores += 0 if ok else 1


func _foto(nombre: String) -> void:
	if fotos != "":
		await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [fotos, nombre])


func _probar() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			fotos = a.trim_prefix("--fotos=")
	var j := Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	n = j.nino
	await _cuadros(15)
	j.eventos.pendientes.clear()
	var x4 := j.escena.inicios[3]
	n.reaparecer(Vector2(x4 - 1000.0, 0.0))
	j.camara.global_position = j.camara._destino()
	await _cuadros(30)
	Input.action_press("derecha")
	await _cuadros(60)
	await _foto("campo")
	await _cuadros(120)
	Input.action_release("derecha")
	comprobar(n.is_on_floor() and n.global_position.x < x4 - 400.0, "llega al pie de la pared (x %d del mundo 4)" % (n.global_position.x - x4))
	n._escalar.desde_el_pie()
	comprobar(n.escalando(), "se agarra de la liana")
	Input.action_press("saltar")
	await _cuadros(200)
	await _foto("liana")
	for i in 700:
		await _cuadros(1)
		if n.is_on_floor() and not n.trepando:
			break
	Input.action_release("saltar")
	await _cuadros(60)
	comprobar(n.activo and n.is_on_floor() and n.global_position.y < -250.0, "trepa y entra al mundo 4 (x %d, y %d)" % [n.global_position.x - x4, n.global_position.y])
	await _foto("arriba")
	Input.action_press("derecha")
	await _cuadros(150)
	Input.action_release("derecha")
	comprobar(n.activo and n.global_position.x > x4, "sigue caminando (x %d)" % (n.global_position.x - x4))
	await _foto("mundo4")
	for m in [4, 5]:
		var x := j.escena.inicios[m]
		var y := j.escena.terreno.altura_en(x - 700.0, -2500.0)
		n.limite_caida = INF                  # Juego lo ajusta en su próximo cuadro
		n.reaparecer(Vector2(x - 700.0, y - 20.0))
		j.camara.global_position = j.camara._destino()
		await _cuadros(30)
		Input.action_press("derecha")
		await _cuadros(110)
		await _foto("mundo%d" % (m + 1))
		await _cuadros(200)
		Input.action_release("derecha")
		comprobar(n.activo and n.global_position.x > x + 200.0, "del mundo %d al %d caminando (x %d, y %d)" % [m, m + 1, n.global_position.x - x, n.global_position.y])
	print("errores: ", errores)
	quit(errores)
