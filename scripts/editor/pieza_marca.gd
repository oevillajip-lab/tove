@tool
class_name PiezaMarca
extends Node2D
## Un lugar que usa un evento (dónde espera el Jasy, la pared, el árbol del urutau...).
## Arrastrala. "clave" es qué valor del evento cambia:
##   "jasy_x" → solo la x;  "pared" → pared_x y pared_y;  "bebedero.0" → el primer número de bebedero.
## "vista" muestra en el editor cómo queda (por ejemplo el árbol que cae).

@export var clave := "":
	set(v):
		clave = v
		queue_redraw()
@export var vista: Texture2D:
	set(v):
		vista = v
		queue_redraw()
@export var vista_alto := 0.0:
	set(v):
		vista_alto = v
		queue_redraw()


func _ready() -> void:
	queue_redraw()
	if not Engine.is_editor_hint():
		visible = false


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	if vista and vista_alto > 0.0:
		var k := vista_alto / vista.get_height()
		var tam := vista.get_size() * k
		draw_texture_rect(vista, Rect2(Vector2(-tam.x / 2.0, -tam.y), tam), false, Color(0, 0, 0, 0.55))
	var c := Color(1.0, 0.55, 0.0)
	draw_circle(Vector2.ZERO, 18.0, c)
	draw_line(Vector2(0, 0), Vector2(0, -160), c, 5.0)
	draw_string(ThemeDB.fallback_font, Vector2(14, -170), clave, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(0.3, 0.15, 0.0))


func escribir(d: Dictionary, origen: Vector2) -> void:
	var g := origen + position
	if clave == "pared":
		d["pared_x"] = g.x
		d["pared_y"] = g.y
	elif "." in clave:
		var partes := clave.split(".")
		var arr: Array = d.get(partes[0], [0, 0])
		arr[int(partes[1])] = g.x
		d[partes[0]] = arr
	else:
		d[clave] = g.x
