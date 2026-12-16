@tool
extends Node2D
## La escena editable del mundo. En el editor pinta un cielo claro detrás de todo,
## así las siluetas negras (suelo, árboles, plantas) se ven al editarlas.
## En el juego no dibuja nada.

const CIELO := Color("#d9cdb0")


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-3000, -2500, 31000, 5500), CIELO)
		draw_line(Vector2(-3000, 0), Vector2(28000, 0), Color(0, 0, 0, 0.15), 4.0)   # y = 0, de referencia
