class_name HuecoDeBoca
extends Node2D
## La entrada de una cueva sin luz de luna: un hueco en el cerro. Dos planos lisos de roca, cada uno más oscuro que el de
## adelante, y después el negro. Va dentro de la pared de la gruta (que lo recorta). Nada brilla.

const PLANOS := [[400.0, 0.78], [205.0, 0.6]]      # [hasta dónde llega adentro, cuánto negro]; el de más adentro, primero

var _escena: Escena
var _planos: Array[Polygon2D] = []


## x: dónde está la boca; dir: hacia dónde es adentro (1 o -1); piso: su altura.
func iniciar(esc: Escena, x: float, dir: float, piso: float) -> void:
	_escena = esc
	for k in PLANOS.size():
		var pl := Polygon2D.new()
		var p := PackedVector2Array([Vector2(x - 80.0 * dir, piso + 200.0)])
		for i in 34:                                      # el borde de roca: ancho abajo, se cierra arriba
			var h := i * 15.0
			var bulto := 15.0 * sin(h * 0.031 + k * 2.0) + 8.0 * sin(h * 0.083 + k) + 4.0 * sin(h * 0.21)
			p.append(Vector2(x + (PLANOS[k][0] * (1.0 - 0.55 * pow(h / 495.0, 1.7)) + bulto) * dir, piso + 60.0 - h))
		p.append(Vector2(x - 80.0 * dir, piso - 440.0))
		pl.polygon = p
		add_child(pl)
		_planos.append(pl)


func _process(_delta: float) -> void:
	var tono := (Paleta.en(_escena.hora)["niebla"] as Color).lerp(Color(0.16, 0.23, 0.36), 0.6)      # el azul de la noche
	for k in _planos.size():
		_planos[k].color = Color(tono.lerp(Color.BLACK, PLANOS[k][1]), 1.0)
