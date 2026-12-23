class_name BaseFrente
extends Node2D
## El suelo propio de la capa del frente (la 1): sigue la forma general del camino, un poco más abajo, y se hunde en las
## dos puntas, así lo que cruza aparece subiendo su loma y se va bajándola. Lo usan MonteFrente y la estampida.

const HONDO := 380.0         # cuánto baja en las puntas: más que cualquier animal
const TRAMO := 125.0

var _alturas := PackedFloat32Array()
var _x0 := 0.0


## camino: de x de la capa a la altura del camino del niño. baja: en cuánto se hunde cada punta. debajo: px por debajo del camino.
func armar(x0: float, x1: float, baja: float, debajo: float, camino: Callable, fondo: float) -> void:
	_x0 = x0
	var borde := PackedVector2Array()
	for i in int((x1 - x0) / TRAMO) + 3:
		var x := x0 + i * TRAMO
		var y := 0.0
		for k in range(-6, 7):
			y += float(camino.call(x + k * 90.0)) / 13.0
		var punta := 1.0 - smoothstep(0.0, baja, minf(x - x0, x1 - x))
		_alturas.append(y + lerpf(debajo, HONDO, punta) + 9.0 * sin(x * 0.004))
		borde.append(Vector2(x, _alturas[i]))
	var tierra := Polygon2D.new()
	tierra.color = Color.BLACK
	borde.append_array([Vector2(borde[-1].x, fondo), Vector2(borde[0].x, fondo)])
	tierra.polygon = borde
	add_child(tierra)


func suelo(x: float) -> float:
	var f := clampf((x - _x0) / TRAMO, 0.0, _alturas.size() - 1.001)
	return lerpf(_alturas[int(f)], _alturas[int(f) + 1], f - int(f))
