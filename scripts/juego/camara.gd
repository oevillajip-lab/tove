class_name Camara
extends Camera2D
## Sigue al niño mirando un poco hacia adelante.
## El suelo queda en la parte de abajo de la pantalla (~75 % del alto).

const ADELANTE := 220.0
const ALTURA_SUELO := 0.75

var objetivo: Node2D


func seguir(n: Node2D, largo: float) -> void:
	objetivo = n
	limit_left = 0
	limit_right = int(largo)
	limit_top = -400
	limit_bottom = 1600
	global_position = _destino()
	make_current()


func _destino() -> Vector2:
	var mirar: float = objetivo.get("mirando") if objetivo.get("mirando") != null else 1.0
	return objetivo.global_position + Vector2(mirar * ADELANTE, -(ALTURA_SUELO - 0.5) * 1080.0)


func _process(delta: float) -> void:
	if objetivo:
		global_position = global_position.lerp(_destino(), minf(1.0, delta * 3.0))
