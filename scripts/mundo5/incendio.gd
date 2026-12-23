class_name Incendio
extends Node2D
## El monte que se quema: un frente de fuego que avanza desde atrás, plantado en el suelo. Las llamas no se mueven: cada
## tanto prende una más adelante (la más vieja, ya consumida, pasa a ser la nueva). Un poco más lento que el niño corriendo,
## pero nunca se queda lejos. En el agua se para. Si lo alcanza, muere.

const LLAMAS := 10
const PASO := 135.0
const VEL := 286.0             # el niño corre a 330: tropezar o frenar un rato se paga
const LEJOS := 640.0           # nunca más atrás que esto

var x := 0.0                   # dónde va el frente
var _nino: Nino
var _terreno: Terreno
var _hasta := 0.0
var _fuegos: Array[Fuego] = []
var _ultimo := 0.0
var _i := 0
var _t := 0.0
var _sonido: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


func iniciar(n: Nino, esc: Escena, desde: float, hasta: float) -> void:
	_nino = n
	_terreno = esc.terreno
	_hasta = hasta
	x = desde
	_ultimo = desde - PASO * LLAMAS
	z_index = 3                           # detrás del suelo: las llamas salen de entre el pasto y el niño corre delante
	_rng.seed = 77
	_sonido = Ambiente.tocar(self, "fuego", 1.0, 0.72)
	for k in LLAMAS:
		var f := Fuego.new()
		f.alto = _rng.randf_range(250.0, 430.0)
		f.encendido = false
		f.con_humo = k % 3 == 0
		f.solo_llama = k % 2 == 1
		f.radio_luz = 620.0
		add_child(f)
		_fuegos.append(f)
	while _ultimo + PASO < x:
		_plantar()


func _plantar() -> void:
	_ultimo += PASO * _rng.randf_range(0.8, 1.15)
	var y := _terreno.altura_en(_ultimo, _nino.global_position.y - 330.0)
	if is_nan(y):
		return
	var f := _fuegos[_i % LLAMAS]
	_i += 1
	f.position = Vector2(_ultimo, y + 34.0)
	f.scale = Vector2(1.35, 1.0)
	f.reprender()
	f.avivar(0.5)


func _physics_process(delta: float) -> void:
	_t += delta
	if x < _hasta:
		x = minf(_hasta, maxf(x + VEL * delta, _nino.global_position.x - LEJOS))
		while _ultimo + PASO < x:
			_plantar()
	elif _sonido and _t > 4.0 and _nino.global_position.x > _hasta + 900.0:   # del otro lado del agua se va consumiendo
		for f in _fuegos:
			f.encender(false)
		Ambiente.apagar(_sonido, 5.0)
		_sonido = null
	if _nino.activo and _nino.global_position.x < x - 20.0 and x < _hasta + 1.0 and _sonido:
		_nino.morir()
