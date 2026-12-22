class_name Juego
extends Node2D
## Escena principal: arma el mundo, el niño, la cámara, los eventos, los efectos,
## el postproceso y los gestos. Cada parte vive en su propio script.

const MUNDOS := ["res://escenas/mundo_01/escena.json", "res://escenas/mundo_02/escena.json",
	"res://escenas/mundo_03/escena.json", "res://escenas/mundo_04/escena.json",
	"res://escenas/mundo_05/escena.json", "res://escenas/mundo_06/escena.json"]
const SHADER_POST := preload("res://shaders/postproceso.gdshader")

## Los mundos van de corrido, sin cortes: todos forman un solo recorrido (Recorrido).

var escena: Escena
var nino: Nino
var camara: Camara
var eventos: Eventos
var efectos: Efectos
var gestos: Gestos
var apertura: Apertura
var manadas: Array[Manada] = []
var jaguar: EventoJaguar
var ambiente: Ambiente
var post: ShaderMaterial
var objetos := ObjetosMundo.new()
var punto_control := Vector2.ZERO
var _oscuridad := 0.0
var _lavado := 0.0
var _capturado := false
var _volviendo := false       # ya está volviendo al último punto: no apilar otra vuelta
var _prueba := {}
var _desde_x := -INF


func _ready() -> void:
	_acciones()
	_prueba = Prueba.leer_argumentos()
	escena = Escena.new()
	add_child(escena)
	escena.cargar(MUNDOS)
	if _prueba.has("mundo") and _prueba.has("x"):   # pruebas: --mundo=2 --x=... es la x dentro de ese mundo
		var m := clampi(int(_prueba["mundo"]) - 1, 0, MUNDOS.size() - 1)
		_prueba["x"] = str(float(_prueba["x"]) + escena.inicios[m])
		_desde_x = escena.inicios[m]   # como en la web: los eventos de los mundos anteriores no corren
	if escena.prueba_inicio != null and not _prueba.has("x"):   # el punto de Prueba del editor
		_prueba["x"] = escena.prueba_inicio.x
		_prueba["y"] = escena.prueba_inicio.y - 100.0
		for x0 in escena.inicios:   # los eventos de los mundos anteriores no corren (si no, sus escenas cortan el control)
			if x0 <= escena.prueba_inicio.x: _desde_x = x0
	var ini: Array = escena.datos.get("inicio", [220, 880])
	var m_web := _mundo_de_la_pagina()
	if m_web > 1:   # tove-demo/v2/?mundo=3: arranca al principio de ese mundo (para probar)
		var x0: float = escena.inicios[m_web - 1] + 220.0
		ini = [x0, _lo_mas_alto_del_suelo(x0) - 20.0]   # los mundos que suben arrancan alto
		_desde_x = escena.inicios[m_web - 1]
	punto_control = Vector2(ini[0], ini[1])
	nino = Nino.new()
	nino.add_to_group("nino")
	nino.z_index = 6
	nino.position = Vector2(float(_prueba.get("x", ini[0])), float(_prueba.get("y", float(ini[1]) - 40.0)))
	add_child(nino)
	nino.murio.connect(_al_morir)
	add_child(Viento.new())
	ambiente = Ambiente.new()
	add_child(ambiente)
	ambiente.iniciar(escena)
	efectos = Efectos.new()
	efectos.add_to_group("efectos")
	add_child(efectos)
	nino.arranco.connect(func(p): if not nino.en_agua and not nino.en_rama: efectos.hojitas(p, 4, 0.7, -nino.mirando * 90.0))
	nino.aterrizo.connect(_aterrizo)
	nino.piso_agua.connect(_piso_agua)
	camara = Camara.new()
	add_child(camara)
	camara.seguir(nino, escena.largo, float(escena.datos.get("arriba", -400.0)))
	eventos = Eventos.new()
	add_child(eventos)
	var lista: Array = escena.datos.get("eventos", [])
	if _prueba.has("solo"):   # pruebas: un solo tipo de evento
		lista = lista.filter(func(e): return e.get("tipo", "") == _prueba["solo"])
	# empezando en otro mundo (?mundo=N), los eventos de los mundos de atrás ya pasaron
	eventos.iniciar(lista.filter(func(e): return float(e.get("disparo_x", 0)) >= _desde_x), self, _capa(1))
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = SHADER_POST
	r.material = post
	_capa(5).add_child(r)
	gestos = Gestos.new()
	_capa(10).add_child(gestos)
	_despues_de_la_fisica()


## En la página web, "?mundo=N" elige en qué mundo empezar (0 si no hay).
## La superficie más alta del suelo en x, leída de las piezas (antes de que haya física).
func _lo_mas_alto_del_suelo(x: float) -> float:
	var y := INF
	for p in escena.datos.get("suelo", []):
		var pts: PackedVector2Array = p["puntos"]
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if a.x != b.x and x >= minf(a.x, b.x) and x <= maxf(a.x, b.x):
				y = minf(y, lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)))
	return y if y < INF else 900.0


func _mundo_de_la_pagina() -> int:
	if _prueba.has("inicio_mundo"):   # pruebas: lo mismo que ?mundo=N en la web
		return clampi(int(_prueba["inicio_mundo"]), 1, MUNDOS.size())
	if not OS.has_feature("web"):
		return 0
	var q := String(JavaScriptBridge.eval("window.location.search", true))
	for parte in q.trim_prefix("?").split("&"):
		if parte.begins_with("mundo="):
			return clampi(int(parte.substr(6)), 1, MUNDOS.size())
	return 0


func _capa(n: int) -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = n
	add_child(c)
	return c


## Lo que necesita el suelo ya armado (decorado, árboles, objetos).
func _despues_de_la_fisica() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	escena.decorar()
	objetos.armar(escena.datos.get("objetos", []), self, escena.terreno)
	if Marcadores.ACTIVOS:   # temporal: carteles A1, A2, B1... para ubicar problemas
		var marcas := Marcadores.new()
		add_child(marcas)
		marcas.armar(escena, nino)
	for f in escena.datos.get("fogatas", []):
		var fogata := Fogata.new()
		var fx := float(f.get("x", 0))
		# apoyada en lo más bajo bajo todo su ancho y metida en la tierra: las piedras no quedan al aire
		var piso := escena._apoyo(fx, fogata.ancho * 1.2, float(f.get("y", -200.0)) - 300.0)
		if is_nan(piso):
			piso = escena.terreno.altura_en(fx, float(f.get("y", -200.0)) - 300.0)
		fogata.position = Vector2(fx, piso + 8.0)
		fogata.z_index = 9            # delante del pasto: chica, si no el pasto la tapa entera
		fogata.set_meta("zona_lena", f.get("zona_lena", []))   # muriendo ahí se vuelve a esta fogata
		add_child(fogata)


func _acciones() -> void:
	var mapa := {
		"izquierda": [KEY_LEFT, KEY_A], "derecha": [KEY_RIGHT, KEY_D],
		"saltar": [KEY_SPACE, KEY_UP, KEY_W], "bajar": [KEY_DOWN, KEY_S],
		"sigilo": [KEY_SHIFT], "tocar": [KEY_E], "apuntar": [KEY_Q],
		"agarrar": [KEY_F],
	}
	for accion in mapa:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		for k in mapa[accion]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(accion, ev)


func _process(_delta: float) -> void:
	var x := nino.global_position.x
	var agua := escena.agua_en(x)   # solo si los pies tocan el agua (no desde una rama)
	nino.en_agua = agua != null and nino.global_position.y > agua.superficie - 6.0
	if nino.activo and not nino.trepando and agua != null and nino.global_position.y > agua.superficie + 105.0:
		nino.ruido_extra = 3.0
		_piso_agua(nino.global_position, true)
		nino.morir()
	gestos.con_objeto = nino.objeto_en_mano != null or nino.lena.tiene
	gestos.en_liana = nino.en_liana()
	gestos.en_colgado = nino.esta_colgado()
	gestos.en_escalar = nino.escalando()
	gestos.en_aire = not nino.is_on_floor() and not nino.trepando
	escena.actualizar(x, camara.get_screen_center_position().x)
	if not _prueba.has("sin_eventos") or _prueba.has("solo"):
		eventos.revisar(x, nino, escena)
	post.set_shader_parameter("oscuridad", _oscuridad)
	post.set_shader_parameter("lavado", _lavado)
	_puntos_de_control()
	var accion_doble := gestos.doble_toque or Input.is_action_just_pressed("tocar")
	gestos.doble_toque = false
	if accion_doble and nino.activo:
		_accion_doble()
	if nino.activo and Input.is_action_just_released("apuntar") and nino.objeto_en_mano:
		var o := nino.objeto_en_mano
		var v := Vector2(nino.mirando * 620.0, -520.0)        # sin deslizar: arco natural
		if Gestos.mira_valida:
			if Gestos.mira_dir.length() > Gestos.UMBRAL:
				if absf(Gestos.mira_dir.x) > 15.0:
					nino.mirando = signf(Gestos.mira_dir.x)
				v = Lanzar.apuntado(o.global_position, Gestos.mira_dir, get_tree().get_nodes_in_group("blancos"))
			else:
				var destino := get_viewport().get_canvas_transform().affine_inverse() * Gestos.mira
				nino.mirando = signf(destino.x - nino.global_position.x + 0.01)
				v = Lanzar.hacia(nino.global_position + Vector2(nino.mirando * 54.0, -101.0), destino)
			Gestos.mira_valida = false
			Gestos.mira_dir = Vector2.ZERO
		nino.manos.hacer("lanzar", func():
			nino.objeto_en_mano = null
			o.lanzar(v, escena.terreno))
	if _prueba.has("captura"):   # solo las pruebas automáticas (el punto de Prueba del editor no)
		Prueba.paso(self, _prueba)


func _accion_doble() -> void:
	if nino.lena.tocar():
		return
	if objetos.tocar(nino):
		return
	nino.agarrar_entorno()


## Hojitas y golpe al caer: solo en la tierra (en una rama cruje la rama).
func _aterrizo(p: Vector2, f: float) -> void:
	if nino.en_rama:
		Ambiente.tocar(self, "rama_cruje", -20.0)
		return
	if nino.en_agua:
		return
	efectos.hojitas(p, 3 if f < 0.5 else 9, 0.6 + f * 0.6)
	Ambiente.tocar(self, "aterrizar", -16.0 + f * 6.0)


func _piso_agua(p: Vector2, fuerte: bool) -> void:
	var a := escena.agua_en(p.x)
	if a == null:
		return
	if nino.ruido_extra > 2.0:
		Ambiente.tocar(self, "chapuzon", -8.0)
	else:
		Ambiente.tocar(self, "paso_agua", -14.0 if fuerte else -24.0)
	efectos.salpicar(Vector2(p.x, a.superficie), "grande" if nino.ruido_extra > 2.0 else "chica", 1.0 if fuerte else 0.5)
	a.onda(p.x, 1.4 if nino.ruido_extra > 2.0 else (0.8 if fuerte else 0.5))


func _puntos_de_control() -> void:
	for p in escena.datos.get("puntos_control", []):
		var v := Vector2(p[0], p[1])
		if nino.global_position.x >= v.x and v.x > punto_control.x and nino.is_on_floor() and nino.activo:
			punto_control = v
	for g in escena.datos.get("guardados", []):   # los que se tocan: vale el último tocado
		var v := Vector2(g[0], g[1])
		var d := nino.global_position - v
		if absf(d.x) < 90.0 and absf(d.y) < 160.0 and nino.is_on_floor() and nino.activo:
			punto_control = v


# ---------- lo alcanzan: los hombres o los animales ----------
func registrar_apertura(a: Apertura) -> void:
	apertura = a
	if _prueba.has("x"):
		a.saltear()
		var px := float(_prueba["x"])
		var py := escena.terreno.altura_en(px, float(_prueba.get("y", -500)))
		nino.reaparecer(Vector2(px, (900.0 if is_nan(py) else py) - 30.0))
	a.atrapo.connect(func(captores, cae): _capturar(captores, cae, 80.0, false, _empezar_de_nuevo))   # todo de nuevo desde el principio


func registrar_jaguar(j: EventoJaguar) -> void:
	jaguar = j
	j.atrapo.connect(func():
		if not _volviendo:
			nino.atrapado(true)              # el golpe lo tumba: cae como al morir, pero más rápido
			nino.animado.speed_scale = 1.8
			_devolver())


func registrar_manada(m: Manada) -> void:
	manadas.append(m)
	m.atrapo.connect(func(captores): _capturar(captores, true, 42.0, true))


func _capturar(captores: Array, cae: bool, ancho: float, alboroto: bool, al_final := Callable()) -> void:
	if _capturado or _volviendo:
		return
	_capturado = true
	if nino.lena.tiene:
		nino.lena._al_morir()   # la antorcha cae físicamente al suelo y sigue prendida (nunca flotando)
	var c := Captura.new()
	add_child(c)
	c.iniciar(nino, captores, cae, ancho, efectos, escena.agua_en(nino.global_position.x), alboroto)
	c.termino.connect(al_final if al_final.is_valid() else _devolver)


## Los hombres lo encontraron por quedarse quieto: todo vuelve a empezar desde el principio.
func _empezar_de_nuevo() -> void:
	_volviendo = true
	Ambiente.tocar(self, "captura", -4.0)
	var t := create_tween()
	t.tween_property(self, "_lavado", 1.0, 1.2)
	t.tween_interval(0.5)
	t.tween_callback(func(): get_tree().reload_current_scene())


## Todo se lava a gris (ahí va el collage de sonidos) y vuelve al último punto.
func _devolver() -> void:
	_volviendo = true
	Ambiente.tocar(self, "captura", -6.0)
	var t := create_tween()
	t.tween_property(self, "_lavado", 1.0, 1.0)
	t.tween_interval(0.4)
	t.tween_callback(_reaparecer)
	t.tween_property(self, "_lavado", 0.0, 0.8)


func _reaparecer() -> void:
	_capturado = false
	_volviendo = false
	for m in manadas:
		m.reiniciar()
	if jaguar:
		jaguar.reiniciar()
	if apertura and punto_control.x < apertura.retirada():   # cerca del inicio: vuelven los perseguidores
		apertura.comenzar()
	else:
		nino.reaparecer(_donde_reaparece() + Vector2(0, -40))
	camara.global_position = camara._destino()      # la cámara salta con él, sin quedarse mirando el pozo


## El último punto de control; pero si murió donde hacía falta la leña (espinal, pecaríes),
## frente a la fogata que la enciende: sin leña no se puede seguir desde el punto de control.
func _donde_reaparece() -> Vector2:
	var x := nino.global_position.x
	for f in get_tree().get_nodes_in_group("fogatas"):
		var z: Array = f.get_meta("zona_lena", [])
		if z.size() == 2 and x > float(z[0]) and x < float(z[1]):
			return (f as Node2D).global_position + Vector2(-170.0, 0.0)
	return punto_control


## Cae de muy alto o a un pozo: golpe seco y oscuro.
func _al_morir() -> void:
	if _volviendo:
		return
	_volviendo = true
	var t := create_tween()
	t.tween_property(self, "_oscuridad", 1.0, 0.6)
	t.tween_interval(0.3)
	t.tween_callback(_reaparecer)
	t.tween_property(self, "_oscuridad", 0.0, 0.8)
