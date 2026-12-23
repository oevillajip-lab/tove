class_name MurcielagosAtacan
extends Node2D
## Murciélagos que no lo dejan en paz: dan vueltas cerca y cada tanto uno chilla, toma carrera y cruza por donde está el niño.
## Si lo toca colgado, lo suelta de la liana: manteniendo el dedo se vuelve a agarrar más abajo. Entre ataque y ataque hay
## siempre el mismo tiempo para subir y saltar. No lastiman.

const CUANTOS := 7
const CADA := [3.6, 3.1, 4.0]         # s entre un ataque y el siguiente
const AVISA := 0.75                   # s que chilla y toma carrera
const CARRERA := 470.0
const VEL := 720.0
const TOCA := 46.0

var tregua := false                   # descansando en el árbol: solo dan vueltas, más lejos
var nino: Nino
var golpes := 0
var _bichos: Array[Animado] = []
var _t := 0.0
var _falta := 2.4
var _i := 0
var _ataca: Animado
var _fase := 0.0
var _lado := 1.0
var _meta := Vector2.ZERO
var _pego := false
var _se_van := false


func iniciar(n: Nino) -> void:
	nino = n
	Ambiente.tocar(self, "hojas", -6.0, 1.8)
	for i in CUANTOS:
		var a := Animado.new()
		a.cargar("res://animales/murcielago")
		a.tam = 0.8 + 0.09 * i
		a.z_index = 6
		a.poner("volar", -1, 0.9 + 0.07 * i)
		a.position = nino.global_position + Vector2(-800.0 + 260.0 * i, -640.0)
		add_child(a)
		_bichos.append(a)


## De golpe, todos: se van para arriba y no vuelven.
func irse() -> void:
	_se_van = true
	_t = 0.0
	Ambiente.tocar(self, "hojas", -6.0, 1.7)


func _physics_process(delta: float) -> void:
	_t += delta
	if _se_van and _t > 4.0:
		queue_free()
		return
	var pecho := nino.global_position + Vector2(0, -70)
	if nino.en_liana():
		pecho = nino.global_position + Vector2(0, 66)
	for i in _bichos.size():
		if _bichos[i] != _ataca:
			_dar_vueltas(i, pecho, delta)
	if _se_van:
		return
	if _ataca:
		_atacar(pecho, delta)
		return
	if not tregua and nino.activo:
		_falta -= delta
	if _falta <= 0.0 and nino.en_liana():
		_ataca = _bichos[_i % CUANTOS]
		_lado = 1.0 if _i % 2 == 0 else -1.0
		_falta = CADA[_i % CADA.size()]
		_i += 1
		_fase = 0.0
		_pego = false
		Ambiente.tocar(self, "ave_2", -9.0, 2.3)


func _dar_vueltas(i: int, pecho: Vector2, delta: float) -> void:
	var a := _bichos[i]
	var f := _t * (1.0 + 0.11 * i) + i * 0.9
	var lejos := 1.7 if tregua else 1.0
	var meta := pecho + Vector2(cos(f) * (300.0 + 26.0 * i), -150.0 + sin(f * 1.6) * 130.0) * lejos
	if _se_van:
		meta = a.position + Vector2(-260.0 + 90.0 * i, -520.0)
	var v := ((meta - a.position) * 2.4).limit_length(820.0)
	a.position += v * delta
	a.mirando = signf(v.x) if absf(v.x) > 50.0 else a.mirando


func _atacar(pecho: Vector2, delta: float) -> void:
	_fase += delta
	if _fase < AVISA:
		var desde := pecho + Vector2(CARRERA * _lado, -70.0)
		_ataca.position = _ataca.position.lerp(desde, minf(1.0, delta * 9.0))
		_ataca.mirando = -_lado
		_meta = pecho + Vector2(-CARRERA * 1.3 * _lado, 30.0)
		return
	_ataca.position = _ataca.position.move_toward(_meta, VEL * delta)
	if not _pego and nino.en_liana() and _ataca.position.distance_to(pecho) < TOCA:
		_pego = true
		golpes += 1
		Ambiente.tocar(self, "ave_2", -4.0, 1.9)
		(get_viewport().get_camera_2d() as Camara).temblar(5.0, 0.2)
		nino._liana.abortar()
		nino.velocity = Vector2(-50.0 * _lado, 80.0)
	if _ataca.position.distance_to(_meta) < 6.0:
		_ataca = null
