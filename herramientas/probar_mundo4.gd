extends "res://herramientas/probar_mundo3.gd"
## El mundo 4 entero, jugado por partes, cada una con sus eventos. Partes: ida, vuelta, monos, yvy, pecaries, barrancos,
## rio, fondo, deslizada, kurupi, laguna (cada una se puede correr aparte y a la vez que las otras).
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_mundo4.gd -- --captura=prueba [--solo=ida,vuelta] [--fotos=/tmp/f]
var dy := 0.0
var _todos: Array = []
var _mas_alla := 0.0                      # hasta dónde se toman los eventos (el mundo 5 la corre)
var _cada := 0
var _cuadro := 0
const PASOS_VUELTA := [4535, 4515, 4500, 4480]


func _probar() -> void:
	var solo := "ida,vuelta,monos,yvy,pecaries,barrancos,rio,fondo,deslizada,kurupi,laguna"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			fotos = a.trim_prefix("--fotos=")
		if a.begins_with("--solo="):
			solo = a.trim_prefix("--solo=")
		if a.begins_with("--cada="):          # una foto cada tantos cuadros
			_cada = int(a.trim_prefix("--cada="))
	j = Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	n = j.nino
	await _cuadros(15)
	_todos = j.escena.datos["eventos"].duplicate(true)   # no los de Eventos: --solo también los filtra
	j.eventos.pendientes.clear()
	x0 = j.escena.inicios[3]
	dy = j.escena.alturas[3]
	for p in solo.split(","):
		print("-- ", p)
		await call("_" + p)
	print("errores: ", errores)
	quit(1 if errores > 0 else 0)


func _cuadros(k: int) -> void:
	for i in k:
		await physics_frame
		_cuadro += 1
		if _cada > 0 and _cuadro % _cada == 0:
			await _foto("%04d" % _cuadro)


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


## Deja solo los eventos de esos tipos (del mundo 4) para esta parte.
func _con(tipos: Array) -> void:
	j.eventos.pendientes = _todos.filter(func(e): return e["tipo"] in tipos and float(e["disparo_x"]) > x0 - 2000.0 and float(e["disparo_x"]) < x0 + 27000.0 + _mas_alla)


func _nodo(clase: Variant) -> Node:
	for c in j.get_children():
		if is_instance_of(c, clase) and (not c is PiezaQueCae or (c.global_position.x > x0 and c.global_position.x < x0 + 5000.0)):
			return c
	return null


func _saltar() -> void:
	Input.action_press("saltar")
	await _cuadros(4)
	Input.action_release("saltar")


func _ida() -> void:
	await _poner(1160, dy - 4060)
	comprobar(await _ir(1650, [1362]) and n.en_rama, "del cerro salta a la rama del gigante " + _donde())
	comprobar(await _ir(2040) and n.en_rama, "llega a la horqueta " + _donde())
	comprobar(await _ir(2570) and n.en_rama, "va hasta la punta de la rama larga " + _donde())
	comprobar(await _ir(2800) and n.en_rama, "cruza por la rama seca al árbol inclinado " + _donde())
	await _cuadros(120)
	comprobar(_seca().cayo, "la rama seca cayó")
	await _ir(2972, [], true)
	await _bajar()
	comprobar(n.activo and n.is_on_floor() and not n.en_rama, "se descuelga a la loma " + _donde())
	comprobar(await _ir(3520), "sigue hasta el segundo barranco " + _donde())
	comprobar(await _ir(3800, [3552]) and n.en_rama, "salta a la rama del samu'ũ " + _donde())
	await _foto("samuu")
	comprobar(await _ir(4350) and n.en_rama, "cruza el tronco del samu'ũ " + _donde())
	for k in 4:
		if n.en_rama:
			await _bajar()
			print("   baja a ", _donde())
	comprobar(n.activo and n.is_on_floor() and not n.en_rama, "llega al pie de los gigantes " + _donde())


func _seca() -> PiezaQueCae:
	return _nodo(PiezaQueCae)


func _vuelta() -> void:
	_seca().soltar()
	await _cuadros(200)
	await _poner(4650, dy - 2640)
	for paso in PASOS_VUELTA:
		await _ir(paso, [], true)
		comprobar(await _colgarse_y_subir() and n.en_rama, "sube a otra rama " + _donde())
	comprobar(await _ir(3480, [3640]) and not n.en_rama, "vuelve del samu'ũ al borde " + _donde())
	await _ir(3030)
	comprobar(await _trepar_borde("izquierda") and n.global_position.y - dy < -3440.0, "sube a la loma " + _donde())
	await _ir(2995 if mio(n.global_position.x) < 2995.0 else 2994, [], true)
	comprobar(await _colgarse_y_subir() and n.en_rama, "sube al muñón " + _donde())
	await _ir(2960 if mio(n.global_position.x) > 2960.0 else 2965, [], true)
	comprobar(await _colgarse_y_subir() and n.en_rama and n.global_position.y - dy < -3720.0, "sube a la rama del inclinado " + _donde())
	await _ir(2775, [], true)
	Input.action_press("izquierda")
	await _deslizar(Vector2(0, -120))
	await _cuadros(30)
	Input.action_release("izquierda")
	comprobar(n.trepando, "salta y se agarra de la punta del gigante " + _donde())
	await _soltar_y_subir()
	comprobar(n.activo and n.en_rama, "sube al gigante " + _donde())
	comprobar(await _ir(1260, [1480]) and not n.en_rama, "vuelve al cerro " + _donde())


## Parado en la rama: los monos la sacuden alguna vez y lo sueltan; con el dedo apoyado se sujeta de algo.
func _monos() -> void:
	_con(["monos_gigantes"])
	await _poner(1650, dy - 4090)
	await _cuadros(40)
	var m: MonosGigantes = _nodo(MonosGigantes)
	comprobar(m != null and n.en_rama, "hay monos y está en la rama " + _donde())
	var paran := 0
	var cayo := false
	var antes := m.estado
	for k in 3600:
		await _cuadros(1)
		if m.estado != antes and m.estado == MonosGigantes.Estado.CALMA:
			paran += 1
		antes = m.estado
		if not n.en_rama and not cayo and n.activo:
			cayo = true
			print("   lo soltaron a los ", k, " cuadros")
			break
	comprobar(cayo or paran >= 3, "sacuden y paran (%d pausas) %s" % [paran, "y lo tiran" if cayo else ""])
	await _cuadros(150)
	print("   después: ", _donde(), " vivo ", n.activo)


func _yvy() -> void:
	_con(["yvy_pora"])
	await _poner(5500, dy - 2640)
	await _cuadros(20)
	comprobar(await _corre_con_salto(6740, []), "corre delante del Yvy Póra " + _donde())
	Input.action_press("derecha")
	while mio(n.global_position.x) < 7350.0 and n.activo:
		await _cuadros(1)
	await _deslizar(Vector2(0, -120))
	await _cuadros(8)
	for k in 30:
		if n.en_liana():
			break
		await _cuadros(1)
	comprobar(n.en_liana(), "se agarra de la liana de la zanja " + _donde())
	await _foto("zanja")
	var cruzo := false
	for k in 400:                             # hamacarse y soltarse para adelante
		var l := n._liana.liana as Liana if n.en_liana() else null
		if l == null:
			break
		if l.angulo < -0.16 and l.vel_ang < 0.0:
			Gestos.solto_liana_dir = 1.0
			await _soltar_dedo()
			break
		if l.vel_ang > 0.0 and absf(l.angulo) > 0.05:
			Input.action_release("derecha")
			Input.action_press("izquierda")
		else:
			Input.action_release("izquierda")
			Input.action_press("derecha")
		await _cuadros(1)
	Input.action_release("izquierda")
	Input.action_press("derecha")
	await _cuadros(70)
	Input.action_release("derecha")
	cruzo = n.activo and mio(n.global_position.x) > 7722.0
	comprobar(cruzo, "cruza la zanja " + _donde())


## Corre sin frenar hasta x, saltando en los lugares pedidos (no espera al final).
func _corre_con_salto(x: float, saltos: Array) -> bool:
	Input.action_press("derecha")
	var faltan := saltos.duplicate()
	for k in 2400:
		await _cuadros(1)
		if not n.activo or mio(n.global_position.x) >= x:
			break
		if not faltan.is_empty() and mio(n.global_position.x) >= float(faltan[0]):
			faltan.pop_front()
			await _saltar()
	Input.action_release("derecha")
	return n.activo and mio(n.global_position.x) >= x


## Hace ruido, lo oyen, sube al árbol de al lado, esperan abajo y al final se van.
func _pecaries() -> void:
	_con(["manada"])
	await _poner(7900, dy - 2640)
	await _cuadros(20)
	Input.action_press("derecha")
	var m: Manada
	for k in 400:                         # corre hasta que gruñen; medio segundo después se da vuelta
		await _cuadros(1)
		m = _nodo(Manada)
		if m and m._alarma >= 0.0:
			break
	await _cuadros(30)
	Input.action_release("derecha")
	comprobar(m != null and m._alarma >= 0.0, "los pecaríes lo oyen " + _donde())
	Input.action_press("izquierda")
	while mio(n.global_position.x) > 8100.0 and n.activo:
		await _cuadros(1)
	Input.action_release("izquierda")
	await _cuadros(4)
	comprobar(await _colgarse_y_subir() and n.en_rama, "sube al árbol a tiempo " + _donde())
	var t := 0
	var lejos := 0.0
	var visto := 0                            # desde el árbol se los ve irse saltando el barranco: nadie se borra a la vista
	while is_instance_valid(m) and not m.ida and n.activo and t < 2700:
		var antes := {}
		for p in m.miembros:
			antes[p.get_instance_id()] = p.global_position.x
		await _cuadros(1)
		t += 1
		for p in m.miembros:
			lejos = maxf(lejos, mio(p.global_position.x))
			antes.erase(p.get_instance_id())
		visto += antes.values().filter(m._se_ve).size()
	comprobar(visto == 0 and lejos > 9900.0, "saltan el barranco y ninguno desaparece a la vista (llegan a x %d)" % lejos)
	comprobar(n.activo and m.ida, "esperan abajo y se van a los %.1f s" % (t / 60.0))


func _barrancos() -> void:
	_con(["yvy_pora", "rio_hondo"])
	await _poner(9130, dy - 2660)
	await _cuadros(20)
	comprobar(await _corre_con_salto(12100, [9682, 10382, 11082, 11782]), "cruza los cuatro barrancos con el Yvy Póra detrás " + _donde())
	var bicho: YvyPersecucion = null
	for c in j.get_children():
		if c is YvyPersecucion:
			bicho = c
	var cerca := INF
	Input.action_press("derecha")
	while n.activo and mio(n.global_position.x) < 13270.0:
		await _cuadros(1)
		for b in bicho._bichos:
			if b.estado == YvyPora.Estado.CORRE:
				cerca = minf(cerca, absf(b.position.x - n.global_position.x))
	comprobar(n.activo and cerca < 230.0, "llega al agua; el Yvy Póra quedó a %d px" % cerca)
	await _saltar()
	await _cuadros(60)
	Input.action_release("derecha")
	comprobar(n.activo and n.nado.activo, "se tira y nada " + _donde())


func _rio() -> void:
	_con(["rio_hondo"])
	await _poner(13200, dy - 2640)
	await _cuadros(20)
	await _corre_con_salto(13420, [13300])
	Input.action_press("derecha")
	var t := 0
	var pir := INF
	while n.activo and t < 1300 and not (n.is_on_floor() and mio(n.global_position.x) > 15850.0 and not n.nado.activo):
		await _cuadros(1)
		t += 1
		if t % 200 == 0:
			await _foto("rio_%d" % t)
		var r: RioHondo = _nodo(RioHondo)
		for f in r._piranas._peces:
			pir = minf(pir, f.a.position.distance_to(n.nado.cuerpo()))
	Input.action_release("derecha")
	await _cuadros(30)
	comprobar(n.activo and not n.nado.activo and mio(n.global_position.x) > 15850.0, "cruza a nado en %.1f s, la piraña más cerca a %d px %s" % [t / 60.0, pir, _donde()])


## El que se queda flotando o se va al fondo, muere.
func _fondo() -> void:
	_con(["rio_hondo"])
	await _poner(13200, dy - 2640)
	await _cuadros(20)
	await _corre_con_salto(13420, [13300])
	Input.action_press("bajar")
	var t := 0
	while n.activo and t < 500:
		await _cuadros(1)
		t += 1
	Input.action_release("bajar")
	comprobar(not n.activo, "el fondo lo ahoga a los %.1f s" % (t / 60.0))
	await _cuadros(170)
	await _poner(13200, dy - 2640)
	await _cuadros(20)
	await _corre_con_salto(13420, [13300])
	t = 0
	while n.activo and t < 2400:
		await _cuadros(1)
		t += 1
	comprobar(not n.activo, "quieto en el agua, las pirañas lo alcanzan a los %.1f s" % (t / 60.0))


func _deslizada() -> void:
	_con(["estacas"])
	await _poner(16450, dy - 2640)
	await _cuadros(20)
	var montones := [16560 + 1230, 16560 + 1830, 16560 + 2330, 16560 + 2850]
	Input.action_press("derecha")
	await _cuadros(40)
	Input.action_release("derecha")
	var t := 0
	var i := 0
	while n.activo and t < 900 and mio(n.global_position.x) < 19840.0:
		await _cuadros(1)
		t += 1
		if i < montones.size() and mio(n.global_position.x) > montones[i] - 105.0:
			i += 1
			await _saltar()
			t += 4
	comprobar(n.activo and i == 4, "se desliza %.1f s y salta los 4 montones %s" % [t / 60.0, _donde()])
	await _cuadros(100)
	await _ir(20135)
	n.agarrar_entorno()
	await _cuadros(20)
	Input.action_press("saltar")
	for k in 700:
		await _cuadros(1)
		if n.global_position.y - dy < -1790.0 and n.is_on_floor():
			break
	Input.action_release("saltar")
	await _cuadros(30)
	comprobar(n.activo and n.global_position.y - dy < -1770.0, "sube por la liana a la meseta " + _donde())
	await _poner(16450, dy - 2640)
	Input.action_press("derecha")
	await _cuadros(40)
	Input.action_release("derecha")
	t = 0
	while n.activo and t < 600:
		await _cuadros(1)
		t += 1
	comprobar(not n.activo and absf(mio(n.global_position.x) - montones[0]) < 80.0, "el que no salta se clava en el primero " + _donde())


func _kurupi() -> void:                   # la escena y la corrida entera; si se frena lo agarran y vuelve a arrancar
	_con(["kurupi_persigue", "yacare"])
	await _poner(20700, dy - 1840)
	j.punto_control = n.global_position
	Input.action_press("derecha")
	var t := 0
	while t < 1700 and n.activo and (_nodo(PersecucionKurupi) == null or _nodo(PersecucionKurupi)._fase != "corre"):
		await _cuadros(1)
		t += 1
	comprobar(n.activo and t < 1700, "la escena termina y vuelve el control a los %.1f s %s" % [t / 60.0, _donde()])
	await _correr_a(23300.0)
	Input.action_release("derecha")           # se frena: lo alcanzan
	t = 0
	while n.activo and t < 400:
		await _cuadros(1)
		t += 1
	comprobar(not n.activo, "si se frena, lo agarran %s" % _donde())
	while not n.activo and t < 1200:
		await _cuadros(1)
		t += 1
	Input.action_press("derecha")
	await _cuadros(60)
	await _correr_a(33310.0 - 1950.0)
	Input.action_release("derecha")


## Corre y salta en cada borde, con los de atrás pisándole los talones.
func _correr_a(hasta: float) -> void:
	var k: PersecucionKurupi = _nodo(PersecucionKurupi)
	var cerca := INF
	var t := 0
	var saltos := 0
	while n.activo and t < 2400 and mio(n.global_position.x) < hasta:
		await _cuadros(1)
		t += 1
		if n.is_on_floor() and _borde(n.global_position.x + 24.0):
			saltos += 1
			await _saltar()
		for c in k.todos():
			if c.visible:
				cerca = minf(cerca, n.global_position.x - c.position.x)
	comprobar(n.activo and mio(n.global_position.x) >= hasta, "corre %.1f s y salta %d barrancos; el más cerca llegó a %d px %s" % [t / 60.0, saltos, cerca, _donde()])


func _borde(x: float) -> bool:
	var y: float = j.escena.terreno.altura_en(x, n.global_position.y - 60.0)
	return is_nan(y) or y > n.global_position.y + 160.0


func _laguna() -> void:                   # lo último de la corrida, Mbói Tu'ĩ y el cruce al mundo 5
	_con(["kurupi_persigue", "yacare"])
	await _poner(20620, dy - 1840)
	await _cuadros(2)
	var k: PersecucionKurupi = _nodo(PersecucionKurupi)
	k._vista = true                       # como si ya hubiera visto la escena
	await _poner(33310.0 - 1300.0, dy - 1660)
	Input.action_press("derecha")
	var t := 0
	var huyeron := false
	var cruzo := false
	while t < 4400 and not (cruzo and not n.congelado):
		await _cuadros(1)
		t += 1
		huyeron = huyeron or (k._fase == "laguna" and k._jaguares.all(func(g): return not g.visible) and not k.kurupi().visible)
		cruzo = cruzo or mio(n.global_position.x) > 37700.0
	Input.action_release("derecha")
	comprobar(huyeron, "los jaguares y Kurupí se van")
	comprobar(n.activo and cruzo and not n.trepando and n.is_on_floor(), "cruza sobre Mbói Tu'ĩ y vuelve el control a los %.1f s %s" % [t / 60.0, _donde()])
	await _cuadros(420)
	comprobar(get_nodes_in_group("yacares").is_empty() and n.brillo < 0.05 and not is_instance_valid(j.camara._quien), "no queda nadie, se apagó el brillo y la cámara lo sigue (yacarés %d, brillo %.2f)" % [get_nodes_in_group("yacares").size(), n.brillo])
	await _ir(38600.0 + 300.0)
	comprobar(n.activo and mio(n.global_position.x) > 38600.0, "entra caminando al mundo 5 %s" % _donde())
