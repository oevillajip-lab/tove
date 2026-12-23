extends "res://herramientas/probar_mundo4.gd"
## Mundo 5 (la tierra del Ao Ao), jugado por partes.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_mundo5.gd -- --captura=prueba --solo=palmeras [--fotos=/tmp/f]


func _probar() -> void:
	var solo := "palmeras"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			fotos = a.trim_prefix("--fotos=")
		if a.begins_with("--solo="):
			solo = a.trim_prefix("--solo=")
		if a.begins_with("--cada="):
			_cada = int(a.trim_prefix("--cada="))
	j = Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	n = j.nino
	await _cuadros(15)
	_todos = j.escena.datos["eventos"].duplicate(true)
	j.eventos.pendientes.clear()
	x0 = j.escena.inicios[4]
	dy = j.escena.alturas[4]
	for p in solo.split(","):
		print("-- ", p)
		await call("_" + p)
	print("errores: ", errores)
	quit(1 if errores > 0 else 0)


func _con5(tipos: Array) -> void:
	j.eventos.pendientes = _todos.filter(func(e): return e["tipo"] in tipos and float(e["disparo_x"]) > x0)


func _doble() -> void:
	for i in 2:
		_toque(DEDO, true)
		await _cuadros(3)
		_toque(DEDO, false)
		await _cuadros(4)


## Se abraza a la palmera (doble toque) y sube "s" cuadros con el dedo.
func _palmera(sube: int) -> bool:
	await _doble()
	if not n._tronco.activo:
		return false
	await _deslizar(Vector2(0, -120))
	await _cuadros(sube)
	await _soltar_dedo()
	return true


## Salta de la palmera hacia un lado con el dedo; queda apoyado si "sigue" (se agarra de lo que alcance).
func _saltar_de_palmera(dir: float, espera := 60) -> void:
	await _deslizar(Vector2(120 * dir, 0))
	await _cuadros(espera)
	await _soltar_dedo()
	await _cuadros(20)


func _palmeras() -> void:
	await _poner(-700, j.escena.terreno.altura_en(x0 - 700, dy + 300) - 20.0)
	comprobar(await _ir(1600), "sale de la orilla y camina por la tierra talada " + _donde())
	await _poner(2782, dy + 870)
	comprobar(not await _trepar_borde("derecha") or mio(n.global_position.x) < 2990, "al peñasco no se llega saltando " + _donde())
	await _poner(2782, dy + 870)
	n.mirando = 1.0
	comprobar(await _palmera(290), "se abraza a la palmera inclinada " + _donde())
	await _foto("palmera")
	var y := n.global_position.y
	await _cuadros(60)
	comprobar(n._tronco.activo and absf(n.global_position.y - y) < 1.0, "al soltar el dedo queda quieto, abrazado")
	await _saltar_de_palmera(1.0)
	comprobar(n.activo and n.is_on_floor() and mio(n.global_position.x) > 3000 and n.global_position.y - dy < 660, "salta de la palmera al peñasco " + _donde())
	comprobar(await _ir(4215), "baja del otro lado hasta el barranco " + _donde())
	n.mirando = 1.0
	comprobar(await _palmera(330), "trepa la palmera del borde " + _donde())
	await _deslizar(Vector2(120, 0))
	await _cuadros(4)
	await _soltar_dedo()
	Input.action_press("agarrar")
	await _toque(DEDO, true)
	for k in 90:
		await _cuadros(1)
		if n._tronco.activo or n.is_on_floor() or not n.activo:
			break
	await _soltar_dedo()
	Input.action_release("agarrar")
	comprobar(n._tronco.activo and mio(n.global_position.x) > 4530, "cruza a la palmera del otro lado " + _donde())
	await _foto("otra")
	await _cuadros(10)
	await _deslizar(Vector2(0, 120))
	await _cuadros(330)
	await _soltar_dedo()
	comprobar(n.activo and n.is_on_floor() and mio(n.global_position.x) > 4645, "baja hasta el suelo " + _donde())
	comprobar(await _ir(6700), "sigue por el llano " + _donde())


func _estampida(x: float) -> Estampida:
	_con5(["estampida"])
	await _poner(x, j.escena.terreno.altura_en(x0 + x, dy + 500) - 10.0)
	await _cuadros(20)
	return _nodo(Estampida)


## Un animal solo lo tira y se levanta; los chicos se saltan.
func _solos() -> void:
	var e := await _estampida(7100)
	comprobar(e != null and j.escena.get_tree() != null, "empieza la estampida " + _donde())
	var cayo := false
	for k in 500:
		await _cuadros(1)
		if n.derribo.activo and not cayo:
			cayo = true
			await _foto("cae")
		if cayo and not n.derribo.activo:
			break
	comprobar(cayo and n.activo and n.is_on_floor(), "un animal solo lo tira y se levanta " + _donde())
	comprobar(await _ir(8700), "sigue entre los que pasan " + _donde())


## Espera arriba a que pase la tanda i y comprueba que sigue vivo.
func _pasa(e: Estampida, i: int, arriba: String) -> void:
	comprobar(n.activo, "llega a tiempo a " + arriba + " " + _donde())
	var visto := 0
	for k in 1500:
		await _cuadros(1)
		var t: Dictionary = e._tandas[i]
		visto = maxi(visto, (t["vivos"] as Array).size())
		if k == 260:
			await _foto("arriba_%d" % i)
		if t["estado"] == "paso" or not n.activo:
			break
	comprobar(n.activo and visto > 10 and e._tandas[i]["estado"] == "paso", "la manada (%d) pasa por abajo " % visto + _donde())


func _manada_1() -> void:
	var e := await _estampida(8600)
	await _ir(8790)
	for k in 900:                         # abajo, lo matan
		await _cuadros(1)
		if not n.activo:
			break
	comprobar(not n.activo, "quedándose abajo, la manada lo mata " + _donde())
	for k in 500:
		await _cuadros(1)
		if n.activo:
			break
	await _cuadros(5)
	comprobar(n.activo and mio(n.global_position.x) > 8000 and e._tandas[4]["estado"] == "espera", "reaparece antes del árbol y la tanda vuelve a esperar " + _donde())
	await _ir(9435)
	comprobar(await _colgarse_y_subir(), "se sube a la rama " + _donde())
	await _pasa(e, 4, "la rama")


func _manada_2() -> void:
	var e := await _estampida(9980)
	await _ir(10665)
	comprobar(await _colgarse_y_subir(), "se sube al árbol chico " + _donde())
	await _pasa(e, 5, "el árbol chico")


func _manada_3() -> void:
	var e := await _estampida(11350)
	await _ir(11985)
	comprobar(await _palmera(190), "se abraza a la palmera " + _donde())
	await _pasa(e, 6, "la palmera")


func _manada_4() -> void:
	var e := await _estampida(12620)
	Input.action_press("derecha")
	for k in 600:
		await _cuadros(1)
		if mio(n.global_position.x) > 13030 or not n.activo:
			break
	await _deslizar(Vector2(0, -120))
	for k in 60:
		await _cuadros(1)
		if n.en_liana():
			break
	Input.action_release("derecha")
	comprobar(n.en_liana(), "se cuelga de la liana " + _donde())
	await _cuadros(170)
	await _soltar_dedo_en_liana()
	await _pasa(e, 7, "la liana")


## Deja de subir sin soltarse: el dedo sigue apoyado, quieto.
func _soltar_dedo_en_liana() -> void:
	Input.action_release("saltar")


func _silencio() -> void:
	var e := await _estampida(13850)
	comprobar(await _ir(14700), "camina hacia el silencio " + _donde())
	for k in 1800:
		await _cuadros(1)
		if e.termino():
			break
	comprobar(e.termino() and Ambiente.callado and Viento.callado, "no queda ningún animal: silencio total")


## El Ao Ao, empezando en x. Con "vista", sin la escena de presentación.
func _ao_ao(x: float, vista := true) -> PersecucionAoAo:
	_con5(["ao_ao_persigue"])
	await _poner(x, j.escena.terreno.altura_en(x0 + x, dy + 500) - 10.0)
	await _cuadros(4)
	var p: PersecucionAoAo = _nodo(PersecucionAoAo)
	if vista:
		p._vista = true
		p.manada[0].visible = false
		p.manada[0].gesto("quieto")
		p._pasar("espera")
	return p


## Corre a la derecha hasta x saltando donde se pide (sin soltar).
func _corre(x: float, saltos := []) -> bool:
	var ok := await _corre_con_salto(x, saltos)
	return ok


## Debajo de una rama: salta, se cuelga y sube.
func _a_la_rama(que: String) -> void:
	comprobar(await _colgarse_y_subir() and n.en_rama, que + " " + _donde())


func _entrada() -> void:
	var p := await _ao_ao(15480, false)
	Input.action_press("derecha")
	for k in 200:
		await _cuadros(1)
		if n.congelado:
			break
	comprobar(n.congelado and p.fase == "entra", "se corta el control " + _donde())
	for k in 1500:
		await _cuadros(1)
		if p.fase == "corre":
			break
	comprobar(p.fase == "corre" and not n.congelado, "después de los gestos empieza la corrida")
	Input.action_release("derecha")
	for k in 400:
		await _cuadros(1)
		if not n.activo:
			break
	comprobar(not n.activo, "si se queda quieto lo agarra " + _donde())
	for k in 400:
		await _cuadros(1)
		if n.activo:
			break
	await _corre(15820)
	await _cuadros(60)
	comprobar(n.activo and p.fase == "corre", "reaparece y arranca sin repetir la escena " + _donde())


func _arbol_1() -> void:
	var p := await _ao_ao(15950)
	await _corre(17255)
	await _a_la_rama("se sube al primer árbol")
	await _corre(17600, [17428])
	await _cuadros(30)
	comprobar(n.activo and n.is_on_floor(), "salta de la rama al otro lado " + _donde())
	comprobar(not p.arboles[0].caido, "llegó con el árbol todavía en pie (golpes: %d)" % p.arboles[0].recibidos)
	comprobar(await _corre(19400), "se cae a la ladera, se desliza y sigue por el llano " + _donde())
	await _cuadros(60)
	comprobar(p.manada[0].position.x > x0 + 17700, "el Ao Ao cruzó atrás de él")


func _se_cae_con_el_arbol() -> void:
	var p := await _ao_ao(16500)
	await _corre(17255)
	await _a_la_rama("se sube al primer árbol")
	for k in 900:
		await _cuadros(1)
		if not n.activo:
			break
	comprobar(p.arboles[0].cayendo or p.arboles[0].caido, "a los cabezazos el árbol se viene abajo")
	comprobar(not n.activo, "si no saltó, cae con él y lo agarran " + _donde())
	for k in 400:
		await _cuadros(1)
		if n.activo:
			break
	await _cuadros(40)
	comprobar(n.activo and mio(n.global_position.x) > 16900 and p.arboles[0].recibidos == 0, "reaparece antes del árbol, otra vez en pie " + _donde())


func _arbol_2() -> void:
	var p := await _ao_ao(19300)
	comprobar(await _corre(20200, [19612]), "salta el barranco chico " + _donde())
	await _a_la_rama("se sube a la primera rama")
	await _ir(20260, [], true)
	await _a_la_rama("se sube a la segunda")
	Input.action_press("derecha")
	for k in 200:
		await _cuadros(1)
		if mio(n.global_position.x) > 20335:
			break
	await _deslizar(Vector2(0, -120))
	for k in 60:
		await _cuadros(1)
		if n.en_liana():
			break
	comprobar(n.en_liana(), "salta a la liana " + _donde())
	await _soltar_al_otro_lado()
	comprobar(n.activo and n.is_on_floor() and mio(n.global_position.x) > 20560, "cae del otro lado " + _donde())
	comprobar(not p.arboles[1].caido, "con el árbol todavía en pie (golpes: %d)" % p.arboles[1].recibidos)


## Colgado, espera el vaivén hacia la derecha y salta.
func _soltar_al_otro_lado() -> void:
	for k in 200:
		await _cuadros(1)
		var l := n._liana.liana as Liana if n.en_liana() else null
		if l == null or (l.vel_ang < 0.0 and l.angulo < -0.12) or k > 90:
			break
	Gestos.solto_liana_dir = 1.0
	await _soltar_dedo()
	await _cuadros(60)
	Input.action_release("derecha")
	await _cuadros(20)


func _pindo() -> void:
	var p := await _ao_ao(20950)
	await _corre(21610)
	comprobar(await _palmera(150), "se abraza al pindó " + _donde())
	var rondaron := 0
	for k in 2400:
		await _cuadros(1)
		if k == 500:
			await _foto("ronda")
			rondaron = p.manada.filter(func(a): return a.visible and absf(a.position.x - n.global_position.x) < 700).size()
		if p.fase == "calma" or not n.activo:
			break
	comprobar(n.activo and rondaron >= 5, "lo rodean %d y no le hacen nada" % rondaron)
	comprobar(p.fase == "calma", "se cansan y se van")
	await _deslizar(Vector2(0, 120))
	await _cuadros(200)
	await _soltar_dedo()
	comprobar(await _ir(22600), "baja y sigue " + _donde())


const SALTOS := [22950, 23510, 23950, 24610, 25000, 25590]


func _barrancos_5() -> void:
	var p := await _ao_ao(22300)
	p._pasar("calma")
	comprobar(await _corre(26000, SALTOS), "salta los seis barrancos con la manada atrás " + _donde())
	comprobar(p.fase == "segunda", "la manada ya venía corriendo")
	Input.action_press("derecha")
	for k in 60:
		await _cuadros(1)
		if mio(n.global_position.x) > 26062:
			break
	await _deslizar(Vector2(0, -120))
	for k in 60:
		await _cuadros(1)
		if n.en_liana():
			break
	comprobar(n.en_liana(), "se agarra de la liana " + _donde())
	await _soltar_al_otro_lado()
	comprobar(n.activo and n.is_on_floor() and mio(n.global_position.x) > 26440, "cruza con la liana " + _donde())


func _arbol_grande() -> void:
	var p := await _ao_ao(26700)
	p._pasar("calma")
	await _corre(27510)
	await _a_la_rama("primera rama del árbol grande")
	await _ir(27545, [], true)
	await _a_la_rama("segunda")
	await _deslizar(Vector2(0, -120))
	for k in 40:
		await _cuadros(4)
		if k == 10:
			Gestos.subir_colgado = true
		if k == 18:
			await _soltar_dedo()
	comprobar(n.en_rama, "tercera " + _donde())
	await _corre(27885, [27690])
	await _cuadros(40)
	comprobar(n.activo and n.is_on_floor(), "salta de la punta al otro lado " + _donde())
	comprobar(not p.arboles[2].caido, "con el árbol todavía en pie (golpes: %d)" % p.arboles[2].recibidos)
	comprobar(await _corre(28600), "a salvo " + _donde())
	await _cuadros(200)
	comprobar(n.activo and p.fase == "fin", "la manada queda del otro lado")
