@tool
class_name PiezaLiana
extends Node2D
## Una liana para balancearse. El punto del nodo es de donde cuelga (ponelo bien
## arriba, fuera de la pantalla); "largo" es hasta dónde llega.

@export var largo := 600.0:
	set(v):
		largo = v
		queue_redraw()


func _ready() -> void:
	if not Engine.is_editor_hint():
		visible = false


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_line(Vector2.ZERO, Vector2(0, largo), Color(0.1, 0.1, 0.1), 10.0)
		draw_circle(Vector2.ZERO, 14.0, Color(1, 0.6, 0.1))


func datos() -> Dictionary:
	return {"x": position.x, "y": position.y, "largo": largo}
