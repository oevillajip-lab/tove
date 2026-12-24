extends "res://herramientas/probar_mundo5b.gd"
## Mundo 5: volver para atrás donde ya se levantaron los Yvy Póra. --solo=corrida, corrida_lena, vuelta_monte, vuelta_lena


## Los que están de pie, y si alguno que ya se había levantado volvió a ser mata.
func _de_pie(bichos: Array, antes := {}) -> bool:
	var bien := true
	for b in bichos:
		if antes.has(b) and (b.es_arbusto() or b.estado == YvyPora.Estado.ESCONDE):
			bien = false
		if b.estado == YvyPora.Estado.CORRE:
			antes[b] = true
	return bien


func _espera_morir(cuadros: int) -> int:
	for k in cuadros:
		await _cuadros(1)
		if not n.activo:
			return k
	return -1


func _pasa_la_primera() -> YvyPersecucion:
	await _evento5(["yvy_pora"], 29700)
	comprobar(await _corre(31345, [31162]), "salta el primer barranco " + _donde())
	Input.action_release("derecha")
	await _cuadros(100)
	comprobar(n.activo, "se queda del otro lado " + _donde())
	return _nodo(YvyPersecucion)


func _corrida() -> void:
	var p: YvyPersecucion = await _pasa_la_primera()
	var b: YvyPora = p._bichos[0]
	comprobar(b.estado == YvyPora.Estado.CORRE and b.animado.mirando > 0.0, "del otro lado lo espera de pie, mirándolo (a %d px)" % (n.global_position.x - b.position.x))
	await _poner(31150, j.escena.terreno.altura_en(x0 + 31150, dy + 500) - 12.0)
	Input.action_press("izquierda")
	var k := await _espera_morir(240)
	Input.action_release("izquierda")
	comprobar(k >= 0, "vuelve sin la leña y lo mata (a los %d cuadros) %s" % [k, _donde()])


func _corrida_lena() -> void:
	var p: YvyPersecucion = await _pasa_la_primera()
	n.lena.dar()
	await _con_lena(p._bichos.slice(0, 1), 31150)


func _con_lena(bichos: Array, x: float) -> void:
	await _poner(x, j.escena.terreno.altura_en(x0 + x, dy + 500) - 12.0)
	n.lena.dar()
	var levantados := {}
	var bien := true
	var cerca := INF
	var tuvo := 0
	for k in 1500:
		if k % 25 == 0 and n.lena.tiene:
			await _doble()
		await _cuadros(1)
		bien = bien and _de_pie(bichos, levantados)
		if n.lena.tiene:
			tuvo = k
			for b in bichos:
				cerca = minf(cerca, absf(b.position.x - n.global_position.x))
			if not n.activo:
				break
		if not n.activo:
			break
	comprobar(tuvo > 240, "sacudiéndola lo dejan %.1f s (el más cercano a %d px)" % [tuvo / 60.0, cerca])
	comprobar(not n.activo and not n.lena.tiene, "se le apaga y lo matan " + _donde())
	comprobar(bien and not levantados.is_empty(), "ninguno se volvió a esconder (%d de pie)" % levantados.size())


func _cruza_el_monte() -> YvyMonte:
	var m := await _monte(38900)
	comprobar(await _corre(40050), "cruza la primera tierra con la leña " + _donde())
	Input.action_release("derecha")
	await _poner(40600, j.escena.terreno.altura_en(x0 + 40600, dy + 500) - 12.0)
	await _cuadros(30)
	return m


func _vuelta_monte() -> void:
	var m := await _cruza_el_monte()
	n.lena.apagar()
	await _poner(40060, j.escena.terreno.altura_en(x0 + 40060, dy + 500) - 12.0)
	Input.action_press("izquierda")
	var k := await _espera_morir(400)
	Input.action_release("izquierda")
	comprobar(k >= 0, "vuelve sin la leña al monte y lo matan (a los %d cuadros) %s" % [k, _donde()])
	comprobar(m.tierras[0]["paso"], "esa tierra ya estaba pasada")
	for q in 400:
		await _cuadros(1)
		if n.activo and q > 60:
			break
	await _cuadros(90)
	comprobar(n.activo, "revive y no lo matan ahí nomás " + _donde())


func _vuelta_lena() -> void:
	var m := await _cruza_el_monte()
	await _con_lena(m.tierras[0]["bichos"], 40060)
