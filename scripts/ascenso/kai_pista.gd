class_name KaiPista
extends Node2D
## Una pista para quien no se da cuenta de qué hacer en el árbol de los ka'i: si el niño pasa
## PACIENCIA segundos cerca del árbol sin que los monos bajen a comer, uno baja, corre por el
## suelo hasta el ñangapiry, junta una fruta, vuelve con ella en la mano, sube a su rama y se
## la come. Pasa una sola vez.

const PACIENCIA := 120.0
const CERCA := 1000.0
const CORRE := 320.0                 # px/s por el suelo
const FRUTA := "res://objetos/frutas/fruta_1.png"

enum Paso { ESPERA, BAJA, VA, JUNTA, VUELVE, SUBE, COME, LISTO }

var paso := Paso.ESPERA
var _kai: Kai
var _mono: Animado
var _terreno: Terreno
var _casa := Vector2.ZERO
var _arbusto := Vector2.ZERO
var _fruta: Sprite2D
var _t := 0.0


func armar(kai: Kai, mono: Animado, casa: Vector2, terreno: Terreno) -> void:
	_kai = kai
	_mono = mono
	_casa = casa
	_terreno = terreno


func _physics_process(delta: float) -> void:
	_t += delta
	match paso:
		Paso.ESPERA:
			var n := _kai.nino
			if _kai.estado != Kai.Estado.VIGILAN or not n.activo or absf(n.global_position.x - _kai.x) > CERCA:
				_t -= delta                    # solo cuenta el tiempo que pasa ahí, pensando
			elif _t > PACIENCIA and _buscar_arbusto():
				_kai.ocupado = true
				_saltar(Vector2(_kai.x - 30.0, _kai.suelo + 6.0), Paso.BAJA)
		Paso.VA, Paso.VUELVE:
			var meta := _arbusto.x + 40.0 if paso == Paso.VA else _kai.x - 30.0
			var dx := meta - _mono.position.x
			_mono.position.x += signf(dx) * minf(absf(dx), CORRE * delta)
			var y := _terreno.altura_en(_mono.position.x, _mono.position.y - 140.0)
			if not is_nan(y):
				_mono.position.y = y + 14.0       # metido en las matas del camino (van delante): no se le ven las patas
			if absf(dx) < 2.0:
				if paso == Paso.VA:
					paso = Paso.JUNTA
					_t = 0.0
					_mono.poner("comer")
				else:
					_saltar(_casa, Paso.SUBE)
		Paso.JUNTA:
			if _t > 0.8 and _fruta == null:
				_fruta = Silueta.crear(FRUTA, 16.0)
				_fruta.offset = Vector2(-_fruta.texture.get_width() / 2.0, -_fruta.texture.get_height() / 2.0)
				_kai.add_child(_fruta)
				Ambiente.tocar(self, "hojas", -12.0, 1.4)
			if _t > 1.4:
				paso = Paso.VUELVE
				_mono.mirando = -signf(_arbusto.x - _kai.x)
				_mono.poner("correr")
		Paso.COME:
			if _t > 10.0:
				paso = Paso.LISTO
				_fruta.queue_free()
				_mono.poner("sentado")
				_kai.ocupado = false
	if _fruta:                               # en la mano: adelante y abajo corriendo, en la boca comiendo
		var comiendo := paso == Paso.COME or paso == Paso.JUNTA
		_fruta.position = _mono.position + Vector2(_mono.mirando * (16.0 if comiendo else 24.0), -34.0 if comiendo else -10.0)


func _buscar_arbusto() -> bool:
	var mejor: Node2D = null
	for f in get_tree().get_nodes_in_group("frutales"):
		if mejor == null or absf(f.global_position.x - _kai.x) < absf(mejor.global_position.x - _kai.x):
			mejor = f
	if mejor:
		_arbusto = mejor.global_position
	return mejor != null


## Un salto del tronco (bajar o subir) y después sigue con el paso siguiente.
func _saltar(destino: Vector2, siguiente: Paso) -> void:
	paso = siguiente
	var desde := _mono.position
	_mono.mirando = signf(destino.x - desde.x + 0.01)
	_mono.poner("saltar")
	var tw := create_tween()
	tw.tween_method(func(f: float):
		_mono.position = desde.lerp(destino, f) + Vector2(0, -50.0 * sin(PI * f)), 0.0, 1.0, 0.9)
	tw.tween_callback(func():
		_t = 0.0
		if siguiente == Paso.BAJA:
			paso = Paso.VA
			_mono.mirando = signf(_arbusto.x - _mono.position.x)
			_mono.poner("correr")
		else:
			paso = Paso.COME
			_mono.mirando = -1.0
			_mono.poner("comer"))
