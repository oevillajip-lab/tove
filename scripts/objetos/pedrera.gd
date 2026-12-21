class_name Pedrera
extends Node2D
## Una pedrera: un montón de piedras sueltas que nunca se acaba. Tocando cerca, el niño
## junta una piedra para tirar (Juego la pone en su mano). Si falla un tiro, vuelve y saca otra.
## cfg (en "objetos" del escena.json): {tipo: "pedrera", x, y (opcional: varios pisos)}

const GRAVA := "res://vegetacion/suelo/grava.png"
const PIEDRAS := "res://vegetacion/suelo/piedras.png"


func armar(x: float, terreno: Terreno, desde := -500.0) -> void:
	add_to_group("pedreras")
	_terreno = terreno
	var base_y := terreno.altura_en(x, desde)
	if is_nan(base_y):
		for dx in [-60.0, 60.0, -120.0, 120.0]:
			var h := terreno.altura_en(x + dx, desde)
			if not is_nan(h):
				x += dx
				base_y = h
				break
	if is_nan(base_y):
		_sin_ladera = true
		queue_free()   # nunca dejar una pedrera flotando si no hay terreno sólido debajo
		return
	position = Vector2(x, base_y + 2.0)
	z_index = 9
	# 6 piedritas sueltas de distintos tamaños apoyadas sobre la base real (sin montículo artificial)
	var formas := Carga.archivos(FORMAS, ".png")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(x)) + 17
	var offsets := [-78.0, -46.0, -16.0, 14.0, 44.0, 74.0]
	for idx in offsets.size():
		var dx: float = offsets[idx] + rng.randf_range(-6.0, 6.0)
		var hy := terreno.altura_en(x + dx, desde)
		if is_nan(hy):
			continue   # nunca colocar una piedra sobre el vacío
		var tex: String = formas[rng.randi() % formas.size()] if not formas.is_empty() else PIEDRAS
		var p := Silueta.crear(tex, rng.randf_range(13.0, 23.0))
		p.offset = Vector2(-p.texture.get_width() * 0.5, -p.texture.get_height() * 0.85)
		p.position = Vector2(dx, (hy - base_y) + 2.0)
		p.flip_h = rng.randf() < 0.5
		add_child(p)
		_piedras_claro.append(p)


## Cada tanto se desprende una piedrita de la ladera de arriba: baja rodando por la roca,
## salta los escalones, rebota y queda amontonada junto a la pedrera (las más viejas se van).
## Chicas y de formas distintas. Llaman la atención.
const CAEN_CADA := Vector2(1.8, 3.4)   # s entre una y otra
const MONTON := 9                      # cuántas quedan a la vista
const RUEDA := 230.0                   # px/s rodando
const FORMAS := "res://objetos/piedras"
var _terreno: Terreno
var _caen := 1.0
var _sueltas: Array[Sprite2D] = []
var _piedras_claro: Array[Sprite2D] = []
var _aviso_paso := 0.0
var _ladera := Vector2.ZERO            # de dónde vienen (local)
var _sin_ladera := false               # sin ladera cerca no cae ninguna: nunca salen del aire


func _process(delta: float) -> void:
	_avisar_al_paso(delta)
	if _terreno == null:
		return
	if _ladera == Vector2.ZERO and not _sin_ladera:
		_ladera = _buscar_ladera()
		_sin_ladera = _ladera == Vector2.ZERO
	if _sin_ladera:
		return
	_caen -= delta
	if _caen > 0.0:
		return
	_caen = randf_range(CAEN_CADA.x, CAEN_CADA.y)
	var formas := Carga.archivos(FORMAS, ".png")
	var p := Silueta.crear(formas[randi() % formas.size()], randf_range(9.0, 16.0))
	p.offset = Vector2(-p.texture.get_width() / 2.0, -p.texture.get_height() / 2.0)
	p.z_index = 1
	add_child(p)
	var camino := _camino(_ladera, randf_range(-60.0, 60.0))
	p.position = camino[0]
	var tw := create_tween()
	for i in range(1, camino.size()):
		var a: Vector2 = camino[i - 1]
		var b: Vector2 = camino[i]
		var cae := b.y - a.y > 25.0                  # un escalón: cae (más rápido) y rebota
		var dura := sqrt(2.0 * (b.y - a.y) / 1600.0) if cae else a.distance_to(b) / RUEDA
		tw.tween_property(p, "position", b, maxf(dura, 0.02)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if cae else Tween.EASE_IN_OUT)
		tw.parallel().tween_property(p, "rotation", p.rotation + signf(b.x - a.x + 0.01) * a.distance_to(b) / 6.0, maxf(dura, 0.02))
		if cae:
			tw.tween_property(p, "position", b + Vector2(signf(b.x - a.x) * 8.0, -10.0), 0.12).set_ease(Tween.EASE_OUT)
			tw.tween_property(p, "position", b, 0.12).set_ease(Tween.EASE_IN)
			tw.tween_callback(func(): Ambiente.tocar(self, "aterrizar", -28.0, 2.4))
	_sueltas.append(p)
	if _sueltas.size() > MONTON:
		var vieja: Sprite2D = _sueltas.pop_front()
		var fuera := vieja.create_tween()
		fuera.tween_property(vieja, "modulate:a", 0.0, 1.5)
		fuera.tween_callback(vieja.queue_free)


## Lo más alto de la ladera cercana (hasta 450 px a cada lado), en coordenadas locales.
## ZERO si no hay ninguna al menos 100 px más alta (entonces no caen piedritas).
func _buscar_ladera() -> Vector2:
	var mejor := Vector2(0.0, -100.0)
	for dx in range(-450, 451, 30):
		var y := _terreno.altura_en(position.x + dx, position.y - 700.0)
		if not is_nan(y) and y - position.y < mejor.y and absf(dx) > 120:
			mejor = Vector2(dx, y - position.y)
	return Vector2.ZERO if mejor.x == 0.0 else mejor


## El camino de la piedrita: por la superficie, desde la ladera hasta su lugar en el montón.
func _camino(desde: Vector2, hasta_x: float) -> Array[Vector2]:
	var pts: Array[Vector2] = [desde + Vector2(0, -6)]
	var x := desde.x
	var y := desde.y
	var paso := signf(hasta_x - desde.x) * 12.0
	while absf(hasta_x - x) > 12.0:
		x += paso
		var s := _terreno.altura_en(position.x + x, position.y + y - 40.0)
		if is_nan(s):
			break
		y = s - position.y
		pts.append(Vector2(x, y - 6.0))
	return pts


## Al pasar el niño cerca de la pedrera, algunas piedritas se mueven apenas y suenan (indican que se pueden agarrar).
func _avisar_al_paso(delta: float) -> void:
	_aviso_paso = maxf(0.0, _aviso_paso - delta)
	if _aviso_paso > 0.0 or _piedras_claro.is_empty():
		return
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	if nino == null or not nino.activo or absf(nino.velocity.x) < 25.0:
		return
	if nino.global_position.distance_to(global_position) > 135.0:
		return
	_aviso_paso = 2.6
	Ambiente.tocar(self, "aterrizar", -18.0, randf_range(2.1, 2.5))
	var dir := signf(nino.velocity.x)
	for i in mini(3, _piedras_claro.size()):
		var p: Sprite2D = _piedras_claro[(randi() + i) % _piedras_claro.size()]
		var orig := p.position
		var tw := p.create_tween()
		tw.tween_property(p, "position", orig + Vector2(dir * randf_range(4.0, 8.0), -randf_range(3.0, 6.0)), 0.09).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(p, "rotation", p.rotation + dir * randf_range(0.25, 0.55), 0.09)
		tw.tween_property(p, "position", orig + Vector2(dir * randf_range(5.0, 9.0), 0.0), 0.11).set_ease(Tween.EASE_IN)
