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
var _vel_presa := 330.0
var _vel_cazador := 410.0
var _salto_desde := 0.0


func iniciar(cfg: Dictionary, l: BaseLejana) -> void:
	lejana = l
	add_to_group("caza")
	presa = _animal(String(cfg.get("presa", "venado")))
	cazador = _animal(String(cfg.get("cazador", "jaguar")))
	var cam := get_viewport().get_camera_2d()
	var centro := lejana.to_local(cam.get_screen_center_position()).x if cam else 0.0
	presa.position.x = centro - 1500.0           # entran por la izquierda (desde fuera de la pantalla) y van a la derecha
	cazador.position.x = presa.position.x - 520.0
	presa.poner("correr")
	cazador.poner("correr")


func _animal(nombre: String) -> Animado:
	var a := Animado.new()
	a.cargar("res://animales/" + nombre, lejana.color, 1.0)
	a.scale = Vector2.ONE * 0.36   # lejos: chiquitos
	a.mirando = 1.0
	add_child(a)
	return a


func _process(delta: float) -> void:
	_t += delta
	match _estado:
		"corren":
			presa.position.x += _vel_presa * delta
			cazador.position.x += _vel_cazador * delta
			if presa.position.x - cazador.position.x < 150.0:   # salta antes de alcanzarlo
				_estado = "salta"
				_t = 0.0
				_salto_desde = cazador.position.x
				cazador.poner("saltar")
				Ambiente.tocar(self, "jaguar_rugido", -22.0, 1.1)   # lejos
				presa.poner("morir")
		"salta":
			presa.position.x += _vel_presa * delta * maxf(0.0, 1.0 - _t * 2.2)
			cazador.position.x = lerpf(_salto_desde, presa.position.x - 25.0, minf(1.0, _t / 0.4))
			if _t > 1.2:
				_estado = "mira"
				cazador.poner("mirar_abajo")
	for a in [presa, cazador]:
		a.position.y = lejana.altura_en(a.position.x) + 10.0   # medio cuerpo entre el pasto
		if a == cazador and _estado == "salta" and _t < 0.4:
			a.position.y -= sin(_t / 0.4 * PI) * 22.0
		a.pintar(lejana.color)
	if _t > 40.0:
		queue_free()


## Dónde está el jaguar (para que los otros animales del fondo huyan al verlo).
func cazador_x() -> float:
	return cazador.position.x if _estado == "corren" else INF
