extends "res://herramientas/probar_mundo5.gd"
## Nada aparece ni desaparece a la vista en los planos del fondo: corre por cada mundo y mira a cada animal en el primer y en el
## último cuadro en que existe. Tiene que estar fuera de la pantalla (con todo su cuerpo) las dos veces.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_fondo.gd -- --captura=prueba --solo=mundo_1

const CUERPO := 40.0           # px: medio cuerpo de un animal del fondo
var _vivos := {}               # animado: [nombre, última x respecto del borde]


## Cuánto le falta para salir (negativo: afuera).
func _adentro(a: Node2D) -> float:
	var cam := root.get_camera_2d()
	return Vista.medio(a) - absf(a.global_position.x - cam.get_screen_center_position().x)


func _mirar(vistos: Dictionary) -> void:
	var fondo := j.escena.fondo_vivo
	var ahora := {}
	var nodos: Array = []
	for p in fondo.planos + [fondo.base()]:
		nodos.append_array(p.find_children("*", "Animado", true, false))
	for a: Animado in nodos:
		if a.get_parent() is YvyLejano:     # es una mata que se levanta: la mata siempre está
			continue
		ahora[a] = true
		var x := _adentro(a)
		var cual: String = str(a.sprite_frames.resource_name) if a.sprite_frames.resource_name else a.get_parent().get_script().get_global_name()
		if a.get_parent() is FaunaFondo:
			cual = a.get_parent()._tipo
		if not _vivos.has(a):
			vistos[cual] = vistos.get(cual, 0) + 1
			if x > -CUERPO:
				comprobar(false, "%s aparece a la vista, a %d px del borde %s" % [cual, x, _donde()])
		_vivos[a] = [cual, x]
	for a in _vivos.keys():
		if not ahora.has(a):
			if _vivos[a][1] > -CUERPO:
				comprobar(false, "%s desaparece a la vista, a %d px del borde %s" % [_vivos[a][0], _vivos[a][1], _donde()])
			_vivos.erase(a)


## Pasea por el mundo entero a la velocidad del niño corriendo, con paradas y vueltas atrás.
func _pasear(i: int, desde := 300.0) -> void:
	var a: float = j.escena.inicios[i - 1] + desde
	var b: float = j.escena.inicios[i] if i < j.escena.inicios.size() else j.escena.largo
	x0 = j.escena.inicios[i - 1]
	dy = 0.0
	j.eventos.pendientes = _todos.filter(func(e): return e["disparo_x"] > a + 200.0 and (e["tipo"] == "caza" or e["tipo"] == "animal" and e.get("capa", "") == "lejos"))
	n.set_physics_process(false)
	n.congelado = false
	var vistos := {}
	var x := a
	n.global_position.x = a
	await _cuadros(200)                  # que llegue la cámara; lo que ya estaba no cuenta
	_mirar({})
	errores = 0
	j.escena.fondo_vivo.set_process(true)
	j.eventos.pendientes = j.eventos.pendientes.filter(func(e): return e["tipo"] != "caza" or i == 1)
	var k := 0
	while x < minf(b, a + 26000.0) - 1500.0:
		k += 1
		var fase := k % 1500
		x += (330.0 if fase < 900 else 0.0 if fase < 1200 else -300.0) / 60.0 * 1.0
		var y := j.escena.terreno.altura_en(x, -3000.0)
		n.global_position = Vector2(x, (y if not is_nan(y) else n.global_position.y) - 40.0)
		await _cuadros(1)
		_mirar(vistos)
		j.escena.fondo_vivo._espera = minf(j.escena.fondo_vivo._espera, 0.5)      # sin las pausas largas
		if k > 3300:
			break
	comprobar(vistos.size() >= 2, "pasaron " + str(vistos) + " " + _donde())


func _mundo_1() -> void: await _pasear(1)
func _mundo_1b() -> void: await _pasear(1, 13000.0)
func _mundo_2() -> void: await _pasear(2)
func _mundo_2b() -> void: await _pasear(2, 16000.0)
func _mundo_3() -> void: await _pasear(3)
func _mundo_4() -> void: await _pasear(4)


## La huida de los ka'i con el niño pegado atrás: recorrido entero, sin saltos de lugar ni giros de golpe, y se borran afuera.
func _huida() -> void:
	x0 = j.escena.inicios[2]
	dy = 0.0
	j.eventos.pendientes = []
	n.set_physics_process(false)
	n.global_position = Vector2(x0 + 15700.0, 700.0)
	await _cuadros(200)
	var k: Kai = null
	for c in j.find_children("*", "Kai", true, false):
		k = c
	comprobar(k != null, "están los ka'i")
	var todos: Array = k._monos + k._carayas
	for t in 3:
		k.golpeado(k._monos[0].position)
	var antes := {}
	var hizo := {}
	var golpes := 0
	var cuadro := 0
	while cuadro < 2400 and todos.any(func(a): return is_instance_valid(a)):
		cuadro += 1
		# el niño corre por arriba detrás de ellos y baja a la orilla
		n.global_position = Vector2(minf(n.global_position.x + 5.5, x0 + 17230.0), 140.0 if n.global_position.x < x0 + 17120.0 else 717.0)
		var fisica := Engine.get_physics_frames()
		await _cuadros(1)
		var pasos := maxi(1, Engine.get_physics_frames() - fisica)     # con ventana a veces entran dos en un cuadro
		for a in antes.keys():
			if not is_instance_valid(a):
				comprobar(antes[a][2] < -CUERPO, "uno se va fuera de la pantalla (%d px del borde, x %d)" % [antes[a][2], antes[a][0].x - x0])
				antes.erase(a)
		for a in todos:
			if not is_instance_valid(a):
				continue
			if antes.has(a) and (a.global_position.distance_to(antes[a][0]) > 34.0 * pasos or absf(a.rotation - antes[a][1]) > 0.2 * pasos):
				golpes += 1
				print("  de golpe en ", a.global_position - Vector2(x0, 0), " ", a.animation, " ", a.global_position - antes[a][0], " giro ", a.rotation - antes[a][1])
			antes[a] = [a.global_position, a.rotation, _adentro(a)]
			if a.rotation > 1.5 and a.global_position.y > 400.0:
				hizo["baja de cabeza"] = true
			if a.z_index < 0:
				hizo["nada"] = true
			if a.global_position.x > x0 + 19850.0:
				hizo["llega a la otra orilla"] = true
	comprobar(golpes == 0, "ningún salto de lugar ni giro de golpe (%d)" % golpes)
	comprobar(hizo.has("baja de cabeza") and hizo.has("nada"), "hacen todo el recorrido " + str(hizo))
	comprobar(not todos.any(func(a): return is_instance_valid(a)), "se fueron todos (%.1f s)" % (cuadro / 60.0))
