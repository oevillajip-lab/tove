extends "res://herramientas/probar_mundo5.gd"
## Mundo 5, de la parte 4 en adelante (Yvy Póra, cueva, leña, incendio...). Igual que probar_mundo5.gd, con --solo=<parte>.


func _evento5(tipos: Array, x: float) -> void:
	_con5(tipos)
	await _poner(x, j.escena.terreno.altura_en(x0 + x, dy + 500) - 10.0)
	await _cuadros(20)


## Corre y se cuelga de la liana que está pasando el borde "borde"; llega al otro lado.
func _por_la_liana(borde: float, hasta: float) -> void:
	Input.action_press("derecha")
	for k in 400:
		await _cuadros(1)
		if mio(n.global_position.x) > borde - 18.0 or not n.activo:
			break
	await _deslizar(Vector2(0, -120))
	for k in 60:
		await _cuadros(1)
		if n.en_liana():
			break
	comprobar(n.en_liana(), "se agarra de la liana " + _donde())
	await _soltar_al_otro_lado()
	comprobar(n.activo and n.is_on_floor() and mio(n.global_position.x) > hasta, "llega al otro lado " + _donde())


func _corrida() -> void:
	await _evento5(["yvy_pora", "estacas"], 29700)
	comprobar(await _corre(31500, [31162]), "salta el primer barranco con el Yvy atrás " + _donde())
	await _por_la_liana(31960, 32325)
	Input.action_press("derecha")
	var montones := [33330.0, 33640.0]
	for k in 900:
		await _cuadros(1)
		if not montones.is_empty() and mio(n.global_position.x) > montones[0] - 105.0:
			montones.pop_front()
			await _saltar()
		if mio(n.global_position.x) > 34050 or not n.activo:
			break
	comprobar(n.activo, "se desliza y salta las estacas " + _donde())
	comprobar(await _corre(35300, [34500]), "salta el pozo de estacas " + _donde())


func _estacas_matan() -> void:
	await _evento5(["estacas"], 34300)
	await _corre(34700)
	comprobar(not n.activo, "el que no salta se clava " + _donde())


func _cueva() -> void:
	await _evento5(["cueva_pombero"], 34760)
	var c: CuevaPombero = _nodo(CuevaPombero)
	await _corre(36760)
	comprobar(n.congelado, "en la cueva se corta el control " + _donde())
	var camina := 0
	for k in 3000:
		await _cuadros(1)
		if c.fase == "camina":
			camina += 1
		if c.fase == "fin":
			break
	comprobar(c.fase == "fin" and not n.congelado and n.is_on_floor(), "lo sigue y vuelve el control (caminó %.1f s) " % (camina / 60.0) + _donde())
	comprobar(c._fogata().encendida, "la fogata quedó prendida")
	comprobar(await _prender_lena(), "agarra la leña " + _donde())


## Los pollitos se oyen antes de ver al Pombero, y callan al verlo: en el mundo 2 y en la cueva.
func _pollitos() -> void:
	for d in [[1, 15600, 17000, 17600, -200.0], [4, 34600, 35100, 0, 0.0]]:
		x0 = j.escena.inicios[d[0]]
		dy = j.escena.alturas[d[0]]
		j.eventos.pendientes = _todos.filter(func(e): return e.get("tipo") == "pollitos" and float(e["disparo_x"]) > x0 and float(e["disparo_x"]) < x0 + 40000.0)
		await _poner(d[1], j.escena.terreno.altura_en(x0 + d[1], dy + d[4]) - 12.0)
		await _poner(d[2], j.escena.terreno.altura_en(x0 + d[2], dy + d[4]) - 12.0)
		var p: Pollitos = null
		var pios := 0
		var antes := 0
		for k in 400:
			await _cuadros(1)
			p = _nodo(Pollitos)
			if p and p._faltan != antes:
				antes = p._faltan
				pios += 1
		comprobar(pios >= 4, "pían los pollitos en el mundo %d (%d)" % [d[0] + 1, pios])
		if d[3]:
			await _poner(d[3], j.escena.terreno.altura_en(x0 + d[3], dy + d[4]) - 12.0)
			await _cuadros(5)
			comprobar(_nodo(Pollitos) == null, "callan cuando ya se lo ve " + _donde())


func _prender_lena() -> bool:
	await _doble()
	for k in 300:
		await _cuadros(1)
		if n.lena.tiene and not n.manos.ocupado():
			break
	return n.lena.tiene


func _monte(x: float) -> YvyMonte:
	await _evento5(["yvy_monte", "grieta"], x)
	n.lena.dar()
	await _cuadros(5)
	return _nodo(YvyMonte)


func _tirar_lena() -> void:
	Input.action_press("apuntar")
	await _cuadros(4)
	Input.action_release("apuntar")
	for k in 200:
		await _cuadros(1)
		if not n.lena.tiene and not n.manos.ocupado():
			break


func _recoger() -> bool:
	for k in 120:
		if n.lena._suelta == null or absf(n.lena._suelta.global_position.x - n.global_position.x) < 60.0:
			break
		var a := "derecha" if n.lena._suelta.global_position.x > n.global_position.x else "izquierda"
		Input.action_press(a)
		await _cuadros(1)
		Input.action_release(a)
	await _cuadros(6)
	await _doble()
	for k in 80:
		await _cuadros(1)
		if n.lena.tiene and not n.manos.ocupado():
			break
	return n.lena.tiene and n.activo


func _cruces() -> void:
	var m := await _monte(38900)
	comprobar(await _corre(40050), "con la leña pasa entre todos sin que lo toquen " + _donde())
	comprobar(m.tierras[0]["bichos"].all(func(b): return b.es_arbusto()), "siguen siendo matas")
	await _tirar_lena()
	print("leña en ", mio(n.lena._suelta.global_position.x) if n.lena._suelta else NAN)
	await _por_la_liana(40100, 40425)
	comprobar(await _recoger(), "cruza y agarra la leña antes de que lleguen " + _donde())
	await _cuadros(90)
	comprobar(n.activo and not m.tierras[1]["bichos"].any(func(b): return b.estado == YvyPora.Estado.ESCONDE or b.animado.animation == "correr"), "con la leña no se esconden ni atacan")
	comprobar(await _corre(41635), "llega al escalón " + _donde())
	await _tirar_lena()
	print("leña en ", mio(n.lena._suelta.global_position.x) if n.lena._suelta else NAN)
	comprobar(await _trepar_ya(), "trepa el escalón " + _donde())
	comprobar(await _recoger(), "la agarra arriba " + _donde())
	comprobar(await _corre(42820), "sigue " + _donde())
	await _tirar_lena()
	await _por_la_liana(42900, 43225)
	comprobar(await _recoger(), "segunda liana y otra vez la leña " + _donde())


func _sin_lena() -> void:
	var m := await _monte(38900)
	n.lena.tiene = false
	await _corre(39400)
	for k in 200:
		await _cuadros(1)
		if not n.activo:
			break
	comprobar(not n.activo, "sin la leña lo agarran " + _donde())


## Parado en su lugar, sacude la leña cada tanto: aguanta hasta que uno lo agarra, viene el viento y la llama lo toca.
func _hasta_el_fuego(m: YvyMonte) -> void:
	await _corre(44470)
	comprobar(m.cerco.fase == "cerco", "se paran todos " + _donde())
	var vistas := []
	var dura := 0
	var preso := 0
	for k in 1800:
		await _cuadros(1)
		preso += int(n.congelado or n.guion != 0.0)
		dura += int(m.cerco.fase == "cerco")
		if not vistas.has(m.cerco.fase):
			vistas.append(m.cerco.fase)
			print("   ", m.cerco.fase, " a los %.1f s" % (k / 60.0))
		if m.cerco._calma > 1.2 and m.cerco.fase == "cerco":
			await _doble()
		if m.cerco.fase == "fuego" or not n.activo:
			break
	comprobar(n.activo and vistas == ["cerco", "agarra", "viento", "fuego"], "uno lo agarra, viene el viento y la llama lo prende")
	comprobar(preso == 0, "nunca pierde el control")
	comprobar(dura > 60 * 8, "dura %.1f s contando desde que se para" % (dura / 60.0))


func _ardiendo(m: YvyMonte) -> int:
	return m.cerco.bichos.filter(func(b): return b._fuego != null).size()


func _cerco() -> void:
	var m := await _monte(44200)
	await _hasta_el_fuego(m)
	comprobar(_ardiendo(m) == 1 and not m.cerco.incendio.arde(), "se prende uno, y solo ese")
	await _cuadros(150)
	comprobar(_ardiendo(m) > 3, "corre y prende a los otros (%d)" % _ardiendo(m))
	comprobar(await _corre(47500, [44690, 45840]), "corre del incendio y pasa los charcos " + _donde())
	comprobar(_ardiendo(m) > 4, "se pasaron el fuego (%d)" % _ardiendo(m))
	await _cuadros(200)
	comprobar(not n.lena.tiene and n.activo, "la leña se consumió " + _donde())


## Se queda parado en medio del incendio y muere: los Yvy Póra ya se quemaron, no salen más.
func _incendio() -> void:
	var m := await _monte(44200)
	await _hasta_el_fuego(m)
	for k in 1500:
		await _cuadros(1)
		if not n.activo:
			break
	comprobar(not n.activo, "si no corre, el fuego lo alcanza")
	print("   se prendieron ", _ardiendo(m), " de ", m.cerco.bichos.size())
	await _cuadros(400)
	comprobar(n.activo and m.cerco.fase == "fin" and m.cerco.bichos.all(func(b): return not b.visible), "vuelve a salvo y ya no están " + _donde())
	comprobar(await _corre(47500, [44690, 45840]), "sigue solo " + _donde())


## Rodeado, si se arrima a uno lo mata, aunque esté sacudiendo la leña.
func _arrimarse() -> void:
	var m := await _monte(44200)
	await _corre(44470)
	await _cuadros(200)
	Input.action_press("derecha")
	for k in 200:
		await _cuadros(1)
		if k % 20 == 0:
			n.lena.tocar()
		if not n.activo:
			break
	Input.action_release("derecha")
	comprobar(not n.activo and m.cerco.fase == "cerco", "se arrima y lo agarran " + _donde())


func _quieto() -> void:                      # el que no sacude la leña, o no corre del fuego, muere
	var m := await _monte(44200)
	await _corre(44470)
	for k in 700:
		await _cuadros(1)
		if not n.activo:
			break
	comprobar(not n.activo and m.cerco.fase == "cerco", "si no sacude la leña lo agarran")
	await _cuadros(200)
	comprobar(n.activo and n.lena.tiene, "reaparece con la leña " + _donde())


## Salta contra el escalón, se cuelga y sube sin perder tiempo.
func _trepar_ya() -> bool:
	Input.action_press("derecha")
	await _deslizar(Vector2(0, -120))
	for k in 200:
		await _cuadros(1)
		if k == 14:
			Gestos.subir_colgado = true
		if k > 14 and not n.trepando and n.is_on_floor():
			break
	await _soltar_dedo()
	Input.action_release("derecha")
	return n.activo and n.global_position.y - dy < 1100.0


## Ya llegó a los Ao Ao: muera donde muera, los Yvy Póra no vuelven, ni los del cerco ni los de atrás.
func _no_vuelven() -> void:
	var m := await _monte(47800)
	n.lena.tiene = false
	for donde in [47800.0, 44280.0, 40500.0]:
		j.punto_control = Vector2(x0 + donde, j.escena.terreno.altura_en(x0 + donde, dy + 500) - 10.0)
		n.morir()
		await _cuadros(200)
		comprobar(n.activo and not n.lena.tiene, "reaparece " + _donde())
		await _corre(donde + 300.0)
		await _cuadros(150)
		if donde > 46900.0:                  # ahí ya lo pueden estar agarrando los Ao Ao: eso es otra cosa
			print("   vivo ", n.activo, ", cerco ", m.cerco.fase)
		comprobar((n.activo or donde > 46900.0) and m.cerco.fase == "fin" and m.tierras.all(func(t): return t["bichos"].all(func(b): return b.es_arbusto() or not b.visible)), "no sale ninguno " + _donde())
