class_name ControlesTactiles
extends Control
## Botones táctiles: izquierda, derecha, saltar y agarrar.
## Varios dedos a la vez. Se dibujan muy tenues para no tapar el arte.

var botones := []  # [accion, centro_relativo, radio]
var _toques := {}  # índice de dedo -> acción


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _botones() -> Array:
	var w := size.x
	var h := size.y
	return [
		["izquierda", Vector2(170, h - 170), 95.0],
		["derecha", Vector2(400, h - 170), 95.0],
		["saltar", Vector2(w - 190, h - 190), 110.0],
		["agarrar", Vector2(w - 440, h - 140), 80.0],
	]


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			var a := _accion_en(e.position)
			if a != "":
				_toques[e.index] = a
				Input.action_press(a)
		elif _toques.has(e.index):
			_soltar(e.index)
		queue_redraw()
	elif e is InputEventScreenDrag and _toques.has(e.index):
		var a := _accion_en(e.position)
		var actual: String = _toques[e.index]
		# deslizar entre izquierda y derecha cambia de dirección
		if a != actual and a in ["izquierda", "derecha"] and actual in ["izquierda", "derecha"]:
			Input.action_release(actual)
			_toques[e.index] = a
			Input.action_press(a)
			queue_redraw()


func _soltar(i: int) -> void:
	var a: String = _toques[i]
	_toques.erase(i)
	if not a in _toques.values():
		Input.action_release(a)


func _accion_en(p: Vector2) -> String:
	for b in _botones():
		if p.distance_to(b[1]) < b[2] * 1.25:
			return b[0]
	return ""


func _draw() -> void:
	for b in _botones():
		var activo: bool = b[0] in _toques.values()
		draw_circle(b[1], b[2], Color(1, 1, 1, 0.14 if activo else 0.05))
		draw_arc(b[1], b[2], 0, TAU, 48, Color(1, 1, 1, 0.16), 2.0, true)
		var c: Vector2 = b[1]
		var col := Color(1, 1, 1, 0.28)
		match b[0]:
			"izquierda":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-28, 0), c + Vector2(18, -30), c + Vector2(18, 30)]), col)
			"derecha":
				draw_colored_polygon(PackedVector2Array([c + Vector2(28, 0), c + Vector2(-18, -30), c + Vector2(-18, 30)]), col)
			"saltar":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -32), c + Vector2(-32, 20), c + Vector2(32, 20)]), col)
			"agarrar":
				draw_circle(c, 18, col)
