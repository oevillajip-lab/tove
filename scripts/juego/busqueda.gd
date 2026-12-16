class_name Busqueda
extends Node
## Los hombres de la entrada siguen buscando al niño. Si en 2 minutos no avanza de
## verdad (ir y volver, saltar en el lugar o retroceder no cuenta), lo encuentran:
## a 1:30 se ve la luz de una linterna entrando por detrás; a los 2:00 vienen corriendo.
## Si retrocede mucho, los vuelve a encontrar enseguida. Corren, saltan pozos y se frenan
## donde no pueden pasar; si no lo alcanzan, se quedan un rato y se vuelven, y recién
## desaparecen fuera de la pantalla. Si lo atrapan, el juego vuelve a empezar.
## Nunca se cruzan con los pecaríes ni con el jaguar: si hay animales cerca, se van.

signal atrapo(captores: Array, cae: bool)

const AVANCE := 250.0           # px hacia adelante que cuentan como avanzar
var AVISO := 90.0
var VIENEN := 120.0
const RETROCESO := 1500.0       # volver tanto hacia atrás es ir a buscarlos
const VISTA := 950.0
const ESPERAN := 6.0
const PERSONAS := ["hombre_linterna", "hombre_machete", "hombre_viejo"]

var juego: Juego
var nino: Nino
var _avance := 0.0
var _max := 0.0
var _quieto := 0.0
var _gente: Array[Persona] = []
var _corren := false
var _se_van := false
var _esperan := 0.0


func iniciar(j: Juego) -> void:
	juego = j
	nino = j.nino
	_avance = nino.global_position.x
	_max = _avance
	var prueba := Prueba.leer_argumentos()
	if prueba.has("busqueda"):   # pruebas: que vengan antes
		AVISO = float(prueba["busqueda"])
		VIENEN = AVISO + 4.0


func _process(delta: float) -> void:
	if not nino.activo or (juego.apertura and juego.apertura.activa()):
		_avance = nino.global_position.x
		_max = _avance
		return
	var x := nino.global_position.x
	_max = maxf(_max, x)
	if x > _avance + AVANCE:
		_avance = x
		_quieto = 0.0
	if _animales_cerca():
		_quieto = 0.0
		_se_van = not _gente.is_empty()
	elif _gente.is_empty():
		_quieto += delta
		if _quieto > AVISO or x < _max - RETROCESO:
			_llegar(x, x < _max - RETROCESO)
	elif _quieto < VIENEN:
		_quieto += delta
	if _quieto > VIENEN and not _corren and not _se_van:
		_corren = true
		Ambiente.tocar(juego, "hombres_lejos", -13.0)
	_mover(delta, x)


func _mover(delta: float, x: float) -> void:
	var trabados := 0
	for i in _gente.size():
		var p := _gente[i]
		if _se_van:
			p.ir(p.global_position.x - 2000.0, 140.0, "caminar")
		elif _corren:
			if absf(x - p.global_position.x) > VISTA:
				p.pose("quieto")
				trabados += 1
				continue
			var meta := x - 60.0 * i
			if i > 0 and _gente[0].bloqueado:   # el primero se frenó en el borde: los otros, detrás
				meta = _gente[0].global_position.x - signf(x - _gente[0].global_position.x) * 75.0 * i
			p.ir(meta, 300.0, "correr")
			if p.bloqueado or (i > 0 and _gente[0].bloqueado):
				trabados += 1
			elif absf(p.global_position.x - x) < 100.0 and absf(p.global_position.y - nino.global_position.y) < 90.0 and p.llega_a(x):
				atrapo.emit(_gente.duplicate(), false)   # no lo golpean: lo rodean de pie
				juego.get_tree().create_timer(1.1).timeout.connect(func(): Ambiente.tocar(juego, "hombres_que_le_pasa", -12.0))
				_corren = false
				return
	if _corren and not _gente.is_empty() and trabados >= _gente.size():
		_esperan += delta
		if _esperan > ESPERAN:
			Ambiente.tocar(juego, "hombres_se_pierde", -18.0)
			_se_van = true
	else:
		_esperan = 0.0
	if _se_van:
		for p in _gente.duplicate():
			if p.fuera_de_pantalla():
				_gente.erase(p)
				p.queue_free()
		if _gente.is_empty():
			_reiniciar()


## Aparecen por detrás, fuera de la pantalla; el de la linterna alumbra hacia el niño.
func _llegar(x: float, ya_corren: bool) -> void:
	for i in PERSONAS.size():
		var p := Persona.new()
		juego.add_child(p)
		p.iniciar(PERSONAS[i])
		var px := x - 1500.0 - i * 120.0   # fuera de la pantalla, también en un teléfono ancho
		var py := juego.escena.terreno.altura_en(px, nino.global_position.y - 300.0)
		p.global_position = Vector2(px, nino.global_position.y if is_nan(py) else py)
		p.ir(x - 1250.0 - i * 110.0, 90.0, "caminar")
		p.alumbra_a = nino.global_position
		_gente.append(p)
	_corren = ya_corren
	if ya_corren:
		_quieto = VIENEN
		Ambiente.tocar(juego, "hombres_lejos", -13.0)
	else:
		Ambiente.tocar(juego, "hombres_se_quedan", -18.0)   # a lo lejos: vienen buscando


func _reiniciar() -> void:
	_corren = false
	_se_van = false
	_esperan = 0.0
	_quieto = 0.0
	_avance = nino.global_position.x
	_max = _avance


## Volver a empezar (el niño reapareció): se van sin que se los vea.
func _irse() -> void:
	for p in _gente:
		p.queue_free()
	_gente.clear()
	_reiniciar()


func _animales_cerca() -> bool:
	var x := nino.global_position.x
	for m in juego.manadas:
		if not m.ida and m.miembros.any(func(p): return absf(p.global_position.x - x) < 3500.0):
			return true
	return juego.jaguar != null and juego.jaguar.ocupado()
