extends SceneTree
## Paso C6 a C8 del mundo 3: pecaríes, harpía y pendiente.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_c6.gd -- --captura=prueba --mundo=3 --x=5200 --y=400
var errores := 0
var j: Juego
var n: Nino
var x0 := 0.0


func _initialize() -> void:
	call_deferred("_probar")


func comprobar(ok: bool, mensaje: String) -> void:
	print("ok     " if ok else "FALLA  ", mensaje)
	if not ok:
		errores += 1


func _soltar() -> void:
	for a in ["derecha", "izquierda", "sigilo", "saltar", "bajar", "agarrar"]:
		Input.action_release(a)


func _poner(x: float, y: float) -> void:
	_soltar()
	n.reaparecer(Vector2(x0 + x, y))


func _cuadros(k: int) -> void:
	for i in k:
		await physics_frame


## La manada de siempre, recién puesta (cada prueba empieza con ella comiendo).
func _manada() -> Manada:
	for m in j.manadas:
		m.queue_free()
	j.manadas.clear()
	var cfg: Dictionary
	for e in j.escena.datos["eventos"]:
		if e.get("tipo") == "manada" and e.get("ya_estan", false):
			cfg = e
	var m := Manada.new()
	j.add_child(m)
	m.iniciar(cfg, n, j.escena.terreno, null)
	j.registrar_manada(m)
	return m


func _probar() -> void:
	j = Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	n = j.nino
	x0 = j.escena.inicios[2]
	await _cuadros(15)
	j.eventos.pendientes.clear()
	await _pecaries_desde_abajo()
	await _pecaries_se_van()
	await _pecaries_persiguen()
	await _harpia()
	await _pendiente()
	await _tramo_entero()
	print("errores: ", errores)
	quit(errores)


func _pecaries_desde_abajo() -> void:
	_poner(4900, 540)
	var m := _manada()
	Input.action_press("derecha")
	var peor := 0.0
	for k in 240:
		await physics_frame
		for p in m.miembros:
			peor = maxf(peor, absf(p.global_position.y - 145.0))
	comprobar(m._alarma < 0.0 and m.miembros.size() == 6 and peor < 40.0, "Corriendo al pie del paredón siguen comiendo arriba (desvío %d px)" % peor)


func _pecaries_se_van() -> void:
	_poner(5440, 100)
	var m := _manada()
	var salto := 0.0
	var vuelta := 0
	var cerca := INF
	var antes := {}
	var se_fueron := -1
	for k in 900:
		await physics_frame
		if m._huyen and se_fueron < 0:
			se_fueron = k
			Input.action_press("derecha")   # el niño los sigue enseguida
		for p in m.miembros:
			if antes.has(p):
				var d: Vector2 = p.global_position - antes[p]
				salto = maxf(salto, d.length())
				if m._huyen and d.x < -0.5 and not p.es_cria():   # la cría sí vuelve un paso hacia su madre
					vuelta += 1
			antes[p] = p.global_position
			if se_fueron >= 0 and k > se_fueron + 60:
				cerca = minf(cerca, absf(p.global_position.x - n.global_position.x))
		if m.miembros.is_empty():
			break
	comprobar(se_fueron > 170 and se_fueron < 330, "Se van a los 3-5 s de verlos (%.1f s)" % (se_fueron / 60.0))
	comprobar(salto < 25.0 and vuelta == 0, "Bajan seguido, sin saltos raros (paso máximo %.1f px, retrocesos %d)" % [salto, vuelta])
	comprobar(m.miembros.is_empty() and cerca > 150.0 and n.activo, "Salen de cuadro delante del niño (lo más cerca: %d px)" % cerca)


func _pecaries_persiguen() -> void:
	_poner(5440, 100)
	var m := _manada()
	await _cuadros(30)
	Input.action_press("derecha")
	await _cuadros(45)
	comprobar(m._alarma >= 0.0, "Corriendo hacia ellos, lo oyen")
	_soltar()
	_poner(5300, 540)
	var piso := 0.0   # solo cuenta el lado del paredón: por la pendiente sí se van
	for k in 420:
		await physics_frame
		for p in m.miembros:
			if p.global_position.x < x0 + 6400:
				piso = maxf(piso, p.global_position.y)
	comprobar(piso < 200.0 and n.activo, "Con el niño abajo no se tiran del paredón (y máxima %d)" % piso)
	comprobar(m._alarma < 0.0, "Y se calman")
	for p in m.miembros:
		p.queue_free()
	m.miembros.clear()


func _harpia() -> void:
	var h: Harpia
	for a in j.get_children():
		if a is Harpia and h == null:
			h = a
	comprobar(h._ramas.size() >= 2, "La harpía tiene sus dos árboles")
	h._indice = h._ramas.size() - 1
	h._posar()
	_poner(4560, 540)
	Input.action_press("sigilo")
	Input.action_press("derecha")
	await _cuadros(330)
	comprobar(n.activo and h._fase == Harpia.Fase.POSADA or n.position.x > x0 + 5060, "En sigilo se pasa")
	Input.action_release("sigilo")
	var empujon := false
	for k in 240:
		await physics_frame
		empujon = empujon or n.guion != 0.0
	comprobar(n.position.x > x0 + 5340 and not empujon, "Al soltar el sigilo junto al paredón no ataca (x %d)" % (n.position.x - x0))
	comprobar(h._indice == 0 and h._fase == Harpia.Fase.POSADA, "Vuelve al árbol lejano")


func _pendiente() -> void:
	for modo in ["derecha", "sigilo"]:
		_poner(6440, 100)
		await _cuadros(20)
		Input.action_press("derecha")
		if modo == "sigilo":
			Input.action_press("sigilo")
		var resbalo := 0
		for k in 360:
			await physics_frame
			resbalo += int(n._empinado.resbalando)
			if n.global_position.x > x0 + 7450:
				break
		comprobar(n.activo and n.global_position.x > x0 + 7400 and n.global_position.y < 850.0 and resbalo > 90,
			"Pendiente (%s): resbala %.1f s y llega vivo abajo (x %d, y %d)" % [modo, resbalo / 60.0, n.global_position.x - x0, n.global_position.y])
	_soltar()
	await _cuadros(30)
	Input.action_press("derecha")
	await _cuadros(240)
	comprobar(n.activo and n.global_position.x > x0 + 7900, "Sale del charco (x %d)" % (n.global_position.x - x0))


## De corrido, como lo juega Oscar: sigilo bajo la harpía, liana, esperar a los pecaríes, resbalar y salir del charco.
func _tramo_entero() -> void:
	_poner(4560, 540)
	var m := _manada()
	Input.action_press("sigilo")
	Input.action_press("derecha")
	await _cuadros(330)
	Input.action_release("sigilo")
	await _cuadros(90)
	_soltar()
	await _cuadros(10)
	Input.action_press("saltar")   # un salto al pie de la pared no los espanta
	await _cuadros(2)
	Input.action_release("saltar")
	await _cuadros(60)
	comprobar(m._se_van == INF, "Saltando al pie de la pared siguen comiendo")
	comprobar(n.agarrar_entorno(), "Doble toque: se agarra de la liana (x %d)" % (n.global_position.x - x0))
	Input.action_press("saltar")
	var k := 0
	while n.trepando and k < 1200:
		await physics_frame
		k += 1
	_soltar()
	comprobar(n.global_position.x > x0 + 5400 and n.global_position.y < 160.0, "Sube y pasa el borde en %.1f s (x %d, y %d)" % [k / 60.0, n.global_position.x - x0, n.global_position.y])
	k = 0
	while not m._huyen and k < 600:
		await physics_frame
		k += 1
	comprobar(m._huyen and n.activo, "Esperando quieto, los pecaríes se van (%.1f s)" % (k / 60.0))
	Input.action_press("derecha")
	await _cuadros(660)
	comprobar(n.activo and n.global_position.x > x0 + 8000, "Llega al otro lado del charco (x %d, y %d)" % [n.global_position.x - x0, n.global_position.y])
	_soltar()
