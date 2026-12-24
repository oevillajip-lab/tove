extends "res://herramientas/probar_mundo5b.gd"
## Mundo 5, parte 5: la grieta. --solo=medir mide la bajada con el niño real y guarda los tiempos en grieta.json.

const DATOS := "res://escenas/mundo_05/grieta.json"

var g: Grieta
var tr: Array
var salidas: Array = []


func _grieta(x: float, y := INF) -> void:
	if is_instance_valid(g):
		g.free()
	_con5(["grieta"])
	await _poner(x, (j.escena.terreno.altura_en(x0 + x, dy + 500) if y == INF else y + dy) - 12.0)
	await _cuadros(20)
	g = _nodo(Grieta)
	tr = g._datos["tramos"]


## Baja corriendo: cambia de lado "tarda" cuadros después de tocar cada descanso. Anota cuándo pasa cada punta.
func _zigzag(desde: int, hasta: int, tarda: int) -> bool:
	var reloj := 0
	var i := desde
	var dir := signf(tr[i][1] - tr[i][0])
	salidas.resize(tr.size())
	Input.action_press("derecha" if dir > 0 else "izquierda")
	var toca := -1
	var cambia := 0
	var quieto := 0
	for k in 60 * 100:
		await _cuadros(1)
		reloj += 1
		quieto += 1
		if quieto > 180:
			print("trabado en ", i, " ", _donde())
			break
		if not n.activo:
			break
		var x := mio(n.global_position.x)
		if is_nan(salidas[i] if salidas[i] != null else NAN) and (x - tr[i][1]) * dir > 0.0:
			salidas[i] = reloj / 60.0
		if n.is_on_floor():
			var e: int = g.bajada._escalon()
			if e > i:
				if e != i + 1:
					print("salteó del ", i, " al ", e)
				i = e
				quieto = 0
				if i >= hasta:
					break
				var d := signf(tr[i][1] - tr[i][0])
				if d != dir:
					dir = d
					cambia = tarda + 1
		if cambia > 0:
			cambia -= 1
			if cambia == 0:
				Input.action_release("derecha")
				Input.action_release("izquierda")
				Input.action_press("derecha" if dir > 0 else "izquierda")
	return n.activo and i >= hasta


func _soltar_teclas() -> void:
	Input.action_release("derecha")
	Input.action_release("izquierda")


func _medir() -> void:
	await _grieta(tr_medio(0)[0], tr_medio(0)[1])
	g.bajada.tiempos = []
	comprobar(await _zigzag(0, tr.size() - 1, 7), "baja hasta el fondo " + _donde())
	_soltar_teclas()
	if errores > 0:
		return
	salidas[tr.size() - 1] = salidas[tr.size() - 2] + 1.0
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATOS))
	d["tiempos"] = salidas.map(func(s): return snappedf(s, 0.001))
	var f := FileAccess.open(DATOS, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "\t", false))
	print("bajada en %.1f s" % salidas[tr.size() - 2])


func tr_medio(i: int) -> Array:
	if tr.is_empty():
		tr = JSON.parse_string(FileAccess.get_file_as_string(DATOS))["tramos"]
	return [(tr[i][0] + tr[i][1]) / 2.0, tr[i][2]]


## Un pedazo de la bajada, desde un descanso donde se guarda, con la piedra atrás.
func _pedazo(desde: int, hasta: int, tarda: int, pasa := true) -> void:
	var m := tr_medio(desde)
	await _grieta(m[0], m[1])
	var ok := await _zigzag(desde, hasta, tarda)
	var ventaja: float = g.bajada.paso(hasta - 1) - g.bajada._reloj + BajadaGrieta.CAE
	if not ok:
		_soltar_teclas()
		await _cuadros(170)
	comprobar(ok == pasa, "del %d al %d cambiando %d cuadros tarde: %s (la piedra venía a %.2f s) " % [desde, hasta, tarda, "llega" if ok else "lo aplasta", ventaja] + _donde())
	_soltar_teclas()


func _bajar_1() -> void:                     # con reflejos justos y con reflejos de persona
	await _pedazo(6, 19, 7)
	await _pedazo(6, 19, 14)


func _bajar_2() -> void:
	await _pedazo(18, 32, 7)
	await _pedazo(18, 32, 14)


func _bajar_3() -> void:
	await _pedazo(31, 44, 7)
	await _pedazo(31, 44, 14)


func _bajar_4() -> void:
	await _pedazo(43, 53, 14)
	await _pedazo(43, 53, 7)
	await _abajo()


func _lento() -> void:
	await _pedazo(31, 44, 30, false)
	await _cuadros(30)
	for k in 200:
		await _cuadros(1)
		if n.activo:
			break
	await _cuadros(5)
	comprobar(n.activo and g.bajada._escalon() == 31, "reaparece en el descanso " + _donde())


## Tocó el fondo: sale, la piedra cae atrás; tiembla otra vez, rueda, liana, y la piedra es el paso.
func _abajo() -> void:
	Input.action_press("derecha")
	await _cuadros(110)
	comprobar(n.activo and g.final.estado == PiedraFinal.Estado.QUIETA, "zafa de la piedra que cae " + _donde())
	await _final()


func _final() -> void:
	if g == null:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATOS))
		await _grieta(d["fondo_x"] + 640, d["fondo_y"] + 20)
	var borde := float(g._datos["borde_x"])
	Input.action_press("derecha")
	for k in 600:
		await _cuadros(1)
		if mio(n.global_position.x) > borde - 18.0 or not n.activo:
			break
	print("llega al borde ", _donde(), " la piedra a ", n.global_position.x - g.bajada.roca.position.x, " ", g.final._t)
	await _deslizar(Vector2(0, -120))
	var seg := 0
	for k in 300:
		await _cuadros(1)
		seg += 1
		if g.final.estado == PiedraFinal.Estado.TRABADA or not n.activo:
			break
	comprobar(n.activo and n.en_liana(), "se cuelga, sube y la piedra pasa por abajo " + _donde())
	await _cuadros(60)
	await _soltar_al_otro_lado()
	for k in 90:
		await _cuadros(1)
		if n.is_on_floor():
			break
	comprobar(n.activo and n.is_on_floor(), "se suelta sobre la piedra trabada " + _donde())
	for k in 3:                          # si el primer salto no agarró el borde, prueba otra vez
		if await _trepar_ya():
			break
		if mio(n.global_position.x) > float(g._datos["otro_x"]) or not n.activo:
			break
		print("   otro salto ", _donde())
	await _ir(float(g._datos["otro_x"]) + 100.0)
	comprobar(n.activo and mio(n.global_position.x) > float(g._datos["otro_x"]) + 60.0, "pasa al otro lado " + _donde())
	_soltar_teclas()


func _frente() -> void:
	await _grieta(47200)
	comprobar(await _ir(48060), "pasa los charcos " + _donde())
	for k in 200:
		await _cuadros(1)
		if g.fase == "frente":
			break
	comprobar(g.fase == "frente", "los Ao Ao vienen de frente")
	Input.action_release("derecha")
	Input.action_press("izquierda")
	for k in 900:
		await _cuadros(1)
		if absf(mio(n.global_position.x) - 46005.0) < 4.0 and n.is_on_floor():
			await _saltar()
		if g.fase == "sismo" or not n.activo:
			break
	comprobar(n.activo and g.fase == "sismo", "vuelve corriendo hasta que tiembla " + _donde())
	for k in 500:
		await _cuadros(1)
		if g.fase == "vuelven":
			break
	print("   el primero, al volver el control, a ", int(g.manada.por_cercania(n.global_position.x)[0].position.x - n.global_position.x))
	comprobar(g.abierta and not n.congelado, "se abre la grieta y vuelve el control " + _donde())
	await _cuadros(24)                       # lo que tarda en entender
	Input.action_press("izquierda")
	for k in 200:
		await _cuadros(1)
		if g.bajada._en >= 0 or not n.activo:
			break
	comprobar(n.activo and g.fase == "baja", "salta adentro antes de que lleguen " + _donde())
	_soltar_teclas()
	comprobar(await _zigzag(g.bajada._en, 18, 9), "baja hasta el segundo descanso con la piedra atrás " + _donde())
	_soltar_teclas()


func _revive() -> void:
	n.morir()
	for k in 300:
		await _cuadros(1)
		if n.activo:
			break
	await _cuadros(60)


## Corre de los Ao Ao hasta que se parte la tierra (fase "vuelven").
func _hasta_que_se_abre() -> void:
	await _ir(48060)
	Input.action_release("derecha")
	Input.action_press("izquierda")
	for k in 1400:
		await _cuadros(1)
		if absf(mio(n.global_position.x) - 46005.0) < 4.0 and n.is_on_floor() and g.fase == "frente":
			await _saltar()
		if g.fase == "vuelven" or not n.activo:
			break
	Input.action_release("izquierda")


## Un solo tramo: muriendo antes de tirarse vuelve a antes del cerco, con la tierra entera; adentro, al borde y sin Ao Ao.
func _un_tramo() -> void:
	await _grieta(47200)
	j.punto_control = Vector2(x0 + 44280, dy + 1080)
	await _hasta_que_se_abre()
	comprobar(g.fase == "vuelven" and g.abierta and mio(j.punto_control.x) == 44280.0, "se abre y no se guardó nada " + _donde())
	await _revive()
	comprobar(mio(n.global_position.x) < 44400.0 and not g.abierta and g.fase == "espera", "vuelve a antes del cerco, con la tierra entera " + _donde())
	comprobar(await _ir(45800), "pasa por encima de donde estaba la grieta " + _donde())
	await _poner(47200, j.escena.terreno.altura_en(x0 + 47200, dy + 500) - 12.0)
	await _hasta_que_se_abre()
	Input.action_press("izquierda")
	for k in 300:
		await _cuadros(1)
		if g.fase == "baja" or not n.activo:
			break
	_soltar_teclas()
	comprobar(n.activo and g.fase == "baja", "se tira de nuevo " + _donde())
	await _revive()
	await _cuadros(200)
	comprobar(n.activo and absf(n.global_position.x - g._boca.y) < 120.0 and n.is_on_floor() and g.manada.visibles().is_empty(), "aparece en el borde, sin Ao Ao " + _donde())
	Input.action_press("izquierda")
	for k in 200:
		await _cuadros(1)
		if g.fase == "baja" and g.bajada._en >= 0 or not n.activo:
			break
	_soltar_teclas()
	comprobar(n.activo and g.fase == "baja", "vuelve a bajar " + _donde())
	comprobar(await _zigzag(g.bajada._en, 18, 9), "y sigue " + _donde())


## Del medio para abajo no se guarda hasta pasar la piedra: muriendo en el fondo se vuelve al medio y se baja otra vez.
func _al_medio() -> void:
	var m := tr_medio(31)
	await _grieta(m[0], m[1])
	await _cuadros(30)
	comprobar(j.punto_control.distance_to(Vector2(x0 + m[0], dy + m[1])) < 120.0, "en el medio se guarda " + str(j.punto_control - Vector2(x0, dy)))
	for paso in ["quieta", "trabada"]:
		await _poner(float(g._datos["fondo_x"]) + 700.0, float(g._datos["fondo_y"]) + dy + 10.0)
		if paso == "quieta":
			g.final.reponer(g.bajada.roca)
		else:
			g.final.trabada(g.bajada.roca)
		await _cuadros(20)
		await _revive()
		comprobar(n.activo and g.bajada._escalon() == 31 and g.final.estado == PiedraFinal.Estado.NADA and not g.bajada.roca.visible, "con la piedra %s vuelve al medio " % paso + _donde())
		comprobar(await _zigzag(31, 40, 10), "y baja de nuevo con la piedra atrás " + _donde())
		_soltar_teclas()


## Están plantados: si no se los provoca no vienen ni pasa nada, y se puede volver. Acercándose, rugen y salen.
func _provocar() -> void:
	await _grieta(46700)
	var a := g.manada.todos[0]
	var lugar := a.position.x
	comprobar(a.visible and Vista.fuera(g, a.position.x, 172.0), "ya están ahí antes de verse")
	await _ir(47800)
	comprobar(not Vista.fuera(g, a.position.x, -100.0), "avanzando se los ve " + _donde())
	for k in 900:
		await _cuadros(1)
	comprobar(n.activo and g.fase == "espera" and absf(a.position.x - lugar) < 80.0, "quince segundos mirándose: no vienen")
	Input.action_press("izquierda")
	for k in 900:
		await _cuadros(1)
		if absf(mio(n.global_position.x) - 46005.0) < 4.0 and n.is_on_floor():
			await _saltar()
		if mio(n.global_position.x) < 45100.0 or not n.activo:
			break
	_soltar_teclas()
	comprobar(n.activo and g.fase == "espera" and not g.abierta, "se vuelve y la tierra no se abre " + _donde())
	await _poner(47800, j.escena.terreno.altura_en(x0 + 47800, dy + 500) - 12.0)
	await _ir(48060)
	comprobar(g.fase == "ruge" or g.fase == "frente", "acercándose, rugen y salen")
	await _cuadros(400)
	comprobar(not n.activo or g.fase == "espera", "si se queda, lo agarran " + _donde())


## Los del principio: donde lo dejaron de seguir, si vuelve están ahí otra vez.
func _del_otro_lado() -> void:
	_con5(["ao_ao_persigue"])
	await _poner(30900, j.escena.terreno.altura_en(x0 + 30900, dy + 500) - 12.0)
	await _cuadros(20)
	var p: PersecucionAoAo = _nodo(PersecucionAoAo)
	comprobar(p.fase == "vigilan" and p.manada.visibles().size() == 6, "lo esperan del otro lado del barranco")
	await _poner(27950, j.escena.terreno.altura_en(x0 + 27950, dy + 300) - 12.0)
	await _cuadros(300)
	comprobar(n.activo and p.fase == "vigilan", "de este lado no le hacen nada " + _donde())
	await _poner(27560, j.escena.terreno.altura_en(x0 + 27560, dy + 500) - 12.0)
	for k in 200:
		await _cuadros(1)
		if not n.activo:
			break
	comprobar(not n.activo, "si cruza, lo agarran " + _donde())


## Y tardando en reaccionar: s quieto (o avanzando un poco más) antes de girar.
func _tarda() -> void:
	for cuadros in [30, 55]:
		await _grieta(47600)
		await _ir(48060)
		if cuadros == 30:
			Input.action_press("derecha")
		await _cuadros(cuadros)
		Input.action_release("derecha")
		Input.action_press("izquierda")
		var menos := INF
		for k in 1000:
			await _cuadros(1)
			menos = minf(menos, g.manada.por_cercania(n.global_position.x)[0].position.x - n.global_position.x)
			if absf(mio(n.global_position.x) - 46005.0) < 4.0 and n.is_on_floor() and g.fase == "frente":
				await _saltar()
			if g.fase == "sismo" or not n.activo:
				break
		_soltar_teclas()
		comprobar(n.activo and g.fase == "sismo", "girando %d cuadros tarde llega igual; el más cercano estuvo a %d " % [cuadros, menos] + _donde())
