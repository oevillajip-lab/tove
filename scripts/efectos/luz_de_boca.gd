class_name LuzDeBoca
extends Polygon2D
## La luna que entra por la boca de una cueva: la pared del fondo se ve apenas y se pierde hacia adentro hasta el negro. Así,
## desde afuera se entiende que hay un hueco y que se puede entrar. No es una luz prendida.
## Va dentro de la pared de la gruta (que la recorta).

const BLANCO := Color(0.43, 0.45, 0.48)     # la luna es blanquecina; el fuego, amarillo

var _escena: Escena


## x: dónde está la boca; dir: hacia dónde es adentro (1 o -1); piso: su altura; largo: hasta dónde llega.
func iniciar(esc: Escena, x: float, dir: float, piso: float, largo: float) -> void:
	_escena = esc
	var a := x - 60.0 * dir
	var b := x + largo * 1.1 * dir
	polygon = PackedVector2Array([Vector2(a, piso - 1000.0), Vector2(b, piso - 1000.0), Vector2(b, piso + 300.0), Vector2(a, piso + 300.0)])
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/luz_de_boca.gdshader")
	material.set_shader_parameter("boca", Vector2(x, piso))
	material.set_shader_parameter("dir", dir)
	material.set_shader_parameter("largo", largo)


func _process(_delta: float) -> void:
	material.set_shader_parameter("tono", (Paleta.en(_escena.hora)["niebla"] as Color).lerp(BLANCO, 0.6) * 0.85)
