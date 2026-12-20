class_name FondoVivo
extends Node
## Solo ambientación. Las distancias se miden en el recorrido continuo.

var planos: Array[Orilla] = []
var _base: BaseLejana
var _bosque: Node2D
var _fauna: FaunaFondo
var _espera := 3.0
var _turnos: Array[String] = []
var _rng := RandomNumberGenerator.new()
var _reservada := false
var _proxima_caza := INF
var _prueba := ""
var _talas: Array[EventoTala] = []
var _lugares: Array[float] = []
var _ultimo := -INF
var _esc: Escena
var _espera_frente := 12.0
var _cruce_frente: Node2D = null
var _turnos_frente: Array[String] = []


func armar(esc: Escena, bosque: Node2D) -> void:
	_esc = esc
	_base = esc.lejana
	_bosque = bosque
	_rng.randomize()
	for i in 2:
		var p := Parallax2D.new()
		p.z_index = (bosque.get_parent() as Parallax2D).z_index - 3 + i
		p.scroll_scale = Vector2(0.21 if i == 0 else 0.32, 0)
		esc.add_child(p)
		var orilla := Orilla.new()
		p.add_child(orilla)
		orilla.armar(esc.largo * p.scroll_scale.x, i == 0)
		planos.append(orilla)
	var args := Prueba.leer_argumentos()
	_prueba = str(args.get("fauna", ""))
	if args.has("sin_eventos") or args.has("solo"):
		set_process(false)
		return
	for e in esc.datos.get("eventos", []):
		if e.get("tipo") == "caza":
			_proxima_caza = float(e["disparo_x"])
		if e.get("tipo") == "tala":
			_plantar(float(e["disparo_x"]), e)
	for i in esc.inicios.size():
		var inicio := esc.inicios[i]
		var fin := esc.inicios[i + 1] if i + 1 < esc.inicios.size() else esc.largo
		var lugares := [[0.72], [0.16, 0.52, 0.86], [0.035, 0.89], [0.14, 0.78]]
		for f in lugares[mini(i, 3)]:
			_plantar(lerpf(inicio, fin, f), {})


func _plantar(x: float, cfg: Dictionary) -> void:
	var t := EventoTala.new()
	_base.add_child(t)
	_base.move_child(t, 0)
	var datos := cfg.duplicate()
	datos["alto"] = 590.0 if _talas.size() % 2 == 0 else 505.0
	if not datos.has("pieza"):
		datos["pieza"] = "res://vegetacion/fondo/arbol_talado.png"
	t.iniciar(datos, _base)
	t.set_process(false)
	t.z_index = 0
	_talas.append(t)
	_lugares.append(x)


func pintar(col: Dictionary, cam: Vector2, x: float, dt: float) -> void:
	var p := _bosque.get_parent() as Parallax2D
	_bosque.position.y = p.to_local(cam).y + 183.0 - _base.y_base
	for plano in planos:
		plano.pintar(col, cam, dt)
	for i in _talas.size():
		var t := _talas[i]
		if _ultimo == -INF:
			var px := _base.to_local(cam).x + (_lugares[i] - cam.x) * p.scroll_scale.x + 440.0
			t.position = Vector2(px, _base.altura_en(px) + 70.0)
			if _lugares[i] < x - 600:
				t.ya_caido()
		t.pintar()
		if x >= _lugares[i] and not t.is_processing() and not t.terminado:
			t.set_process(true)
	_ultimo = x


func ocupada() -> bool:
	return is_instance_valid(_fauna) or _base.animales.get_child_count() > 0


func esperar_evento(es_caza: bool) -> bool:
	if not is_processing():
		return false
	if es_caza:
		_proxima_caza = INF
	elif _ultimo >= _proxima_caza - 1800 and _ultimo < _proxima_caza + 300:
		return true
	_reservada = true
	return ocupada()


func _process(delta: float) -> void:
	if ocupada() or _reservada:
		if _espera <= 0 or _reservada:
			_espera = _rng.randf_range(3.0, 6.5)
		_reservada = false
		return
	if _ultimo == -INF or (_ultimo < _proxima_caza and _proxima_caza - _ultimo < 3800):
		return
	_actualizar_frente(delta)
	_espera -= delta
	if _espera > 0:
		return
	if _turnos.is_empty():
		_turnos.assign(["garza", "caraya", "tapir", "capuchino", "buho", "pecari", "aguara_guasu"])
	var tipo: String = _turnos.pop_at(_rng.randi_range(0, _turnos.size() - 1))
	if not _prueba.is_empty():
		tipo = _prueba
		_prueba = ""
	var plano := planos[0] if tipo == "pecari" else planos[1]
	_fauna = FaunaFondo.new()
	plano.add_child(_fauna)
	_fauna.iniciar(tipo, plano, -1.0 if _rng.randf() < 0.5 else 1.0)


## Cruces ocasionales en primerísimo plano (capa 1, desenfocados):
## - Aves (búho, garza) volando arriba a velocidad reconocible.
## - Fauna terrestre (ciervo, tapir, pecarí) gigante y desenfocada al borde inferior (solo de la mitad para arriba, nunca flotando).
func _actualizar_frente(delta: float) -> void:
	if is_instance_valid(_cruce_frente):
		return
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	if nino == null or nino.congelado or not nino.activo:
		return
	_espera_frente -= delta
	if _espera_frente > 0.0:
		return
	_espera_frente = _rng.randf_range(16.0, 26.0)
	if _turnos_frente.is_empty():
		_turnos_frente.assign(["buho", "garza", "ciervo", "tapir", "pecari"])
	var tipo: String = _turnos_frente.pop_at(_rng.randi_range(0, _turnos_frente.size() - 1))
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var dir := -1.0 if _rng.randf() < 0.5 else 1.0
	var c := cam.get_screen_center_position()
	var vis := get_viewport().get_visible_rect().size / cam.zoom
	var medio_x := vis.x * 0.65 + 260.0
	var medio_y := vis.y * 0.5
	var vuelo := tipo in ["garza", "buho"]
	var a := Animado.new()
	a.cargar("res://animales/" + tipo, Color.BLACK, 4.8)
	a.tam = 1.45 if vuelo else 2.25
	a.mirando = dir
	a.z_index = 20
	a.poner("volar" if vuelo else "correr", -1, 0.85 if vuelo else 1.05)
	# Terrestres: bien abajo en el borde inferior de cámara (solo lomo/cabeza desenfocados, jamás volando)
	var y_ini := c.y + (_rng.randf_range(-medio_y * 0.65, -medio_y * 0.15) if vuelo else (medio_y + 95.0))
	a.global_position = Vector2(c.x - dir * medio_x, y_ini)
	_esc.add_child(a)
	_cruce_frente = a
	var vel := 470.0 if vuelo else 590.0
	var dist := medio_x * 2.2
	var tw := a.create_tween()
	tw.tween_property(a, "global_position:x", a.global_position.x + dir * dist, dist / vel)
	if vuelo:
		tw.parallel().tween_property(a, "global_position:y", y_ini + _rng.randf_range(-55.0, 35.0), dist / vel).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(a.queue_free)
