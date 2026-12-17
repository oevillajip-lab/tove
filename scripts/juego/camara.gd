class_name Camara
extends Camera2D
## Sigue al niño mirando un poco hacia adelante.
## El suelo queda en la parte de abajo de la pantalla (~75 % del alto). Trepando o colgado,
## el niño baja al ~62 %: se ve hacia dónde sigue la subida. Sube tanto como el mundo
## ("arriba", lo calcula Recorrido por lo más alto del suelo).

const ADELANTE := 220.0
const ALTURA_SUELO := 0.75
const ALTURA_TREPANDO := 0.62

var objetivo: Node2D
var _alto := ALTURA_SUELO


func seguir(n: Node2D, largo: float, arriba := -400.0) -> void:
	objetivo = n
	limit_left = 0
	limit_right = int(largo)
	limit_top = int(minf(arriba, -400.0))
	limit_bottom = 1600
	global_position = _destino()
	make_current()


func _destino() -> Vector2:
	var mirar: float = objetivo.get("mirando") if objetivo.get("mirando") != null else 1.0
	var sube: bool = objetivo.get("trepando") == true or objetivo.get("en_rama") == true
	var alto := ALTURA_TREPANDO if sube else ALTURA_SUELO
	_alto = lerpf(_alto, alto, 0.05)          # el cambio de encuadre, de a poco
	return objetivo.global_position + Vector2(mirar * ADELANTE, -(_alto - 0.5) * 1080.0)


func _process(delta: float) -> void:
	if objetivo:
		global_position = global_position.lerp(_destino(), minf(1.0, delta * 3.0))
	if _temblor > 0.0:   # un temblor corto y chico (un golpe fuerte cerca)
		_temblor = maxf(0.0, _temblor - delta)
		var f := _temblor / _dur * _fuerza
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * f
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO


var _temblor := 0.0
var _dur := 1.0
var _fuerza := 0.0


func temblar(fuerza := 10.0, segundos := 0.5) -> void:
	_fuerza = fuerza
	_dur = segundos
	_temblor = segundos
