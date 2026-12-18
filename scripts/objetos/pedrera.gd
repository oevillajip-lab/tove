class_name Pedrera
extends Node2D
## Una pedrera: un montón de piedras sueltas que nunca se acaba. Tocando cerca, el niño
## junta una piedra para tirar (Juego la pone en su mano). Si falla un tiro, vuelve y saca otra.
## cfg (en "objetos" del escena.json): {tipo: "pedrera", x, y (opcional: varios pisos)}

const GRAVA := "res://vegetacion/suelo/grava.png"
const PIEDRAS := "res://vegetacion/suelo/piedras.png"


func armar(x: float, terreno: Terreno, desde := -500.0) -> void:
	add_to_group("pedreras")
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
