extends "res://herramientas/probar_mundo3.gd"
## El recorrido nuevo del mundo 4: la bajada entre los árboles gigantes, de ida y de vuelta, sin morir.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_mundo4.gd -- --captura=prueba [--solo=ida,vuelta] [--fotos=/tmp/f]
var dy := 0.0


func _probar() -> void:
	var solo := "ida,vuelta"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			fotos = a.trim_prefix("--fotos=")
		if a.begins_with("--solo="):
			solo = a.trim_prefix("--solo=")
	j = Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	n = j.nino
	await _cuadros(15)
	j.eventos.pendientes.clear()
	x0 = j.escena.inicios[3]
	dy = j.escena.alturas[3]
	for p in solo.split(","):
		print("-- ", p)
		await call("_" + p)
	print("errores: ", errores)
	quit(1 if errores > 0 else 0)


func _donde() -> String:
	return "(x %d, y %d)" % [mio(n.global_position.x), n.global_position.y - dy]


## Corre hasta x; salta en los lugares pedidos.
func _ir(x: float, saltos := [], sigilo := false) -> bool:
	var dir := signf(x - mio(n.global_position.x))
	var a := "derecha" if dir > 0 else "izquierda"
	Input.action_press(a)
	if sigilo:
		Input.action_press("sigilo")
	var faltan := saltos.duplicate()
	for k in 1200:
		await _cuadros(1)
		if not faltan.is_empty() and (mio(n.global_position.x) - float(faltan[0])) * dir >= 0.0:
			faltan.pop_front()
			Input.action_press("saltar")
			await _cuadros(4)
			Input.action_release("saltar")
		if (mio(n.global_position.x) - x) * dir >= 0.0 or not n.activo:
			break
	Input.action_release(a)
	Input.action_release("sigilo")
	await _cuadros(35)
	return n.activo and n.is_on_floor() and (mio(n.global_position.x) - x) * dir >= 0.0


## Salta con el dedo apoyado: se cuelga de la rama de arriba y sube.
func _colgarse_y_subir() -> bool:
	await _deslizar(Vector2(0, -120))
	await _cuadros(40)
	if not n.trepando:
		await _soltar_dedo()
		return false
	await _soltar_y_subir()
	return n.activo and n.is_on_floor()


func _soltar_y_subir() -> void:
	Gestos.subir_colgado = true
	await _cuadros(30)
	await _soltar_dedo()          # si no, ya arriba se agarra de la rama siguiente
	for k in 120:
		await _cuadros(1)
		if not n.trepando:
			break
	await _cuadros(20)


## Salta contra un borde con el dedo apoyado hasta quedar arriba.
func _trepar_borde(lado: String) -> bool:
	Input.action_press(lado)
	await _deslizar(Vector2(0, -120))
	await _cuadros(50)
	Gestos.subir_colgado = n.trepando
	await _cuadros(110)
	await _soltar_dedo()
	Input.action_release(lado)
	await _cuadros(30)
	return n.activo and n.is_on_floor()


## Parado en una rama, desliza abajo, queda colgado y se deja caer.
func _bajar() -> void:
	await _deslizar(Vector2(0, 120))
	await _cuadros(60)
	await _soltar_dedo()
	await _cuadros(70)


func _ida() -> void:
	await _poner(6150, dy - 4640)
	comprobar(await _ir(6640, [6352]) and n.en_rama, "del cerro salta a la rama del gigante " + _donde())
	await _foto("1_rama")
	comprobar(await _ir(7030) and n.en_rama, "llega a la horqueta " + _donde())
	await _foto("2_horqueta")
	comprobar(await _ir(7560) and n.en_rama, "va hasta la punta de la rama larga " + _donde())
	await _foto("3_punta")
	comprobar(await _ir(7790) and n.en_rama, "cruza por la rama seca al árbol inclinado " + _donde())
	await _foto("4_inclinado")
	await _cuadros(120)
	comprobar(_objeto(PiezaQueCae) != null and _seca().cayo, "la rama seca cayó")
	await _foto("5_cayo")
	await _ir(7962, [], true)
	await _bajar()
	comprobar(n.activo and n.is_on_floor() and not n.en_rama, "se descuelga a la loma " + _donde())
	await _foto("7_loma")
	comprobar(await _ir(8980), "sigue hasta el segundo escalón " + _donde())
	await _foto("8_borde")


func _seca() -> PiezaQueCae:
	for c in j.get_children():
		if c is PiezaQueCae and c.global_position.x > x0 + 6000.0 and c.global_position.x < x0 + 9000.0:
			return c
	return null


func _vuelta() -> void:
	if not _seca().cayo:
		_seca().soltar()
		await _cuadros(200)
	await _poner(8300, dy - 3900)
	await _ir(8020)
	comprobar(await _trepar_borde("izquierda") and n.global_position.y - dy < -4020.0, "sube a la loma " + _donde())
	await _ir(7985 if mio(n.global_position.x) < 7985.0 else 7984, [], true)
	comprobar(await _colgarse_y_subir() and n.en_rama, "sube al muñón " + _donde())
	await _foto("9_munon")
	await _ir(7950 if mio(n.global_position.x) > 7950.0 else 7955, [], true)
	comprobar(await _colgarse_y_subir() and n.en_rama and n.global_position.y - dy < -4300.0, "sube a la rama del inclinado " + _donde())
	await _ir(7765, [], true)
	await _foto("10_punta")
	Input.action_press("izquierda")
	await _deslizar(Vector2(0, -120))
	await _cuadros(30)
	Input.action_release("izquierda")
	comprobar(n.trepando, "salta y se agarra de la punta del gigante " + _donde())
	await _foto("11_agarra")
	await _soltar_y_subir()
	comprobar(n.activo and n.en_rama, "sube al gigante " + _donde())
	comprobar(await _ir(6250, [6470]) and not n.en_rama, "vuelve al cerro " + _donde())
	await _foto("12_cerro")


