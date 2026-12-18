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
	position = Vector2(x, base_y + 4.0)
	z_index = 9
	# montículo principal de grava bien visible en el claro
	var s := Silueta.crear(GRAVA, 58.0)
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	add_child(s)
	# piedras sueltas alrededor para que el jugador reconozca enseguida que se pueden agarrar
	for k in [[-52.0, 26.0, false], [48.0, 30.0, true], [-22.0, 20.0, true], [26.0, 22.0, false]]:
		var p := Silueta.crear(PIEDRAS, float(k[1]))
		p.offset = Vector2(-p.texture.get_width() / 2.0, -p.texture.get_height())
		p.position = Vector2(float(k[0]), 2.0)
		p.flip_h = bool(k[2])
		add_child(p)


## Cada tanto se desprenden piedritas de arriba: caen, rebotan, se deslizan un poco y se
## quedan amontonándose junto a la pedrera (las más viejas se van). Llaman la atención.
const CAEN_CADA := Vector2(1.6, 3.2)   # s entre una y otra
const MONTON := 9                      # cuántas quedan a la vista
var _terreno: Terreno
var _caen := 1.0
var _sueltas: Array[Sprite2D] = []


func _process(delta: float) -> void:
	if _terreno == null:
		return
	_caen -= delta
	if _caen > 0.0:
		return
	_caen = randf_range(CAEN_CADA.x, CAEN_CADA.y)
	var p := Silueta.crear(PIEDRAS, randf_range(15.0, 24.0))
	p.offset = Vector2(-p.texture.get_width() / 2.0, -p.texture.get_height())
	p.z_index = 1
	var x0 := randf_range(-70.0, 70.0)
	p.position = Vector2(x0, -320.0)
	add_child(p)
	var x1 := x0 + randf_range(-60.0, 60.0)      # rebota y se desliza hasta acá
	var piso0 := _piso(x0)
	var piso1 := _piso(x1)
	var tw := create_tween()
	tw.tween_property(p, "position", Vector2(x0, piso0), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(p, "position", Vector2(lerpf(x0, x1, 0.3), piso0 - 14.0), 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "position", Vector2(x1, piso1), 0.5).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(p, "rotation", randf_range(-3.0, 3.0), 0.5)
	tw.tween_callback(func(): Ambiente.tocar(self, "aterrizar", -26.0, 2.2))
	_sueltas.append(p)
	if _sueltas.size() > MONTON:
		var vieja: Sprite2D = _sueltas.pop_front()
		var fuera := vieja.create_tween()
		fuera.tween_property(vieja, "modulate:a", 0.0, 1.5)
		fuera.tween_callback(vieja.queue_free)


func _piso(dx: float) -> float:
	var y := _terreno.altura_en(position.x + dx, position.y - 120.0)
	return (y - position.y + 2.0) if not is_nan(y) else 0.0
