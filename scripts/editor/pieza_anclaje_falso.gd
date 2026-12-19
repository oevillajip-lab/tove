@tool
class_name PiezaAnclajeFalso
extends Node2D
## Una liana tensa mal atada (AnclajeFalso). El punto del nodo es el extremo flojo, donde
## está trabada (ponelo en la punta de la rama a la que llega el niño); "hasta" es dónde
## está arraigada de verdad (la raíz), medido desde el nodo. Mientras está tensa frena el
## arco de la liana que la cruza; tironeada desde el extremo, cede y cuelga de la raíz.
## En el editor: la línea tensa (verde), el extremo flojo (naranja) y, punteada, cómo
## queda colgando ya suelta.

@export var hasta := Vector2(570, 570):   ## la raíz, relativa al nodo
	set(v):
		hasta = v
		queue_redraw()
@export var largo_suelta := 0.0:          ## cuánto cuelga ya suelta (0 = todo su largo)
	set(v):
		largo_suelta = v
		queue_redraw()
@export var radio := 70.0:                ## desde qué tan cerca del extremo la tironea
	set(v):
		radio = v
		queue_redraw()
@export var grupo := "":                  ## opcional: para que un evento la encuentre


func _ready() -> void:
	if not Engine.is_editor_hint():
		visible = false


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_line(Vector2.ZERO, hasta, Color(0.2, 0.7, 0.3), 6.0)
	var cuelga := largo_suelta if largo_suelta > 0.0 else hasta.length()
	draw_dashed_line(hasta, hasta + Vector2(0, cuelga), Color(0.2, 0.7, 0.3, 0.5), 3.0, 14.0)
	draw_arc(Vector2.ZERO, radio, 0.0, TAU, 32, Color(1, 0.6, 0.1, 0.6), 2.0)
	draw_circle(Vector2.ZERO, 12.0, Color(1, 0.6, 0.1))
	draw_circle(hasta, 10.0, Color(0.35, 0.2, 0.1))


func datos() -> Dictionary:
	var d := {"tipo": "anclaje_falso", "x": position.x, "y": position.y,
		"hasta": [position.x + hasta.x, position.y + hasta.y], "radio": radio}
	if largo_suelta > 0.0:
		d["largo_suelta"] = largo_suelta
	if grupo != "":
		d["grupo"] = grupo
	return d
