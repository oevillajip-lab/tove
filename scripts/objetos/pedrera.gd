class_name Pedrera
extends Node2D
## Una pedrera: un montón de piedras sueltas que nunca se acaba. Tocando cerca, el niño
## junta una piedra para tirar (Juego la pone en su mano). Si falla un tiro, vuelve y saca otra.
## cfg (en "objetos" del escena.json): {tipo: "pedrera", x, y (opcional: varios pisos)}

const GRAVA := "res://vegetacion/suelo/grava.png"


func armar(x: float, terreno: Terreno, desde := -500.0) -> void:
	add_to_group("pedreras")
	position = Vector2(x, terreno.altura_en(x, desde) + 6.0)
	z_index = 5
	var s := Silueta.crear(GRAVA, 30.0)
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	add_child(s)
