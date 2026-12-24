class_name Incendio
extends Node2D
## El monte que se quema. Ninguna llama nace de la nada: la primera la deja un Yvy Póra que arde (brote), al rozar las matas o
## al caer, y de ahí el fuego se corre a la mata de al lado, y a la otra. Las llamas no se mueven, están plantadas en el suelo.
## Empieza de a poco y con el viento avanza cada vez más rápido, casi lo que corre el niño. Delante de él no se corre: ahí solo
## arde lo que prendió uno al caer. En el agua se para. Una llama chica no hace nada; una ya grande, mata.

const PASO := 130.0            # de una mata a la otra
const VEL := 286.0             # el niño corre a 330: tropezar o frenar un rato se paga
const LEJOS := 640.0           # más atrás que esto el fuego se apura
const CRECE := 5.5             # s que tarda una llama en ser grande
const QUEMA := 2.3             # s desde que nace hasta que lo puede matar
const ARRANCA := 6.0           # s hasta que el fuego toma velocidad
const ATRAS := 1250.0          # lo que ya quedó tan atrás se apaga (no se ve)

var _edad := {}                # llama -> s que lleva
var _libres: Array[Fuego] = []
var _nino: Nino
var _terreno: Terreno
var _hasta := 0.0
var _prox := 0.0               # s hasta que se corra a la mata de adelante...
var _prox_atras := 0.0         # ... y a la de atrás
var _t := 0.0
var _sonido: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


func iniciar(n: Nino, esc: Escena, hasta: float) -> void:
	_nino = n
	_terreno = esc.terreno
	_hasta = hasta
	z_index = 3                           # detrás del suelo: las llamas salen de entre el pasto y el niño corre delante
	_rng.seed = 77


## Un Yvy Póra ardiendo le pasó el fuego a las matas de ahí.
func brote(donde: float) -> void:
	if cerca(donde, PASO * 0.8) or donde > _hasta:
		return
	if _edad.is_empty():
		_t = 0.0
		_prox = 1.6
		_prox_atras = 2.2
		_sonido = Ambiente.tocar(self, "fuego", 1.0, 0.72)
	_plantar(donde)


## ¿Hay una llama ahí?
func cerca(x: float, radio: float) -> bool:
	return _edad.keys().any(func(f): return absf(f.position.x - x) < radio)


func arde() -> bool:
	return not _edad.is_empty()


func _plantar(donde: float) -> bool:
	var y := _terreno.altura_en(donde, _nino.global_position.y - 330.0)
	if is_nan(y):
		return false
	var f: Fuego = _libres.pop_back() if not _libres.is_empty() else _nueva()
	f.position = Vector2(donde, y + 34.0)
	f.scale = Vector2.ZERO
	_edad[f] = 0.0
	f.reprender()
	return true


func _nueva() -> Fuego:
	var k := get_child_count()
	var f := Fuego.new()
	f.alto = _rng.randf_range(250.0, 430.0)
	f.encendido = false
	f.con_humo = k % 3 == 0
	f.solo_llama = k % 2 == 1
	f.radio_luz = 620.0
	add_child(f)
	return f


## Se apaga todo ya (el niño murió): desde este mismo momento no quema más.
func apagar() -> void:
	set_physics_process(false)
	hide()
	Ambiente.apagar(_sonido, 0.5)
	_sonido = null
	queue_free()


func _physics_process(delta: float) -> void:
	if _edad.is_empty():
		return
	_t += delta
	var x := _nino.global_position.x
	for f: Fuego in _edad.keys():
		_edad[f] += delta
		f.scale = Vector2(1.35, 1.0) * lerpf(0.07, 1.0, smoothstep(0.0, CRECE, _edad[f]))
		if f.position.x < x - ATRAS and _edad.size() > 1:
			f.encender(false)
			f.scale = Vector2.ZERO
			_edad.erase(f)
			_libres.append(f)
	if _sonido and x > _hasta + 900.0:                 # del otro lado del agua se va consumiendo
		for f: Fuego in _edad:
			f.encender(false)
		Ambiente.apagar(_sonido, 5.0)
		_sonido = null
	if _sonido == null:
		return
	_correrse(delta, x)
	if _nino.activo and _edad.keys().any(_quema):
		_nino.morir()


## La llama de la punta le pasa el fuego a la mata de al lado; hacia atrás también, más despacio.
func _correrse(delta: float, x: float) -> void:
	var punta := -INF
	var cola := INF
	for f: Fuego in _edad:
		if f.position.x < x + 60.0:
			punta = maxf(punta, f.position.x)
		cola = minf(cola, f.position.x)
	_prox -= delta
	if _prox <= 0.0 and punta > -INF:
		_prox = 0.14 if punta < x - LEJOS and _t > 2.0 else lerpf(1.5, PASO / VEL, smoothstep(0.0, ARRANCA, _t))
		_pasar_a(punta, 1.0, minf(_hasta, x + 30.0))
	_prox_atras -= delta
	if _prox_atras <= 0.0:
		_prox_atras = 1.1
		_pasar_a(cola, -1.0, x - ATRAS + 150.0)


func _pasar_a(desde: float, dir: float, tope: float) -> void:
	for k in range(1, 4):                                # si justo ahí no hay suelo, la que sigue
		var a := desde + dir * PASO * (k - 1 + _rng.randf_range(0.8, 1.15))
		if (tope - a) * dir < 0.0 or _plantar(a):
			return


## Una llama ya grande, con el niño adentro.
func _quema(f: Fuego) -> bool:
	var d := _nino.global_position - f.position
	return _edad[f] > QUEMA and absf(d.x) < 42.0 and absf(d.y) < 130.0
