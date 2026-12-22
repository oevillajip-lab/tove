extends RefCounted
## Liana de ladera para los generadores de mundos: la rama que sale del borde (rama_borde.png) y,
## colgando de ella, la liana del alto que toca (pared_liana_<alto>.png, ver crear_pared_liana.py).

const RAMA := "res://vegetacion/lianas/rama_borde.png"
const TIRA := "res://vegetacion/lianas/pared_liana_%d.png"
const ALTOS := [210, 370, 390, 410, 550]
const BAJO_BORDE := 24.0   # del borde al medio de la rama: ahí nace la liana


## arriba y abajo: los extremos de la cara de la pared. dir: hacia dónde está la pared (1 derecha).
static func poner(raiz: Node, padre: Node, nombre: String, arriba: Vector2, abajo: Vector2, dir: float) -> void:
	var giro := atan2(arriba.x - abajo.x, abajo.y - arriba.y)
	var hueco := abajo.y - arriba.y - BAJO_BORDE
	var alto: int = ALTOS[0]
	for a in ALTOS:
		if a <= hueco:
			alto = a
	var y := arriba.y + BAJO_BORDE + alto * cos(giro)
	var cara := Vector2(remap(y, abajo.y, arriba.y, abajo.x, arriba.x), y)
	_pieza(raiz, padre, "LianaPared_" + nombre, TIRA % alto, alto, cara - Vector2(24.0 * dir, 0).rotated(giro), dir, giro, true)
	_pieza(raiz, padre, "RamaPared_" + nombre, RAMA, 98.0, arriba + Vector2(-4.0 * dir, 100.0), dir, 0.0, false)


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
