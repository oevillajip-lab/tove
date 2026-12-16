class_name EventoCaza
extends Node2D
## Lejos, en la base 2: un venado pasa corriendo y el jaguar detrás. Lo alcanza, salta,
## el venado cae y el jaguar se queda mirándolo. Todo del color del fondo, con las
## patas tapadas por el pasto alto. Pasa una sola vez y no tiene que ver con el niño.

var lejana: BaseLejana
var presa: Animado
var cazador: Animado
var _estado := "corren"
var _t := 0.0
var _vel_presa := 230.0
var _vel_cazador := 290.0


func iniciar(cfg: Dictionary, l: BaseLejana) -> void:
	lejana = l
	presa = _animal(String(cfg.get("presa", "venado")))
	cazador = _animal(String(cfg.get("cazador", "jaguar")))
	var cam := get_viewport().get_camera_2d()
	var centro := lejana.to_local(cam.get_screen_center_position()).x if cam else 0.0
	presa.position.x = centro - 1000.0           # entran por la izquierda y van a la derecha
	cazador.position.x = presa.position.x - 520.0
	presa.poner("correr")
	cazador.poner("correr")


func _animal(nombre: String) -> Animado:
	var a := Animado.new()
	a.cargar("res://animales/" + nombre, lejana.color, 1.0)
	a.scale = Vector2.ONE * 0.55
	a.mirando = 1.0
	add_child(a)
	return a


func _process(delta: float) -> void:
	_t += delta
	match _estado:
		"corren":
			presa.position.x += _vel_presa * delta
			cazador.position.x += _vel_cazador * delta
			if presa.position.x - cazador.position.x < 90.0:
				_estado = "salta"
				_t = 0.0
				cazador.poner("saltar")
				presa.poner("morir")
		"salta":
			presa.position.x += _vel_presa * delta * maxf(0.0, 1.0 - _t * 1.5)
			cazador.position.x += 260.0 * delta * maxf(0.0, 1.0 - _t * 1.4)
			if _t > 1.2:
				_estado = "mira"
				cazador.poner("mirar_abajo")
	for a in [presa, cazador]:
		a.position.y = lejana.altura_en(a.position.x) + 14.0   # medio cuerpo entre el pasto
		a.pintar(lejana.color)
	if _t > 40.0:
		queue_free()
