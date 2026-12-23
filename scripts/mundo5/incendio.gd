class_name Incendio
extends Node2D
## El monte que se quema: un frente de fuego que avanza desde atrás, plantado en el suelo. Las llamas no se mueven: cada
## tanto prende una más adelante (la más vieja, ya consumida, pasa a ser la nueva). Un poco más lento que el niño corriendo,
## pero nunca se queda lejos. En el agua se para. Si lo alcanza, muere. Empieza de a poco: las llamas nacen chiquitas y
## crecen, y el frente tarda en tomar velocidad. Donde cae uno ardiendo nace un brote, que al crecer también corta el paso.

const LLAMAS := 10
const PASO := 135.0
const VEL := 286.0             # el niño corre a 330: tropezar o frenar un rato se paga
const LEJOS := 640.0           # nunca más atrás que esto
const CRECE := 4.0             # s que tarda una llama en ser grande
const ARRANCA := 5.0           # s que tarda el frente en tomar velocidad

var x := 0.0                   # dónde va el frente
var nace := 0.0                # dónde empezó
var _edad := {}                # s de cada llama
var _brotes: Array[Fuego] = []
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
	nace = n.global_position.x
	_ultimo = desde - PASO * LLAMAS
	z_index = 3                           # detrás del suelo: las llamas salen de entre el pasto y el niño corre delante
	_rng.seed = 77
	_sonido = Ambiente.tocar(self, "fuego", 1.0, 0.72)
	for k in LLAMAS:
		_fuegos.append(_nueva(k % 2 == 1, k % 3 == 0))
	while _ultimo + PASO < x:            # las de más atrás se prenden después
		_plantar(-(x - _ultimo) * 0.0028)


func _nueva(solo_llama: bool, humo: bool) -> Fuego:
	var f := Fuego.new()
	f.alto = _rng.randf_range(250.0, 430.0)
	f.encendido = false
	f.con_humo = humo
	f.solo_llama = solo_llama
	f.radio_luz = 620.0
	add_child(f)
	return f


## Cayó uno ardiendo: ahí nace un fuego chico que crece.
func brote(donde: float) -> void:
	var f := _nueva(true, false)
	_poner(f, donde, 0.0)
	_brotes.append(f)


func _poner(f: Fuego, donde: float, edad: float) -> void:
	var y := _terreno.altura_en(donde, _nino.global_position.y - 330.0)
	if is_nan(y):
		return
	f.position = Vector2(donde, y + 34.0)
	f.scale = Vector2.ZERO
	_edad[f] = edad
	f.reprender()


func _crecer(delta: float) -> void:
	for f: Fuego in _edad:
		_edad[f] += delta
		f.scale = Vector2(1.35, 1.0) * lerpf(0.12, 1.0, smoothstep(0.0, CRECE, _edad[f])) if _edad[f] > 0.0 else Vector2.ZERO


## Se apaga todo (el niño murió).
func apagar() -> void:
	Ambiente.apagar(_sonido, 0.5)
	queue_free()


func _plantar(edad := 0.0) -> void:
	_ultimo += PASO * _rng.randf_range(0.8, 1.15)
	_poner(_fuegos[_i % LLAMAS], _ultimo, edad)
	_i += 1


func _physics_process(delta: float) -> void:
	_t += delta
	_crecer(delta)
	if x < _hasta:
		var brio := smoothstep(0.0, ARRANCA, _t)
		x = minf(_hasta, maxf(x + VEL * brio * delta, _nino.global_position.x - lerpf(1500.0, LEJOS, brio)))
		while _ultimo + PASO < x:
			_plantar(CRECE * 0.45 * brio)
	elif _sonido and _t > 4.0 and _nino.global_position.x > _hasta + 900.0:   # del otro lado del agua se va consumiendo
		for f in _fuegos + _brotes:
			f.encender(false)
		Ambiente.apagar(_sonido, 5.0)
		_sonido = null
	if _nino.activo and _sonido and (_nino.global_position.x < x - 20.0 and x < _hasta + 1.0 or _brotes.any(_quema)):
		_nino.morir()


## Un brote ya grande, con el niño adentro.
func _quema(f: Fuego) -> bool:
	var d := _nino.global_position - f.position
	return _edad.get(f, 0.0) > CRECE * 0.85 and f.encendido and absf(d.x) < 42.0 and absf(d.y) < 130.0
