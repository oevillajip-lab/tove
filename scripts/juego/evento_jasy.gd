class_name EventoJasy
extends Node2D
## El Jasy Jateré, parado en medio del camino. No ataca. Cuando el jaguar huye, camina
## un poco hacia el niño, se queda mirándolo, se da vuelta y se va despacio. Al salir de
## la pantalla avisa (el niño vuelve a moverse) y no vuelve hasta el final del juego.

signal se_fue

var nino: Nino
var animado: Animado
var esperar := false             # mientras el jaguar persigue, quieto de frente
var _fase := "parado"            # parado, viene, mira, se_va
var _t := 0.0
var _hasta := 0.0
var _terreno: Terreno


func iniciar(x: float, n: Nino, t: Terreno) -> void:
	nino = n
	_terreno = t
	z_index = 5
	animado = Animado.new()
	animado.cargar("res://personajes/jasy_jatere")
	add_child(animado)
	animado.poner("frente", 0)
	animado.position.y = 8.0
	global_position = Vector2(x, 0)
	_apoyar()


## El jaguar huyó: se acerca un poco al niño.
func acercarse() -> void:
	_fase = "viene"
	_t = 0.0
	_hasta = global_position.x - 130.0
	animado.mirando = -1.0


func _apoyar() -> void:
	var y := _terreno.altura_en(global_position.x)
	if not is_nan(y):
		global_position.y = y


func _process(delta: float) -> void:
	_t += delta
	match _fase:
		"viene":
			global_position.x = move_toward(global_position.x, _hasta, 55.0 * delta)
			animado.poner("caminar", -1, 0.7)
			if absf(global_position.x - _hasta) < 1.0:
				_fase = "mira"
				_t = 0.0
				animado.poner("frente", 0)
		"mira":
			if _t > 1.8:   # se da vuelta y se va despacio
				_fase = "se_va"
				animado.mirando = 1.0
		"se_va":
			global_position.x += 110.0 * delta
			animado.poner("caminar", -1, 0.8)
			var cam := get_viewport().get_camera_2d()
			if cam and global_position.x - cam.get_screen_center_position().x > 900.0:
				se_fue.emit()
				queue_free()
	_apoyar()
