class_name NinoDerribo
extends Node
## Un animal lo atropella: cae de boca, queda un momento tirado y se levanta solo. Mientras tanto no responde al control.

const TIRADO := 0.5
const EMPUJE := 190.0

var n: Nino
var activo := false
var _t := 0.0
var _vel := 0.0


func iniciar(nino: Nino) -> void:
	n = nino


func tirar(dir: float) -> void:
	if activo or not n.activo or n.trepando:
		return
	activo = true
	_t = 0.0
	_vel = EMPUJE * dir
	n.trepando = true
	n.mirando = dir
	n.velocity = Vector2.ZERO
	n.animado.poner("caer", -1, 1.9)
	n.aterrizo.emit(n.global_position, 1.0)


func abortar() -> void:
	activo = false


func _physics_process(delta: float) -> void:
	if not activo:
		return
	var a := n.animado
	n.velocity = Vector2(_vel, minf(n.velocity.y + Nino.GRAVEDAD * delta, Nino.CAIDA_MAX))
	_vel = move_toward(_vel, 0.0, 260.0 * delta)
	n.move_and_slide()
	if a.animation == "caer":
		if not a.is_playing():
			_t += delta
			if _t > TIRADO:
				a.poner("levantarse", -1, 1.7)
	elif not a.is_playing():
		activo = false
		n.trepando = false
		n.velocity = Vector2.ZERO
