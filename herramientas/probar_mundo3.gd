extends SceneTree
## Lo que se empuja, la bajada por la liana, el río y los animales del mundo 3 (C4 a C20), con el dedo.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_mundo3.gd -- --captura=prueba [--solo=liana,rio] [--fotos=/tmp/f]
## Con ventana (sin --headless) y --fotos, guarda capturas de cada paso.
var errores := 0
var j: Juego
var n: Nino
var x0 := 0.0
var fotos := ""
const DEDO := Vector2(900, 600)


func _initialize() -> void:
	call_deferred("_probar")


func comprobar(ok: bool, mensaje: String) -> void:
	print("ok     " if ok else "FALLA  ", mensaje)
	if not ok:
		errores += 1


func _foto(nombre: String) -> void:
	if fotos != "":
		await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [fotos, nombre])


func _cuadros(k: int) -> void:
	for i in k:
		await physics_frame


func _poner(x: float, y: float) -> void:
	for a in ["derecha", "izquierda", "sigilo", "saltar", "bajar", "agarrar"]:
		Input.action_release(a)
	n.limite_caida = INF                      # viene de otro mundo: Juego lo ajusta en su próximo cuadro
	n.reaparecer(Vector2(x0 + x, y))
	j._volviendo = false
	j.camara.global_position = j.camara._destino()
	await _cuadros(20)


func _toque(p: Vector2, apretado: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = apretado
	Input.parse_input_event(e)


## Apoya el dedo y lo desliza; queda apoyado (levantar con _soltar_dedo).
func _deslizar(hacia: Vector2) -> void:
	_toque(DEDO, true)
	await _cuadros(1)
	for i in 6:
		var e := InputEventScreenDrag.new()
		e.position = DEDO + hacia * (i + 1) / 6.0
		Input.parse_input_event(e)
		await _cuadros(1)


func _soltar_dedo(donde := DEDO) -> void:
	_toque(donde, false)
	await _cuadros(2)


func _objeto(tipo) -> Node:
	for c in j.get_children():
		if is_instance_of(c, tipo) and c.is_inside_tree():
			return c
	return null


func mio(x: float) -> float:
	return x - x0


func _probar() -> void:
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = a.trim_prefix("--solo=")
		if a.begins_with("--fotos="):
			fotos = a.trim_prefix("--fotos=")
	j = Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	n = j.nino
	x0 = j.escena.inicios[2]
	await _cuadros(15)
	j.eventos.pendientes.clear()
	for p in ["tapires", "pecaries", "arbol", "cascada", "monos", "liana", "rio", "teju", "deslizar"]:
		if solo == "" or p in solo.split(","):
			print("-- ", p)
			await call("_deslizar_pendiente" if p == "deslizar" else "_" + p)
	print("errores: ", errores)
	quit(1 if errores > 0 else 0)


func _tapires() -> void:
	await _poner(3300, 500)
	var t: TapiresMatorral = _objeto(TapiresMatorral)
	var cajas := []
	for d in t._tapires:
		var a: Animado = d["nodo"]
		var ancho := a.sprite_frames.get_frame_texture(a.animation, a.frame).get_width() * absf(a.scale.x)
		cajas.append([a.position.x - ancho * 0.5, a.position.x + ancho * 0.5])
		comprobar(a.offset != Vector2.ZERO, "el tapir en %d está parado en el suelo" % mio(a.position.x))
	cajas.sort_custom(func(a, b): return a[0] < b[0])
	comprobar(cajas[0][1] < cajas[1][0] and cajas[1][1] < cajas[2][0], "los tres tapires están separados")
	await _poner(3500, 500)
	await _foto("tapires_1")
	n.global_position.x = x0 + 3900.0
	await _cuadros(60)
	await _foto("tapires_2")
	t.golpeado(t._tapires[0]["nodo"].global_position)
	await _cuadros(38)
	await _foto("tapires_3")
	await _cuadros(14)
	await _foto("tapires_4")
	await _cuadros(200)
	comprobar(t._roto and is_instance_valid(t._matorral) and t._matorral.get_child_count() > 20, "rompen el ramerío y los restos quedan en el suelo (%d pedazos)" % t._matorral.get_child_count())
	comprobar(t._matorral._pedazos.is_empty(), "los restos ya están quietos")
	await _foto("tapires_5")
	await _deslizar(Vector2(120, 0))
	await _cuadros(180)
	comprobar(mio(n.global_position.x) > 4650.0, "el niño pasa por encima de los restos (x %d)" % mio(n.global_position.x))
	await _soltar_dedo()


func _pecaries() -> void:
	await _poner(5500, 100)
	var cfg: Dictionary
	for e in j.escena.datos["eventos"]:
		if e.get("tipo") == "manada" and e.get("ya_estan", false):
			cfg = e
			break                         # la de este mundo: la primera (el mundo 4 tiene la suya)
	var m := Manada.new()
	j.add_child(m)
	m.iniciar(cfg, n, j.escena.terreno, null)
	j.registrar_manada(m)
	await _cuadros(30)
	m._huir_del_fuego()
	var bajo := false
	var sin_cueva := 0
	for i in 420:
		await _cuadros(1)
		if i in [50, 90, 150]:
			n.global_position.x = x0 + 6300.0
			await _foto("pecaries_%d" % i)
		for p in m.miembros:
			if p.global_position.y > 260.0:
				if not bajo:
					print("   baja: x ", int(mio(p.global_position.x)), " y ", int(p.global_position.y), " cria ", p.es_cria(), " estado ", p.estado, " aire ", p._en_aire)
				bajo = true
	comprobar(not bajo, "ninguno baja por la pendiente")
	comprobar(m.miembros.is_empty(), "se van todos por arriba (%d quedan, x %s)" % [m.miembros.size(), str(m.miembros.map(func(p): return int(mio(p.global_position.x))))])
	j.manadas.clear()
	m.queue_free()
	await _poner(6560, 60)
	await _deslizar(Vector2(120, 0))
	var hondo := 0.0
	for i in 420:
		await _cuadros(1)
		hondo = maxf(hondo, n.global_position.y)
		if i == 200:
			await _foto("charco")
	comprobar(n.activo and mio(n.global_position.x) > 7900.0, "resbala, cruza el charco y sigue (x %d, hondo %d)" % [mio(n.global_position.x), hondo])
	await _soltar_dedo()


func _doble_toque() -> void:
	for i in 2:
		_toque(DEDO, true)
		await _cuadros(3)
		_toque(DEDO, false)
		await _cuadros(4)


func _arbol() -> void:
	await _poner(10050, 180)
	var t: TroncoAtado = _objeto(TroncoAtado)
	await _foto("arbol_1")
	await _deslizar(Vector2(120, 0))
	var empujo := false
	for i in 200:
		await _cuadros(1)
		empujo = empujo or n._empujar.activo or t._fuerza > 0.0
		if not n.activo:
			break
	await _soltar_dedo()
	comprobar(not empujo and not n.activo, "solo avanzando no empuja nada: cae al barranco")
	await _cuadros(200)
	comprobar(n.activo, "y reaparece (x %d)" % mio(n.global_position.x))
	await _poner(t.cara_empuje().x - x0 - 80.0, 180)
	await _doble_toque()
	await _cuadros(60)
	comprobar(n._empujar.activo and t._fuerza == 0.0, "doble toque: queda en posición, sin empujar todavía")
	await _foto("arbol_2")
	await _deslizar(Vector2(-120, 0))
	await _cuadros(20)
	await _soltar_dedo()
	comprobar(not n._empujar.activo, "hacia atrás lo suelta")
	await _poner(t.cara_empuje().x - x0 - 80.0, 180)
	await _doble_toque()
	for k in 3:                        # un solo doble toque alcanza para los tres esfuerzos
		await _deslizar(Vector2(120, 0))
		await _cuadros(60)
		comprobar(n._empujar.activo and t._rotas() == k, "esfuerzo %d: hacia adelante, empuja" % (k + 1))
		await _foto("arbol_%d" % (k + 3))
		await _cuadros(330 if k == 0 else 150)
		comprobar(n.activo and t._rotas() == k + 1, "esfuerzo %d: aunque no suelte, corta una sola liana (%d) y no se cae" % [k + 1, t._rotas()])
		await _soltar_dedo()
		await _cuadros(60)
	await _cuadros(140)
	comprobar(t.estado == RamaPartida.Estado.PUENTE and n.activo and not n.congelado, "el árbol cae de puente y el niño sigue vivo (x %d)" % mio(n.global_position.x))
	await _deslizar(Vector2(120, 0))
	await _cuadros(60)
	await _foto("arbol_5")
	await _cuadros(100)
	comprobar(n.activo and mio(n.global_position.x) > 11000.0 and n.global_position.y < 260.0, "cruza caminando por el árbol (x %d)" % mio(n.global_position.x))
	await _soltar_dedo()
	await _foto("arbol_6")


func _cascada() -> void:
	await _poner(14900, 700)
	n.lena.tiene = true
	n.lena.fuego.visible = true
	n.lena.fuego.encender(true)
	await _foto("cascada_1")
	await _deslizar(Vector2(120, 0))
	await _cuadros(75)
	comprobar(not n.lena.tiene and not n.lena.fuego.visible, "la cascada apaga la leña (x %d)" % mio(n.global_position.x))
	await _foto("cascada_2")
	await _soltar_dedo()


func _monos() -> void:
	await _poner(15650, 700)
	var k: Kai = _objeto(Kai)
	await _cuadros(60)
	comprobar(k._monos.size() == 6 and k._carayas.size() == 2, "la tropa está en el árbol")
	await _foto("monos_1")
	n.global_position = Vector2(x0 + 15868.0, 440.0)   # parado en la rama baja
	await _cuadros(100)
	comprobar(n.global_position.y > 700.0 and n.activo, "sacuden el árbol y lo tiran sin matarlo (y %d)" % n.global_position.y)
	n.global_position.x = x0 + 15650.0
	await _vaiven(k)
	var tiros := await _pedradas(k)
	comprobar(tiros < 15, "tirando de verdad se les pega 3 veces (%d tiros)" % tiros)
	comprobar(k.estado == Kai.Estado.SE_FUERON, "con 3 pedradas se van")
	for i in 4:
		await _foto("monos_%d" % (i + 2))
		await _cuadros(45)
	await _cuadros(300)
	comprobar(not k.get_children().any(func(c): return c is Animado), "no queda ninguno")
	n.global_position = Vector2(x0 + 15868.0, 440.0)
	await _cuadros(60)
	comprobar(n.en_rama, "sin monos, el niño se queda en la rama")


## 30 s mirándolos: nunca pasa mucho rato sin un mono quieto a tiro, y suben y bajan.
func _vaiven(k: Kai) -> void:
	var sin := 0
	var peor := 0
	var veces := 0
	for i in 1800:
		await _cuadros(1)
		var a_tiro := k._monos.any(func(m): return m.position.y > 470.0 and not Kai._rutina(m).viajando)
		if a_tiro and sin > 0:
			veces += 1
		sin = 0 if a_tiro else sin + 1
		peor = maxi(peor, sin)
		if i % 300 == 0:
			await _foto("vaiven_%d" % (i / 300))
	comprobar(peor < 360 and veces >= 2, "bajan a tiro cada tanto (%d veces, a lo sumo %.1f s arriba)" % [veces, peor / 60.0])


## Todo con el dedo: doble toque en la pedrera, mantener, deslizón corto hacia un mono y soltar.
func _pedradas(k: Kai) -> int:
	for tiro in 15:
		n.global_position = Vector2(x0 + 15470.0, 760.0)
		await _cuadros(30)
		for i in 2:
			_toque(DEDO, true)
			await _cuadros(3)
			await _soltar_dedo()
			await _cuadros(4)
		await _cuadros(70)
		if n.objeto_en_mano == null:
			comprobar(false, "agarra una piedra con doble toque")
			return 99
		n.global_position.x = x0 + [15470.0, 15560.0, 15650.0][tiro % 3]
		await _cuadros(5)
		var dianas := k.dianas()
		var hacia: Vector2 = dianas[tiro % dianas.size()] - n.objeto_en_mano.global_position
		_toque(DEDO, true)
		await _cuadros(20)
		for i in 6:
			var e := InputEventScreenDrag.new()
			e.position = DEDO + hacia.normalized().rotated(0.15) * 90.0 * (i + 1) / 6.0
			Input.parse_input_event(e)
			await _cuadros(1)
		await _soltar_dedo(DEDO + hacia.normalized() * 90.0)
		await _cuadros(110)
		if k.estado == Kai.Estado.SE_FUERON:
			return tiro + 1
	return 99


func _liana() -> void:
	await _poner(16990, 140)
	await _deslizar(Vector2(120, 0))
	await _cuadros(14)
	await _soltar_dedo()
	await _cuadros(20)
	comprobar(n.is_on_floor(), "parado al borde (x %d)" % mio(n.global_position.x))
	await _deslizar(Vector2(0, 120))      # un deslizón corto hacia abajo y suelta
	await _soltar_dedo()
	await _cuadros(90)
	comprobar(n.activo and n.escalando(), "desliza hacia abajo y queda sujeto a la liana, sin mantener (y %d)" % n.global_position.y)
	await _foto("liana_1")
	var y := n.global_position.y
	await _deslizar(Vector2(0, 120))
	await _soltar_dedo()
	await _cuadros(30)
	comprobar(n.escalando() and n.activo, "otro deslizón corto en lo alto no lo suelta")
	await _deslizar(Vector2(0, 120))      # mantiene: baja
	await _cuadros(120)
	comprobar(n.escalando() and n.global_position.y > y + 50.0, "manteniendo abajo, baja (y %d)" % n.global_position.y)
	await _foto("liana_2")
	await _cuadros(780)
	await _soltar_dedo()
	await _cuadros(30)
	comprobar(n.activo and n.is_on_floor() and not n.escalando() and n.global_position.y > 700.0, "llega a tierra firme, vivo (x %d, y %d)" % [mio(n.global_position.x), n.global_position.y])
	await _foto("liana_3")


func _rio() -> void:
	await _poner(17150, 700)
	var t: TroncoRio = _objeto(TroncoRio)
	var quieto: float = t._tronco.position.x
	await _foto("rio_0")
	await _deslizar(Vector2(120, 0))
	await _cuadros(55)
	comprobar(not n._empujar.activo and t._tronco.position.x == quieto, "solo avanzando no mueve el tronco")
	await _soltar_dedo()
	await _doble_toque()
	await _deslizar(Vector2(120, 0))
	await _cuadros(30)
	comprobar(n._empujar.activo, "con doble toque empuja el tronco de la orilla")
	await _foto("rio_1")
	for i in 400:
		await _cuadros(1)
		if t.estado != TroncoRio.Estado.ORILLA:
			break
	comprobar(t.estado == TroncoRio.Estado.CAE, "el tronco cae al agua")
	await _soltar_dedo()
	await _cuadros(18)
	await _foto("rio_2")
	if fotos == "":
		await _remanso(t)
	var cuadro := 0
	await _poner(17480, 700)
	for i in 600:
		await _cuadros(1)
		if t._tronco.position.x - t._x0 < 10.0:
			break
	await _deslizar(Vector2(120, 0))
	while mio(n.global_position.x) < 17600.0 and cuadro < 200:
		await _cuadros(1)
		cuadro += 1
	Input.action_press("saltar")
	await _cuadros(3)
	Input.action_release("saltar")
	await _cuadros(12)
	await _soltar_dedo()
	await _cuadros(40)
	comprobar(t._encima and n.activo, "corre, salta y queda parado sobre el tronco (x %d, tronco %d)" % [mio(n.global_position.x), mio(t._tronco.position.x)])
	cuadro = 0
	while absf(t._x1 - t._tronco.position.x) > 6.0 and cuadro < 1500 and n.activo:
		await _cuadros(1)
		cuadro += 1
		if cuadro in [120, 400, 700]:
			await _foto("rio_cruza_%d" % cuadro)
	comprobar(n.activo and t._encima and cuadro > 540 and cuadro < 960, "cruza en %.1f s" % (cuadro / 60.0))
	await _deslizar(Vector2(120, 0))
	await _cuadros(100)
	comprobar(n.activo and mio(n.global_position.x) > 19760.0 and n.is_on_floor(), "baja en la otra orilla (x %d)" % mio(n.global_position.x))
	await _foto("rio_fin")
	await _soltar_dedo()
	n.atrapado(false)                      # muere: el tronco queda arrimado donde reaparece
	await _cuadros(5)
	await _poner(17180, 700)
	comprobar(absf(t._tronco.position.x - t._x0) < 60.0, "si se ahoga, el tronco lo espera en la orilla")


## Nadie sube: el tronco se va y vuelve.
func _remanso(t: TroncoRio) -> void:
	await _cuadros(560)                    # lo deja ir: el remanso lo trae de vuelta
	var lejos := 0.0
	for i in 540:
		await _cuadros(1)
		lejos = maxf(lejos, t._tronco.position.x - t._x0)
	comprobar(lejos > 300.0 and n.activo, "si no sube, la corriente se lo lleva (%d px)" % lejos)
	for i in 600:
		await _cuadros(1)
		if t._tronco.position.x - t._x0 < 14.0:
			break
	comprobar(t._tronco.position.x - t._x0 < 14.0, "y vuelve a arrimarse a la orilla")


## Con el dedo mantenido, salta desde donde está hacia dir (0 = derecho arriba) y dice si se colgó o trepó.
func _salta_y_agarra(dir: float, corre := 0) -> bool:
	Gestos.tactil = false
	var lado := "derecha" if dir > 0.0 else "izquierda"
	if dir != 0.0:
		Input.action_press(lado)
		await _cuadros(corre)
	Input.action_press("agarrar")
	Input.action_press("saltar")
	await _cuadros(4)
	Input.action_release("saltar")
	for i in 60:
		await _cuadros(1)
		if n.esta_colgado() or n.trepando or (i > 10 and n.is_on_floor()):
			break
	Input.action_release(lado)
	var si := n.esta_colgado() or n.trepando
	if si:
		await _cuadros(24)
		Input.action_press("saltar")
		await _cuadros(4)
		Input.action_release("saltar")
		for i in 110:                      # ya arriba, suelta: si no, se agarra de la rama siguiente
			await _cuadros(1)
			if not n.trepando:
				break
	Input.action_release("agarrar")
	await _cuadros(20)
	return si


func _teju() -> void:
	var roca: RocaTeju = _objeto(RocaTeju)
	roca._disparo_x = INF                  # sin el Teju Jagua: nada tiene que quedar al alcance
	if fotos == "":
		await _sin_roca()
	await _poner(20290, 700)
	await _cuadros(60)
	roca._disparo_x = x0 + 20280.0
	var hasta := 0
	var t := roca._teju
	for k in [165, 300, 420, 540, 760, 980, 1100, 1200]:
		await _cuadros(k - hasta)
		hasta = k
		await _foto("teju_%04d" % k)
	for i in 900:
		await _cuadros(1)
		if roca._estado == RocaTeju.Estado.TRANCADA:
			break
	comprobar(roca._estado == RocaTeju.Estado.TRANCADA, "tira la roca y queda trancada en el árbol")
	await _cuadros(30)
	await _foto("teju_trancada")
	for i in 700:
		await _cuadros(1)
		if not n.congelado:
			break
	comprobar(not n.congelado, "vuelve el control")
	await _cuadros(120)
	await _foto("teju_gira")
	await _cuadros(260)
	await _foto("teju_se_va")
	var antes := t.position.x
	await _cuadros(60)
	comprobar(t.position.x > antes + 50.0 and t.position.x < antes + 110.0, "se va caminando lento (%d px/s)" % (t.position.x - antes))
	await _poner(20620, 700)
	Gestos.tactil = false
	Input.action_press("izquierda")
	await _cuadros(45)
	await _foto("teju_tira")
	for i in 200:
		await _cuadros(1)
		if roca._estado == RocaTeju.Estado.ASENTADA:
			break
	Input.action_release("izquierda")
	comprobar(roca._estado == RocaTeju.Estado.ASENTADA and n.activo, "tira de la liana, se aparta y la roca cae sin tocarlo (x %d)" % mio(n.global_position.x))
	await _cuadros(60)
	await _foto("teju_roca")
	await _poner(20735, 700)
	await _salta_y_agarra(1.0, 4)
	comprobar(n.global_position.y < 610.0 and n.is_on_floor(), "se sube a la roca (y %d)" % n.global_position.y)
	n.global_position = Vector2(x0 + 20925.0, 560.0)
	await _cuadros(10)
	await _salta_y_agarra(0.0)
	comprobar(n.en_rama and n.global_position.y < 400.0, "de la roca a la rama alta (y %d)" % n.global_position.y)
	await _foto("teju_rama")
	n.global_position.x = x0 + 20900.0
	await _cuadros(10)
	await _salta_y_agarra(0.0)
	comprobar(n.en_rama and n.global_position.y < 270.0, "a la rama de más arriba (y %d)" % n.global_position.y)
	await _salta_y_agarra(1.0, 6)
	await _cuadros(40)
	comprobar(n.is_on_floor() and mio(n.global_position.x) > 21020.0 and n.global_position.y < 110.0, "llega a la cima (x %d, y %d)" % [mio(n.global_position.x), n.global_position.y])
	await _foto("teju_cima")
	Input.action_press("derecha")
	await _cuadros(400)
	Input.action_release("derecha")
	comprobar(mio(n.global_position.x) > 22400.0, "camina por el campo abierto (x %d)" % mio(n.global_position.x))
	await _foto("teju_campo")


func _sin_roca() -> void:
	for x in [20510, 20560, 20620, 20680, 20720, 20840, 20900, 20960, 21030]:
		await _poner(x, 700)
		var si: bool = await _salta_y_agarra(0.0 if x < 21000 else 1.0)
		comprobar(not si and n.global_position.y > 720.0, "sin la roca no llega a nada (x %d, y %d)" % [x, n.global_position.y])


## La pendiente del C7 al C8: se tira, baja sentado inclinado como la cuesta y se levanta abajo.
func _deslizar_pendiente() -> void:
	Gestos.tactil = false
	await _poner(6380, 60)
	Input.action_press("derecha")
	var vistos := {}
	var giro := 0.0
	var salto := 0.0
	var antes := 0.0
	for i in 400:
		await _cuadros(1)
		if n._empinado.resbalando:
			vistos[n.animado.animation] = true
			giro = maxf(giro, n.animado.rotation)
			salto = maxf(salto, absf(n.animado.rotation - antes))
			antes = n.animado.rotation
			if fotos != "" and int(n._empinado._t * 60.0) in [10, 40, 80, 120]:
				await _foto("baja_%03d" % i)
		elif not vistos.is_empty():
			break
	Input.action_release("derecha")
	comprobar(vistos.keys() == [&"deslizar"], "baja toda la cuesta deslizándose %s" % [vistos.keys()])
	comprobar(giro > 0.5 and salto < 0.15, "inclinado como la cuesta, sin sacudones (%.2f, %.2f)" % [giro, salto])
	await _cuadros(12)
	await _foto("levanta")
	comprobar(n.animado.animation == &"deslizar", "abajo se levanta")
	await _cuadros(70)
	comprobar(n.activo and n.is_on_floor() and n.animado.animation != &"deslizar" and is_zero_approx(n.animado.rotation), "queda parado (x %d, y %d)" % [mio(n.global_position.x), n.global_position.y])
