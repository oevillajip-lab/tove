class_name PaseoMboi
extends Node2D
## Mbói Tu'ĩ lleva al niño al otro lado: baja la cabeza y lo saluda, se da vuelta y le ofrece el lomo, el niño sube,
## cruza nadando, y en la otra orilla se yergue, lo mira, gira y se hunde. Lo usan el final del mundo 4 y el mundo 5.
## El control está cortado de principio a fin; vuelve cuando ella empieza a irse.

signal subido
signal termino

const NADA := 340.0             # px/s en medio del agua
const DELANTE := 330.0          # a cuánto de la orilla queda la base del cuello

var nino: Nino
var serpiente: MboiTui
var _cam: Camara
var _x0 := 0.0
var _x1 := 0.0
var _paso := "saluda"          # saluda, gira, sube, cruza, baja, camina, despide, hunde
var _t := 0.0
var _de := Vector2.ZERO
var _orilla := Vector2.ZERO     # dónde pisa el niño del otro lado


func iniciar(n: Nino, esc: Escena, s: MboiTui, x0: float, x1: float) -> void:
	nino = n
	serpiente = s
	_x0 = x0
	_x1 = x1
	_orilla = Vector2(x1 + 80.0, esc.terreno.altura_en(x1 + 80.0, s.agua_y - 500.0))
	_cam = get_viewport().get_camera_2d() as Camara
	serpiente.poner("saluda", 2.4)


func _ir(p: String) -> void:
	_paso = p
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	match _paso:
		"saluda":
			if _cam:
				_cam.encuadrar(self, 250.0, 0.72, 60.0)
			if _t > 3.6:
				serpiente.girar(1.0, 3.4)
				serpiente.poner("ofrece", 3.2)
				_ir("gira")
		"gira":                              # el niño se arrima a la orilla
			nino.guion = 0.4 if _t > 1.2 and nino.global_position.x < _x0 - 40.0 else 0.0
			if _t > 3.6 and nino.guion == 0.0:
				_de = nino.global_position
				nino.trepando = true
				_ir("sube")
		"sube":
			if _saltar_a(serpiente.lomo(), 0.75, 70.0):
				subido.emit()
				serpiente.poner("nada", 2.5)
				_ir("cruza")
		"cruza":
			_montado()
			var falta := _x1 - 70.0 - serpiente.position.x
			var quiere := NADA * smoothstep(0.6, 3.0, _t)
			serpiente.velocidad = minf(quiere, sqrt(maxf(0.0, falta) * 2.0 * 90.0) + 6.0)
			if _cam:
				_cam.encuadrar(self, 260.0, 0.66, 130.0)
			if falta <= 2.0:
				serpiente.velocidad = 0.0
				serpiente.poner("ofrece", 1.6)
				_ir("baja")
		"baja":
			if _t < 1.7:
				_montado()
				_de = nino.global_position
			elif _saltar_a(_orilla, 0.8, 90.0, 1.7):
				nino.trepando = false
				_ir("camina")
		"camina":                            # unos pasos, y se da vuelta a mirarla
			nino.guion = 0.4 if nino.global_position.x < _x1 + 420.0 else 0.0
			if _t > 0.8 and serpiente._a != MboiTui.POSTURAS["alta"]:
				serpiente.poner("alta", 2.4)
			if nino.guion == 0.0 and _t > 3.0:
				nino.mirando = -1.0
				if _cam:
					_cam.encuadrar(self, 230.0, 0.7, 90.0)
				_ir("despide")
		"despide":
			if _t > 1.2 and _t - delta <= 1.2:
				serpiente.poner("saluda", 2.0)
			if _t > 4.0:
				serpiente.girar(-1.0, 3.0)
				serpiente.poner("alta", 1.6)
				_soltar()
				_ir("hunde")
		"hunde":
			serpiente.velocidad = -90.0 * smoothstep(1.4, 3.0, _t)
			if _t > 2.2 and serpiente._a != MboiTui.POSTURAS["hundida"]:
				serpiente.poner("hundida", 3.4)
			if _t > 6.0:
				serpiente.queue_free()
				queue_free()


func _soltar() -> void:
	nino.guion = 0.0
	nino.congelado = false
	if _cam:
		_cam.soltar(self)
	termino.emit()


## Un salto del niño hasta ahí. Devuelve true cuando llegó.
func _saltar_a(meta: Vector2, dura: float, alto: float, desde_t := 0.0) -> bool:
	var f := clampf((_t - desde_t) / dura, 0.0, 1.0)
	nino.velocity = Vector2.ZERO
	nino.mirando = 1.0
	nino.global_position = _de.lerp(meta, f) - Vector2(0, sin(PI * f) * alto)
	nino.animado.poner("salto_quieto", clampi(int(f * 5.0), 0, 5))
	return f >= 1.0


func _montado() -> void:
	nino.velocity = Vector2.ZERO
	nino.mirando = 1.0
	nino.global_position = serpiente.lomo() + Vector2(0, 6)
	nino.animado.poner("agachado_rama", 0)
