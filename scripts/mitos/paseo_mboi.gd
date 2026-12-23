class_name PaseoMboi
extends Node2D
## Mbói Tu'ĩ lleva al niño al otro lado (Oscar, 23/12). Se acomoda lejos de la orilla retorciéndose, baja la cabeza a
## la altura de sus ojos y lo mira de frente, como si le dijera algo. Se da vuelta, él sube y cruzan. Del otro lado sale
## a tierra con los brazos, se enrolla y ahí baja el niño. Vuelve al agua, se da vuelta a mirarlo, se yergue y se hunde.
## Lo usan el final del mundo 4 y el mundo 5. El control está cortado hasta que ella empieza a irse.

signal subido
signal termino

const NADA := 340.0             # px/s en medio del agua
const DELANTE := 330.0          # a cuánto de la orilla queda la base del cuello
const DE_FRENTE := 930.0        # del niño a la base del cuello cuando lo mira: el pico queda delante, nunca encima
const LEJOS := 520.0            # a cuánto de la orilla se despide
const BARRIGA := 34.0           # del suelo a la columna, en tierra: la panza queda metida en el pasto
const PILA := 125.0             # enrollada, lo que la levantan sus propias vueltas
const EN_TIERRA := 330.0        # cuánto se mete tierra adentro

var nino: Nino
var serpiente: MboiTui
var _cam: Camara
var _x0 := 0.0
var _x1 := 0.0
var _paso := "mira"          # mira, gira, sube, cruza, trepa, enrolla, baja, camina, vuelve, despide, hunde
var _t := 0.0
var _de := Vector2.ZERO
var _orilla := Vector2.ZERO     # dónde pisa el niño del otro lado


func iniciar(n: Nino, esc: Escena, s: MboiTui, x0: float, x1: float) -> void:
	nino = n
	serpiente = s
	_x0 = x0
	_x1 = x1
	var pisa := x1 + EN_TIERRA + 250.0
	_orilla = Vector2(pisa, esc.terreno.altura_en(pisa, s.agua_y - 500.0))
	_cam = get_viewport().get_camera_2d() as Camara
	serpiente.poner("alta", 1.2)


func _ir(p: String) -> void:
	_paso = p
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	match _paso:
		"mira":
			if _cam:
				_cam.encuadrar(self, 280.0, 0.72, 60.0)
			nino.mirando = 1.0
			serpiente.retuerce = smoothstep(0.0, 0.8, _t) * (1.0 - smoothstep(2.0, 3.6, _t))
			serpiente.ondula = 1.0 + serpiente.retuerce * 0.7
			if _pasa(2.0, delta):
				serpiente.poner("mira", 2.2)
			_arrimar(nino.global_position.x + DE_FRENTE, 300.0, delta)
			serpiente.habla = smoothstep(4.0, 4.6, _t) * (1.0 - smoothstep(6.6, 7.2, _t))
			if _pasa(4.15, delta):
				serpiente.gritar(-2.0)
			if _t > 7.4:
				serpiente.girar(1.0, 3.2)
				serpiente.poner("ofrece", 3.2)
				_ir("gira")
		"gira":                              # el niño se arrima a la orilla
			_arrimar(_x0 + DELANTE, 200.0, delta)
			nino.guion = 0.4 if _t > 1.2 and nino.global_position.x < _x0 - 40.0 else 0.0
			if _t > 3.6 and nino.guion == 0.0 and absf(serpiente.velocidad) < 12.0:
				serpiente.velocidad = 0.0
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
			if falta <= 60.0:
				serpiente.poner("repta", 1.4)
				_ir("trepa")
		"trepa":                             # sale a tierra: tira con un brazo y con el otro
			_montado()
			var x := serpiente.position.x
			serpiente.brazada = move_toward(serpiente.brazada, 1.0 if x < _x1 + EN_TIERRA - 40.0 else 0.0, delta * 1.4)
			serpiente.alza = _alto_en(x)
			serpiente.velocidad = (75.0 + 70.0 * absf(sin(_t * 3.2))) * smoothstep(0.0, 60.0, _x1 + EN_TIERRA - x + 8.0)
			if x >= _x1 + EN_TIERRA - 4.0:
				serpiente.velocidad = 0.0
				_ir("enrolla")
		"enrolla":
			_montado()
			serpiente.brazada = move_toward(serpiente.brazada, 0.0, delta * 1.4)
			serpiente.enrosca = smoothstep(0.0, 3.0, _t)
			serpiente.alza = _alto_en(serpiente.position.x)
			serpiente.ondula = 1.0 - 0.6 * serpiente.enrosca
			if _t > 3.6:
				_de = nino.global_position
				_ir("baja")
		"baja":
			if _saltar_a(_orilla, 0.8, 60.0):
				nino.trepando = false
				_ir("camina")
		"camina":                            # unos pasos, y se da vuelta a mirarla
			nino.guion = 0.4 if nino.global_position.x < _orilla.x + 130.0 else 0.0
			if nino.guion == 0.0 and _t > 1.0:
				nino.mirando = -1.0
				if _cam:
					_cam.encuadrar(self, 330.0, 0.66, 90.0)
				serpiente.girar(-1.0, 3.0)
				serpiente.poner("repta", 1.5)
				_ir("vuelve")
		"vuelve":                            # se desenrolla y baja al agua; allá se da vuelta
			serpiente.enrosca = 1.0 - smoothstep(1.6, 5.0, _t)
			serpiente.ondula = 1.0 - 0.6 * serpiente.enrosca
			var x := serpiente.position.x
			serpiente.alza = _alto_en(x)
			serpiente.brazada = smoothstep(1.0, 2.0, _t) * smoothstep(_x1 - 60.0, _x1 + 60.0, x)
			serpiente.velocidad = -230.0 * smoothstep(1.2, 3.2, _t) * smoothstep(0.0, 120.0, x - (_x1 - LEJOS) + 10.0)
			if x < _x1 - LEJOS + 6.0:
				serpiente.velocidad = 0.0
				serpiente.girar(1.0, 2.8)
				serpiente.poner("mira", 2.8)
				_ir("despide")
		"despide":                           # lo mira a la cara una vez más, y se yergue
			serpiente.habla = smoothstep(3.0, 3.4, _t) * (1.0 - smoothstep(4.2, 4.6, _t))
			if _pasa(3.05, delta):
				serpiente.gritar(-6.0, 1.1)
			if _pasa(4.8, delta):
				serpiente.poner("alta", 2.0)
				_soltar()
			if _t > 7.4:
				serpiente.poner("hundida", 3.2)
				Ambiente.tocar(self, "chapuzon", -4.0, 0.5)
				_ir("hunde")
		"hunde":
			if _t > 3.6:
				serpiente.queue_free()
				queue_free()


func _pasa(s: float, delta: float) -> bool:
	return _t >= s and _t - delta < s


## Lo que tiene que levantarse del agua para apoyarse en tierra (y sobre sí misma, enrollada).
func _alto_en(x: float) -> float:
	return (serpiente.agua_y - _orilla.y + BARRIGA) * smoothstep(_x1 - 90.0, _x1 + 150.0, x) + PILA * serpiente.enrosca


## La lleva despacio hasta x, frenando antes de llegar.
func _arrimar(x: float, vel: float, delta: float) -> void:
	var falta := x - serpiente.position.x
	serpiente.velocidad = move_toward(serpiente.velocidad, signf(falta) * minf(vel, absf(falta) * 1.6), 420.0 * delta)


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
