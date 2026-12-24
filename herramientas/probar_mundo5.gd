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


## Los chicos lo hacen trastabillar, sin matarlo ni tumbarlo.
func _solos() -> void:
	await _estampida(7100)
	var lento := false
	Input.action_press("derecha")
	for k in 700:
		await _cuadros(1)
		if n.lento > 0.0 and not lento:
			lento = true
			await _foto("trastabilla")
		if mio(n.global_position.x) > 8700.0:
			break
	Input.action_release("derecha")
	comprobar(lento and n.activo, "un animal chico lo hace trastabillar y sigue " + _donde())


## Se sube al refugio que tiene al lado (el juego anda normal, sin saltear nada).
func _subirse(r: int) -> bool:
	match r:
		9330: return await _ir(9435) and await _colgarse_y_subir()
		9709, 11988, 14029: return await _ir(r - 3) and await _palmera(110)
		10640: return await _ir(10665) and await _colgarse_y_subir()
	Input.action_press("derecha")                     # la liana del árbol grande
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
	await _cuadros(170)
	Input.action_release("saltar")                    # deja de subir sin soltarse
	return n.en_liana()


func _bajarse() -> void:
	if n._tronco.activo or n.en_liana():
		Gestos.solto_liana_dir = 1.0 if n.en_liana() else 0.0
		await _deslizar(Vector2(120, 0))
		await _cuadros(3)
		await _soltar_dedo()
	else:
		await _deslizar(Vector2(0, 120))
		await _cuadros(4)
		await _soltar_dedo()
	for k in 200:
		await _cuadros(1)
		if n.is_on_floor() and n.global_position.y > dy + 800.0:
			break


## De árbol en árbol, bajando en cada claro: del refugio "de" al "a", con un claro entero.
func _claro(de: int, a: int) -> void:
	var e := await _estampida(de - 190.0)
	e._abrir_claro(0.0)
	comprobar(await _subirse(de), "sube a %d " % de + _donde())
	for vuelta in 2:
		while e.carril != "pasa" and n.activo:
			await _cuadros(1)
		if vuelta == 0:
			await _foto("arriba_%d" % de)
			while e.carril == "pasa" and n.activo:
				await _cuadros(1)
			comprobar(n.activo, "la manada pasa por abajo de %d " % de + _donde())
			await _cuadros(25)                        # lo que tarda uno en darse cuenta
			await _bajarse()
			print("abajo, faltan ", snappedf(e._reloj, 0.1), " de ", e.carril, " ", _donde())
			var ok := await _subirse(a)
			print("arriba, faltan ", snappedf(e._reloj, 0.1), " de ", e.carril, " ", _donde())
			comprobar(ok, "llega a %d en un claro " % a + _donde())
	while e.carril == "pasa" and n.activo:
		await _cuadros(1)
	comprobar(n.activo, "a salvo en %d " % a + _donde())


func _claro_1() -> void:
	await _claro(9330, 9709)


func _claro_2() -> void:
	await _claro(9709, 10640)


func _claro_3() -> void:
	await _claro(10640, 11988)


func _claro_4() -> void:
	await _claro(11988, 13030)


func _claro_5() -> void:
	await _claro(13030, 14029)


## Entra corriendo a la primera manada: alcanza para llegar al primer árbol. Quedándose abajo, lo mata; y al reaparecer
## tiene el control y tiempo de sobra para subirse, desde cualquier punto de control.
func _revivir_1() -> void:
	await _revivir([[8560, 9330], [9960, 10640]])


func _revivir_2() -> void:
	await _revivir([[11330, 11988], [12600, 13030]])


func _revivir_3() -> void:
	await _revivir([[13800, 14029]])


func _revivir(puntos: Array) -> void:
	var e: Estampida
	for c in puntos:
		if e == null:
			e = await _estampida(c[0])
		else:
			await _poner(c[0], j.escena.terreno.altura_en(x0 + c[0], dy + 500) - 10.0)
			j.punto_control = n.global_position
			e._reponer(0.0)
		await _cuadros(10)
		await _ir(c[0] + 230.0)
		for k in 1500:
			await _cuadros(1)
			if not n.activo:
				break
		comprobar(not n.activo, "quedándose abajo lo mata " + _donde())
		for k in 500:
			await _cuadros(1)
			if n.activo:
				break
		await _cuadros(2)
		comprobar(n.activo and not e.acecha() and absf(mio(n.global_position.x) - c[0]) < 60.0, "reaparece en %d sin nada encima " % c[0] + _donde())
		await _cuadros(50)
		comprobar(await _subirse(c[1]), "y llega al árbol " + _donde())
		await _bajarse()


## Corriendo sin subirse nunca lo alcanzan; y los Ao Ao no salen mientras quede una manada.
func _de_corrida() -> void:
	var e := await _estampida(8600)
	await _ir(14600)
	comprobar(not n.activo, "de corrida, sin subirse, no se pasa " + _donde())
	for k in 300:
		await _cuadros(1)
	_con5(["ao_ao_persigue"])
	e.carril = "pasa"
	e._largar({"animales": {"tatu": 1}, "largo": 100})
	await _poner(15860, j.escena.terreno.altura_en(x0 + 15860, dy + 500) - 10.0)
	await _cuadros(30)
	comprobar(not n.congelado or not e.acecha(), "los Ao Ao esperan a que termine de pasar")


func _silencio() -> void:
	var e := await _estampida(14200)
	comprobar(await _ir(14700), "camina hacia el silencio " + _donde())
	for k in 1800:
		await _cuadros(1)
		if e.termino():
			break
	comprobar(e.termino() and Ambiente.callado and Viento.callado, "no queda ningún animal: silencio total")


## El Ao Ao, empezando en x. Con "vista", sin la escena de presentación.
func _ao_ao(x: float, vista := true) -> PersecucionAoAo:
	var viejo := _nodo(PersecucionAoAo) as Node
	if viejo:                                 # si no, la manada de la parte anterior sigue cazando
		viejo.free()
	_con5(["ao_ao_persigue"])
	await _poner(x, j.escena.terreno.altura_en(x0 + x, dy + 500) - 10.0)
	await _cuadros(4)
	var p: PersecucionAoAo = _nodo(PersecucionAoAo)
	if vista:
		p._vista = true
		p.manada.guardar()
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
	comprobar(await _huir_a(p, 17900), "llega a la palmera de la cornisa " + _donde())
	comprobar(await _espera_que_se_vayan(p), "la rondan y se van")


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
	comprobar(n.activo and mio(n.global_position.x) > 15400 and p.arboles[0].recibidos == 0, "reaparece antes del árbol, otra vez en pie " + _donde())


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
	comprobar(await _huir_a(p, 21380), "y llega a la palmera " + _donde())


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
	Input.action_release("derecha")               # sin quedarse parado: lo alcanzan
	await _cuadros(2)


func _pindo() -> void:
	var p := await _ao_ao(20950)
	await _corre(21610)
	comprobar(await _palmera(150), "se abraza al pindó " + _donde())
	var rondaron := 0
	for k in 2400:
		await _cuadros(1)
		rondaron = maxi(rondaron, p.manada.todos.filter(func(a): return a.visible and absf(a.position.x - n.global_position.x) < 1500).size())
		if k == 420:
			await _foto("ronda")
		if p.fase == "calma" or not n.activo:
			break
	comprobar(n.activo and rondaron >= 4, "lo rodean %d y no le hacen nada" % rondaron)
	comprobar(p.fase == "calma", "se cansan y se van")
	await _deslizar(Vector2(0, 120))
	await _cuadros(200)
	await _soltar_dedo()
	comprobar(await _ir(22600), "baja y sigue " + _donde())


const SALTOS := [22950, 23510, 23950, 24610, 25000, 25590]


func _barrancos_5() -> void:
	var p := await _ao_ao(25330)
	p._todos = true
	p._calma()
	comprobar(await _corre(26000, [25590]), "de la última palmera al barranco de la liana " + _donde())
	comprobar(p.fase == "corre", "la manada ya venía corriendo")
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
	comprobar(n.activo and n.is_on_floor() and mio(n.global_position.x) > 26440, "cruza con la liana %s (activo %s, el más cercano a %d px)" % [_donde(), n.activo, p.manada.por_cercania(n.global_position.x).map(func(a): return absf(a.position.x - n.global_position.x)).front()])
	comprobar(await _huir_a(p, 26890), "y llega a la palmera " + _donde())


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


## Un gigante también cae, y con él el niño.
func _gigante() -> void:
	for g in [[21015.0, 3, 1], [26770.0, 4, 1]]:
		var p := await _ao_ao(float(g[0]) - 300.0)
		p._todos = true
		p._salen()
		await _cuadros(30)
		var t: ArbolTumbado = p.arboles[g[1]]
		var rama: CollisionShape2D = t.arbol.get_children().filter(func(c): return c is StaticBody2D)[g[2]].get_child(1)
		n.global_position = rama.global_position + (rama.shape as SegmentShape2D).a + Vector2(0, -14)
		n.velocity = Vector2.ZERO
		var rama_ok := false
		for k in 2400:
			await _cuadros(1)
			rama_ok = rama_ok or n.en_rama
			if not n.activo:
				break
		comprobar(rama_ok and (t.cayendo or t.caido), "al gigante de %d también lo tumban (golpes: %d)" % [g[0], t.recibidos])
		var otro := p.arboles[2]                      # el de al lado: si cayó en sus ramas, embisten ese
		for k in 900:
			if not n.activo or otro.recibidos > 0:
				break
			await _cuadros(1)
		comprobar(not n.activo or otro.recibidos > 0, "y si no saltó, muere o van por el árbol donde cayó " + _donde())
		if n.activo:
			continue
		for k in 500:
			await _cuadros(1)
			if n.activo:
				break
		await _cuadros(5)
		comprobar(t.recibidos == 0 and not t.caido and t._liana.is_in_group("lianas"), "al reaparecer está en pie")


## Con toda la manada encima: nunca dos en el mismo lugar, y si el niño se queda quieto en un pedazo chico pasa uno solo.
func _manada() -> void:
	for x in [16600.0, 23300.0, 24350.0, 25350.0]:
		var p := await _ao_ao(x)
		p._pasar("espera")
		p._todos = true
		p._salen()
		var junta := INF
		var muerto := -1
		var gestos := {}
		var de_mas := 0
		for k in 900:
			await _cuadros(1)
			var v := p.manada.visibles()
			for a in v:
				if a.modo == AoAo.Modo.ESPERA:
					gestos[a.animado.animation] = true
				for b in v:
					if a != b and a._salto.is_empty() and b._salto.is_empty():
						junta = minf(junta, absf(a.position.x - b.position.x))
			if not n.activo and muerto < 0:
				muerto = k
				de_mas = v.filter(func(a): return absf(a.position.x - n.global_position.x) < 190.0).size()
				await _foto("manada_%d" % int(x))
			if muerto >= 0 and k > muerto + 60:
				break
		comprobar(muerto >= 0, "en %d lo alcanza y lo mata (cuadro %d)" % [x, muerto])
		comprobar(junta > 150.0 and de_mas == 1, "ninguno encima de otro: a %d px el más cercano; atacan %d; gestos %s" % [junta, de_mas, gestos.keys()])
		for k in 500:
			await _cuadros(1)
			if n.activo:
				break


## Cómo se ve la cacería del fondo.
func _caza() -> void:
	var e := await _estampida(7600)
	e._caza = 0.0
	n.activo = false
	await _cuadros(600)
	comprobar(e._cazas >= 1, "cacerías en el fondo: %d" % e._cazas)


# ---------- corriendo no alcanza: de palmera en palmera ----------
var _vistos := {}
var _magia := 0


## Nadie aparece ni desaparece a la vista. Va en cada cuadro.
func _mirar_bordes(p: PersecucionAoAo) -> void:
	for a in p.manada.todos:
		if n.activo and _vistos.get(a, false) != a.visible and not Vista.fuera(p, a.position.x, 172.0 * a.animado.tam):
			_magia += 1
			print("   a la vista: ", p.fase, " visible ", a.visible, " a ", int(a.position.x - n.global_position.x))
		_vistos[a] = a.visible


## Corre hasta la palmera que está en px, se abraza ("tarda" cuadros después de llegar) y sube hasta "alto" (px).
func _huir_a(p: PersecucionAoAo, px: float, saltos := [], tarda := 10, alto := 135.0) -> bool:
	var t: TroncoTrepable
	for c: TroncoTrepable in n.get_tree().get_nodes_in_group("troncos"):
		if t == null or absf(c.global_position.x - x0 - px) < absf(t.global_position.x - x0 - px):
			t = c
	var pie: float = t.en(t.abajo() - 60.0)[0]
	saltos = saltos.duplicate()
	Input.action_press("derecha")
	for k in 1500:
		await _cuadros(1)
		_mirar_bordes(p)
		if not saltos.is_empty() and mio(n.global_position.x) > saltos[0]:
			saltos.pop_front()
			await _saltar()
		if not n.activo or n.global_position.x > pie - 24.0:
			break
	Input.action_release("derecha")
	var cerca := func(): return p.manada.visibles().map(func(a): return int(n.global_position.x - a.position.x))
	var llega: Array = cerca.call()
	await _cuadros(tarda)
	await _doble()
	await _deslizar(Vector2(0, -120))
	var ok := false
	for k in 150:
		await _cuadros(1)
		_mirar_bordes(p)
		if not n.activo or p.escena.terreno.altura_en(n.global_position.x, n.pies_y() - 10.0) - n.pies_y() > alto:
			ok = n.activo and n._tronco.activo
			break
	await _soltar_dedo()
	print("   palmera %d: al llegar %s, arriba %s %s" % [px, llega, cerca.call(), _donde()])
	return ok


func _espera_que_se_vayan(p: PersecucionAoAo) -> bool:
	for k in 1800:
		await _cuadros(1)
		_mirar_bordes(p)
		if p.fase == "calma" or not n.activo:
			print("   se fueron a los %.1f s" % (k / 60.0))
			break
	await _deslizar(Vector2(0, 120))
	for k in 240:
		await _cuadros(1)
		if n.is_on_floor():
			break
	await _soltar_dedo()
	return n.activo and p.fase == "calma"


## La primera, desde la escena; y corriendo sin subirse, o quedándose a medio camino, lo matan.
func _huida_1() -> void:
	var p := await _ao_ao(15480, false)
	comprobar(await _huir_a(p, 16110), "llega a la primera palmera " + _donde())
	comprobar(await _espera_que_se_vayan(p), "la rondan y se van")
	comprobar(absf(j.punto_control.x - n.global_position.x) < 60.0, "queda guardado al pie")
	comprobar(_magia == 0, "todos entran y salen de la pantalla")


func _huida_2() -> void:
	var p := await _ao_ao(15480, false)
	p._vista = true
	comprobar(not await _huir_a(p, 16110, [], 10, 70.0) or not await _aguanta(150), "a medio camino de la palmera lo agarran " + _donde())
	for x in [18330.0, 21150.0, 22400.0, 24190.0]:
		for k in 300:
			if n.activo:
				break
			await _cuadros(1)
		p = await _ao_ao(x)
		p._todos = true
		Input.action_press("derecha")
		var k := 0
		var saltos := [19612] + SALTOS
		while n.activo and k < 1500:
			await _cuadros(1)
			k += 1
			_mirar_bordes(p)
			if not saltos.is_empty() and mio(n.global_position.x) > saltos[0]:
				saltos.pop_front()
				await _saltar()
		Input.action_release("derecha")
		var cerca: float = p.manada.por_cercania(n.global_position.x).map(func(a): return absf(a.position.x - n.global_position.x)).front()
		comprobar(not n.activo and cerca < 420.0, "de corrida desde %d lo agarran: %.1f s, a %d px " % [x, k / 60.0, cerca] + _donde())
	comprobar(_magia == 0, "todos entran y salen de la pantalla")


func _aguanta(cuadros: int) -> bool:
	for k in cuadros:
		await _cuadros(1)
		if not n.activo:
			return false
	return true


## Se pasó de largo y el niño subió al árbol: vuelve, se da vuelta y recién ahí pega. Siempre con la cabeza.
func _de_frente() -> void:
	for x in [17230.0, 20200.0, 27470.0]:
		var p := await _ao_ao(x - 700.0)
		p._salen()
		var a := p.manada.todos[0]
		var t := p.arboles.filter(func(b): return absf(b.x - x0 - x) < 5.0 or absf(b.x - x) < 5.0)[0] as ArbolTumbado
		var rama: CollisionShape2D = t.arbol.get_children().filter(func(c): return c is StaticBody2D)[0].get_child(1)
		n.global_position = rama.global_position + (rama.shape as SegmentShape2D).a.lerp((rama.shape as SegmentShape2D).b, 0.5) + Vector2(0, -14)
		n.velocity = Vector2.ZERO
		a.poner_en(x0 + x + 90.0)
		var mal := 0
		var bien := 0
		var primero := 0
		for k in 700:
			await _cuadros(1)
			if a.animado.animation == "embestir" and a.modo == AoAo.Modo.GESTO:
				if (t.arbol.global_position.x - a.position.x) * a.animado.mirando > 0.0:
					bien += 1
					primero = k if primero == 0 else primero
				else:
					mal += 1
			if t.caido or not n.activo:
				break
		comprobar(mal == 0 and bien > 0, "en el árbol de %d pega siempre de frente (primer golpe a los %.1f s, golpes %d)" % [x, primero / 60.0, t.recibidos])
		for k in 300:
			if n.activo:
				break
			await _cuadros(1)


func _de_a_palmera(desde: float, hasta: float, saltos := []) -> void:
	var p := await _ao_ao(desde)
	p._todos = true
	p._calma()
	comprobar(await _huir_a(p, hasta, saltos), "de %d llega a la palmera de %d " % [desde, hasta] + _donde())
	comprobar(await _espera_que_se_vayan(p), "la rondan y se van")
	comprobar(_magia == 0, "todos entran y salen de la pantalla")


func _huida_3() -> void: await _de_a_palmera(18330, 19330)
func _huida_4() -> void: await _de_a_palmera(21380, 22071)
func _huida_5() -> void: await _de_a_palmera(22071, 22801)
func _huida_6() -> void: await _de_a_palmera(22801, 24190, SALTOS)
func _huida_7() -> void: await _de_a_palmera(24190, 25330, [24610, 25000])
