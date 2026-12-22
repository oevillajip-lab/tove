extends RefCounted
## Liana de ladera para los generadores de mundos: la rama que sale del borde (rama_borde_<juego>.png) y,
## colgando de ella, la liana del alto que toca (pared_liana_<juego>_<alto>.png, ver crear_pared_liana.py).
## Hay seis juegos (a..f): en un mismo mundo no se repite ninguno.

const RAMA := "res://vegetacion/lianas/rama_borde_%s.png"
const TIRA := "res://vegetacion/lianas/pared_liana_%s_%d.png"
const ALTOS := {"a": [210], "b": [200, 410], "c": [550], "d": [370], "e": [320, 390], "f": [200, 390]}
const BAJO_BORDE := 24.0   # del borde al medio de la rama: ahí nace la liana


## arriba y abajo: los extremos de la cara de la pared. dir: hacia dónde está la pared (1 derecha).
static func poner(raiz: Node, padre: Node, nombre: String, arriba: Vector2, abajo: Vector2, dir: float, juego: String) -> void:
	var giro := atan2(arriba.x - abajo.x, abajo.y - arriba.y)
	var hueco := abajo.y - arriba.y - BAJO_BORDE
	var alto: int = ALTOS[juego][0]
	for a in ALTOS[juego]:
		if a <= hueco:
			alto = a
	var y := arriba.y + BAJO_BORDE + alto * cos(giro)
	var cara := Vector2(remap(y, abajo.y, arriba.y, abajo.x, arriba.x), y)
	_pieza(raiz, padre, "LianaPared_" + nombre, TIRA % [juego, alto], alto, cara - Vector2(24.0 * dir, 0).rotated(giro), dir, giro, true)
	_pieza(raiz, padre, "RamaPared_" + nombre, RAMA % juego, 98.0, arriba + Vector2(-4.0 * dir, 100.0), dir, 0.0, false)


static func _pieza(raiz: Node, padre: Node, nombre: String, dibujo: String, alto: float, pos: Vector2, dir: float, giro: float, escalable: bool) -> void:
	var s := Sprite2D.new()
	s.name = nombre
	s.set_script(load("res://scripts/editor/pieza_planta.gd"))
	s.position = pos
	s.rotation = giro
	s.texture = load(dibujo)
	s.set("alto", alto)
	s.set("viento", 0.0)
	s.set("escalable", escalable)
	s.flip_h = dir < 0.0
	s.z_index = 4
	padre.add_child(s)
	s.owner = raiz
