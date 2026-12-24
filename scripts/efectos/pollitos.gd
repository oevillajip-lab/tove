class_name Pollitos
extends Node
## El piar de unos pollitos: dicen que se oye cuando el Pombero anda cerca (Oscar, 24/12). Suena antes de verlo, despacio, y más
## claro cuanto más cerca. En el mundo 2 se aprende; en la cueva del mundo 5 ya se sabe quién espera adentro. Callan al verlo.
## cfg: {disparo_x, x (dónde está él), hasta_x (desde acá ya se lo ve)}

const PIOS := [3, 5]                # cuántos seguidos
const ENTRE := [0.42, 0.75]         # s entre uno y otro
const PAUSA := [1.6, 3.2]           # s entre tanda y tanda
const LEJOS := -24.0                # dB al empezar...
const CERCA := -11.0                # ... y al lado

var nino: Nino
var _x := 0.0
var _hasta := 0.0
var _largo := 1.0
var _faltan := 0
var _espera := 0.4


func iniciar(cfg: Dictionary, n: Nino, _esc: Escena) -> void:
	nino = n
	_x = float(cfg["x"])
	_hasta = float(cfg["hasta_x"])
	_largo = maxf(300.0, _x - float(cfg["disparo_x"]))


func _process(delta: float) -> void:
	var x := nino.global_position.x
	if x > _hasta or get_tree().get_first_node_in_group("luz_de_cueva"):
		queue_free()
		return
	_espera -= delta
	if _espera > 0.0 or not nino.activo:
		return
	if _faltan <= 0:
		_faltan = randi_range(PIOS[0], PIOS[1])
	Ambiente.tocar(self, "pollito", lerpf(CERCA, LEJOS, clampf((_x - x) / _largo, 0.0, 1.0)) + randf_range(-2.0, 0.0))
	_faltan -= 1
	_espera = randf_range(ENTRE[0], ENTRE[1]) if _faltan > 0 else randf_range(PAUSA[0], PAUSA[1])
