@tool
class_name PiezaEvento
extends Node2D
## Un evento del mundo (el jaguar, la tala, los pecaríes...). La línea vertical es
## donde se dispara: cuando el niño la pasa, empieza. Arrastrala para cambiarla.
## Sus marcas (hijos) son los lugares que usa: arrastralas también.
## "ajustes" tiene el resto de los valores (velocidades, tamaños, animales...).

@export var tipo := "":
	set(v):
		tipo = v
		queue_redraw()
@export var ajustes := {}


func _ready() -> void:
	queue_redraw()
	if not Engine.is_editor_hint():
		visible = false


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.85, 0.1, 0.1)
	draw_line(Vector2(0, -1400), Vector2(0, 1600), c, 6.0)
	draw_rect(Rect2(0, -1400, 260, 90), c)
	draw_string(ThemeDB.fallback_font, Vector2(12, -1335), tipo, HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Color.WHITE)


func datos() -> Dictionary:
	var d := ajustes.duplicate(true)
	d["tipo"] = tipo
	d["disparo_x"] = position.x
	if absf(position.y) > 1.0:   # puesto a una altura: se dispara al llegar cerca de ese lugar ("radio")
		d["disparo_y"] = position.y
	for m in get_children():
		if m is PiezaMarca:
			m.escribir(d, position)
	return d
