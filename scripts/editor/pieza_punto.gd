@tool
class_name PiezaPunto
extends Node2D
## Un punto del mundo: un punto de control (donde reaparecés al morir), el inicio,
## el inicio de prueba, o un cambio de luz. Arrastralo.
##   Control: dónde reaparece el niño.     Inicio: donde empieza el juego.
##   Prueba: si "activo", al apretar F5 arrancás acá (salteando el principio).
##   Luz: desde acá la hora va llegando a "valor" (0 siesta, 1 noche).
##   Guardar: punto de control que se activa al tocarlo parado (para mundos que suben y
##            van y vuelven: vale el último que tocaste, no el que está más a la derecha).

@export_enum("Control", "Inicio", "Prueba", "Luz", "Guardar") var clase := "Control":
	set(v):
		clase = v
		queue_redraw()
@export var activo := false:   ## solo para Prueba
	set(v):
		activo = v
		queue_redraw()
@export_range(0.0, 1.0, 0.01) var valor := 0.0:   ## solo para Luz
	set(v):
		valor = v
		queue_redraw()


func _ready() -> void:
	queue_redraw()
	if not Engine.is_editor_hint():
		visible = false


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c: Color = {"Control": Color(0.1, 0.5, 1.0), "Inicio": Color(0.1, 0.7, 0.2),
		"Prueba": Color(0.9, 0.1, 0.9) if activo else Color(0.6, 0.4, 0.6), "Luz": Color(0.95, 0.85, 0.1), "Guardar": Color(0.1, 0.8, 0.8)}[clase]
	var texto := clase if clase != "Luz" else "Luz %.2f" % valor
	if clase == "Prueba":
		texto = "PRUEBA (activa)" if activo else "Prueba (apagada)"
	if clase == "Luz":
		draw_line(Vector2(0, -1000), Vector2(0, 1400), c, 4.0)
		draw_string(ThemeDB.fallback_font, Vector2(10, -1010), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, c.darkened(0.5))
	else:
		draw_circle(Vector2.ZERO, 22.0, c)
		draw_line(Vector2(0, 0), Vector2(0, -120), c, 6.0)
		draw_string(ThemeDB.fallback_font, Vector2(14, -128), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, c.darkened(0.4))
