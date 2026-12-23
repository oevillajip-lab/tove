class_name TroncoTrepable
extends Node2D
## El tronco de una palmera: por dónde se lo abraza para subir (NinoTronco). No se pisa ni frena el paso.
## Sale de "tronco" en vegetacion/arboles/<pieza>.json (de la copa al pie).

var medio := 14.0                    # medio ancho del tronco (px)
var _puntos: Array[Vector2] = []     # de arriba abajo, en el espacio del árbol


func armar(puntos: Array, ancho: float) -> void:
	_puntos.assign(puntos)
	medio = ancho / 2.0
	add_to_group("troncos")


func arriba() -> float:
	return to_global(_puntos[0]).y


func abajo() -> float:
	return to_global(_puntos[-1]).y


## El centro del tronco a esta altura y cuánto está inclinado ahí (rad, 0 = derecho).
func en(y: float) -> Array:
	for i in _puntos.size() - 1:
		var a := to_global(_puntos[i])
		var b := to_global(_puntos[i + 1])
		if y <= b.y or i == _puntos.size() - 2:
			var f := clampf((y - a.y) / maxf(1.0, b.y - a.y), 0.0, 1.0)
			return [lerpf(a.x, b.x, f), atan2(a.x - b.x, b.y - a.y)]
	return [global_position.x, 0.0]
