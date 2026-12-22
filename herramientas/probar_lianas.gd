extends "res://herramientas/probar_mundo3.gd"
## Todas las lianas de ladera del juego, con el dedo: sube desde el pie hasta pasar el borde, y vuelve a bajar.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_lianas.gd -- --captura=prueba [--cual=0,3] [--fotos=/tmp/f]


func _probar() -> void:
	var cual := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cual="):
			cual = a.trim_prefix("--cual=")
		if a.begins_with("--fotos="):
			fotos = a.trim_prefix("--fotos=")
	j = Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	n = j.nino
	await _cuadros(15)
	j.eventos.pendientes.clear()
	var lianas: Array = j.escena.datos["decorado"].filter(func(d): return d.get("escalable", false))
	var vistas := {}
	for i in lianas.size():
		var m := j.escena.inicios.rfind_custom(func(x): return x <= float(lianas[i]["x"]) + 600.0)
		var pieza: String = lianas[i]["pieza"].get_file()
		comprobar(not vistas.has([m, pieza]), "mundo %d: %s no se repite" % [m + 1, pieza])
		vistas[[m, pieza]] = true
		if cual == "" or str(i) in cual.split(","):
			await _una(i, lianas[i], "mundo %d, x %d" % [m + 1, lianas[i]["x"] - j.escena.inicios[m]])
	print("errores: ", errores)
	quit(1 if errores > 0 else 0)


func _una(i: int, d: Dictionary, donde: String) -> void:
	print("-- liana ", i, " · ", donde)
	var dir := -1.0 if d["espejo"] else 1.0
	var punta: float = d["y"] - d["alto"]
	await _poner(d["x"] - dir * 45.0, d["y"] - 30.0)
	await _cuadros(30)
	n.mirando = dir
	for k in 2:
		_toque(DEDO, true)
		await _cuadros(3)
		await _soltar_dedo()
		await _cuadros(4)
	await _cuadros(5)
	if not n.escalando():
		print("   niño ", n.global_position - Vector2(d["x"], d["y"]), " mira ", n.mirando, " piso ", n.is_on_floor(), " empuja ", n._empujar.activo, " trepando ", n.trepando)
	comprobar(n.escalando(), "desde el suelo, con doble toque, toma la liana")
	await _foto("%d_a" % i)
	await _deslizar(Vector2(0, -120))
	for k in 1100:
		await _cuadros(1)
		if not n.trepando:
			break
		if k % 50 == 0 and absf(n.global_position.y - 130.0 - punta) < 17.0 or n._trepar.en_el_borde() and k % 10 == 0:
			await _foto("%d_b%04d" % [i, k])
	await _soltar_dedo()
	await _cuadros(40)
	comprobar(n.activo and n.is_on_floor() and n.global_position.y < punta + 20.0, "sube hasta arriba y pasa el borde (y %d, punta %d)" % [n.global_position.y, punta])
	await _foto("%d_c" % i)
	var atras := "izquierda" if dir > 0.0 else "derecha"
	Input.action_press("sigilo")
	Input.action_press(atras)
	for k in 200:
		await _cuadros(1)
		if n._trepar._rayo(n.global_position + Vector2(-dir * 26.0, -10.0), n.global_position + Vector2(-dir * 26.0, 90.0)).is_empty():
			break
	Input.action_release(atras)
	Input.action_release("sigilo")
	await _cuadros(15)
	await _deslizar(Vector2(0, 120))
	await _cuadros(80)
	comprobar(n.escalando(), "desde arriba, deslizando abajo, toma la liana")
	await _foto("%d_d" % i)
	for k in 1000:
		await _cuadros(1)
		if not n.escalando():
			break
	await _soltar_dedo()
	await _cuadros(40)
	comprobar(n.activo and n.is_on_floor() and n.global_position.y > d["y"] - 40.0, "baja hasta el suelo, vivo")
