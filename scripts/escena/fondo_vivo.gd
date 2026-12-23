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
var _yvys: Array[YvyLejano] = []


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
	for x in esc.datos.get("yvy_lejos", []):
		var y := YvyLejano.new()
		planos[1].add_child(y)
		planos[1].move_child(y, planos[1].primer_matorral)   # sus matorrales le tapan los pies
		y.set_meta("lugar", float(x))
		_yvys.append(y)
	for i in esc.inicios.size():
		var inicio := esc.inicios[i]
		var fin := esc.inicios[i + 1] if i + 1 < esc.inicios.size() else esc.largo
		var lugares := [[0.72], [0.16, 0.52, 0.86], [0.035, 0.89], [0.14, 0.78], []]
		for f in lugares[mini(i, 4)]:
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
	_bosque.position.y = p.to_local(cam).y + 183.0 - Camara.SUBIDA - _base.y_base
	for plano in planos:
		plano.pintar(col, cam, dt)
	for y in _yvys:
		if _ultimo == -INF:
			y.iniciar(planos[1].centro + (float(y.get_meta("lugar")) - cam.x) * (planos[1].get_parent() as Parallax2D).scroll_scale.x, planos[1])
		y.pintar(dt, planos[1].centro, is_processing() and not is_instance_valid(_fauna) and _base.animales.get_child_count() == 0)
	if _ultimo == -INF and _esc.datos.has("talado"):
		FondoTalado.aplicar(self, _esc.datos["talado"], cam, _bosque.get_children().filter(func(s): return s is Sprite2D))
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


func base() -> BaseLejana:
	return _base


func ocupada() -> bool:
	return is_instance_valid(_fauna) or _yvys.any(func(y): return y.activo) or _base.animales.get_child_count() > 0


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
	if _ultimo > float(_esc.datos.get("talado", [INF])[0]):   # en la tierra talada no queda fauna suelta
		return
	if _ultimo == -INF or (_ultimo < _proxima_caza and _proxima_caza - _ultimo < 3800):
		return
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
	if not _fauna.iniciar(tipo, plano, -1.0 if _rng.randf() < 0.5 else 1.0):   # ningún árbol por entrar en pantalla
		_fauna.free()
		_espera = 0.4
