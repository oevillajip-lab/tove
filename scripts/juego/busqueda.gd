class_name Busqueda
extends Node
## Los hombres de la entrada siguen buscando al niño. Si en 2 minutos no avanza de
## verdad (ir y volver, saltar en el lugar o retroceder no cuenta), lo encuentran:
## a 1:30 se ve la luz de una linterna entrando por detrás; a los 2:00 vienen corriendo.
## Si lo atrapan, el juego vuelve a empezar desde el principio.
## Nunca se cruzan con los pecaríes ni con el jaguar: mientras haya animales cerca,
## el reloj vuelve a cero.

signal atrapo(captores: Array, cae: bool)

const AVANCE := 250.0           # px hacia adelante que cuentan como avanzar
const AVISO := 90.0
const VIENEN := 120.0
const PERSONAS := ["hombre_linterna", "hombre_machete", "hombre_viejo"]

var juego: Juego
var nino: Nino
var terreno: Terreno
var _avance := 0.0
var _quieto := 0.0
var _gente: Array[Persona] = []
var _corren := false


func iniciar(j: Juego) -> void:
	juego = j
	nino = j.nino
	terreno = j.escena.terreno
	_avance = nino.global_position.x


func _process(delta: float) -> void:
	if not nino.activo:
		return
	var x := nino.global_position.x
	if x > _avance + AVANCE:
		_avance = x
		_quieto = 0.0
	if _animales_cerca() or x < 2600.0:   # el principio ya tiene a los hombres
		_quieto = 0.0
		_irse()
		return
	_quieto += delta
	if _quieto > AVISO and _gente.is_empty():
		_llegar(x)
	if _quieto > VIENEN and not _corren:
		_corren = true
		Ambiente.tocar(juego, "hombres_lejos", -13.0)
	for i in _gente.size():
		var p := _gente[i]
		if _corren:
			p.ir(nino.global_position.x - 60.0 * i, 300.0, "correr")
			if absf(p.global_position.x - x) < 100.0:
				atrapo.emit(_gente.duplicate(), absf(nino.velocity.x) > 150.0)
				juego.get_tree().create_timer(1.1).timeout.connect(func(): Ambiente.tocar(juego, "hombres_que_le_pasa", -12.0))
				_corren = false
				return
		var y := terreno.altura_en(p.global_position.x, p.global_position.y - 150.0)
		if not is_nan(y):
			p.global_position.y = y
	if _corren and not _gente.is_empty() and x - _gente[0].global_position.x > 1500.0:
		Ambiente.tocar(juego, "hombres_se_pierde", -18.0)
		_irse()   # se escapó


## Aparecen por detrás, justo fuera de la pantalla; el de la linterna alumbra hacia el niño.
func _llegar(x: float) -> void:
	for i in PERSONAS.size():
		var p := Persona.new()
		juego.add_child(p)
		p.iniciar(PERSONAS[i])
		p.global_position = Vector2(x - 1250.0 - i * 120.0, nino.global_position.y)
		p.ir(x - 1050.0 - i * 110.0, 90.0, "caminar")
		p.alumbra_a = nino.global_position
		_gente.append(p)
	Ambiente.tocar(juego, "hombres_se_quedan", -18.0)   # a lo lejos: vienen buscando


func _irse() -> void:
	for p in _gente:
		p.queue_free()
	_gente.clear()
	_corren = false
	_quieto = 0.0
	_avance = nino.global_position.x


func _animales_cerca() -> bool:
	var x := nino.global_position.x
	for m in juego.manadas:
		if not m.ida and m.miembros.any(func(p): return absf(p.global_position.x - x) < 3500.0):
			return true
	return juego.jaguar != null and juego.jaguar.ocupado()
