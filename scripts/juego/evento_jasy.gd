class_name EventoJasy
extends Node2D
## El Jasy Jateré (en 3D, con su vara), agachado entre el pasto en medio del camino.
## Cuando el niño llega y suena el silbido, se levanta. El jaguar huye; él camina unos
## 6 pasos hacia el niño, se queda un momento, se da vuelta y sale corriendo (con una
## risa de niño travieso). Al salir de la pantalla avisa (el niño vuelve a moverse).

signal se_fue

const PASO := 90.0        # px por segundo caminando (los pies no patinan)
const PASOS := 6
const CORRE := 300.0
const DURA_PASO := 0.7    # cada paso (un ciclo de caminar son dos)

var nino: Nino
var animado: Animado
var esperar := false             # el jaguar frenó: se levanta
var _fase := "agachado"          # agachado, aparece, viene, mira, gira, corre
var _t := 0.0
var _terreno: Terreno
var _quiere_venir := false
var _vel := 0.0


func iniciar(x: float, n: Nino, t: Terreno) -> void:
	nino = n
	_terreno = t
	z_index = 5
	animado = Animado.new()
	animado.cargar("res://personajes/jasy_jatere")
	add_child(animado)
	animado.mirando = -1.0          # mira hacia donde viene el niño
	animado.poner("aparecer", 0)    # agachado, quieto entre el pasto
	global_position = Vector2(x, 0)
	_apoyar()


## El jaguar huyó: camina unos pasos hacia el niño.
func acercarse() -> void:
	_quiere_venir = true   # recién cuando termina de pararse


func _apoyar() -> void:
	var y := _terreno.apoyo(animado, global_position.x)
	if not is_nan(y):
		global_position.y = y


func _process(delta: float) -> void:
	_t += delta
	match _fase:
		"agachado":
			if esperar:   # el silbido: se levanta despacio
				_fase = "aparece"
				animado.poner("aparecer")
		"aparece":
			if _quiere_venir and (not animado.is_playing() or animado.frame >= animado.cantidad("aparecer") - 1):
				_fase = "viene"
				_t = 0.0
		"viene":
			_vel = move_toward(_vel, PASO, 160.0 * delta)
			global_position.x -= _vel * delta
			animado.poner("caminar")
			if _t > PASOS * DURA_PASO:
				_fase = "mira"
				_t = 0.0
				_vel = 0.0
				animado.poner("aparecer", animado.cantidad("aparecer") - 1)   # parado, mirándolo
		"mira":
			if _t > 0.9:   # se da vuelta (girado en 3D, nunca aplastando el dibujo) y sale corriendo, riéndose
				_fase = "gira"
				animado.poner("girar")
				if ResourceLoader.exists("res://sonidos/jasy_risa.ogg"):
					Ambiente.tocar(self, "jasy_risa", -8.0)
		"gira":
			if not animado.is_playing():
				_fase = "corre"
				animado.mirando = 1.0
		"corre":
			_vel = move_toward(_vel, CORRE, 420.0 * delta)
			global_position.x += _vel * delta
			animado.poner("correr")
			var vp := get_viewport()
			var r: Rect2 = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
			if global_position.x > r.end.x + 150.0:   # recién fuera de la pantalla
				se_fue.emit()
				queue_free()
	_apoyar()
