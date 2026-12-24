class_name Corredor
extends Node2D
## Uno que corre detrás del niño por el suelo (Kurupí, un jaguar): sigue el relieve, salta los
## barrancos y mantiene su distancia, con su propio ritmo (se acerca, se queda, vuelve a
## acercarse). Si el niño se frena, lo alcanza: avisa con "alcanzo".

signal alcanzo(quien: Corredor)

const TOCA := 78.0

var nino: Nino
var terreno: Terreno
var animado: Animado
var deja := 330.0             # px que le deja al niño, en promedio
var vaiven := 90.0            # cuánto se acerca y se aleja
var ritmo := 0.8
var velocidad := 400.0        # a esta velocidad su animación de correr no patina
var alto_salto := 80.0
var salta := "saltar"         # animación de salto
var corriendo := false
var sentido := 1.0            # hacia dónde persigue: 1 a la derecha, -1 a la izquierda
var _t := randf() * TAU
var _vel := 0.0
var _salto := {}              # {a, b, t, dur}


func iniciar(carpeta: String, n: Nino, t: Terreno, x: float) -> void:
	nino = n
	terreno = t
	animado = Animado.new()
	animado.cargar(carpeta)
	animado.mirando = 1.0
	add_child(animado)
	z_index = 5
	poner_en(x)


func poner_en(x: float) -> void:
	_salto = {}
	_vel = 0.0
	position.x = x
	var y := terreno.apoyo(animado, x, nino.global_position.y - 420.0)
	if not is_nan(y):
		position.y = y


## Dónde vuelve a haber suelo firme yendo para allá (NAN si no hay).
static func otro_lado(t: Terreno, x: float, dir: float, desde_y: float) -> float:
	for s in range(60, 520, 20):
		var lx := x + dir * s
		if not is_nan(t.altura_en(lx, desde_y)) and not is_nan(t.altura_en(lx + dir * 30.0, desde_y)):
			return lx + dir * 40.0
	return NAN


func _physics_process(delta: float) -> void:
	if not corriendo:
		return
	_t += delta * ritmo
	var gap := (nino.global_position.x - position.x) * sentido
	if nino.activo:
		_vel = _rapidez(gap, delta)
		if _agarra(gap):
			corriendo = false
			alcanzo.emit(self)
			return
	else:
		_vel = move_toward(_vel, 0.0, 500.0 * delta)
	_vel = _tope(_vel)
	_avanzar(delta)


func _rapidez(gap: float, _delta: float) -> float:
	if nino.velocity.x * sentido < 120.0:              # se frenó o vuelve: va derecho a agarrarlo
		return 500.0
	return clampf(maxf(nino.velocity.x * sentido, 0.0) + (gap - deja - sin(_t) * vaiven) * 1.6, 0.0, 560.0)


func _agarra(gap: float) -> bool:
	return gap < TOCA and Alcance.llega(nino, position, INF, 130.0)


## Para los que andan en manada (AoAo): cuánto puede correr, si puede saltar a ese lugar y qué hace si no.
func _tope(v: float) -> float:
	return v


func _puede_saltar(_b: float) -> bool:
	return true


func _no_salta() -> void:
	_vel = 0.0


## Un cuadro hacia adelante a _vel: sigue el relieve y salta los barrancos.
func _avanzar(delta: float, dir := sentido) -> void:
	if not _salto.is_empty():
		_en_el_aire(delta)
		return
	var x := position.x + _vel * delta * dir
	var arriba := position.y - 200.0
	if is_nan(terreno.altura_en(x + 45.0 * dir, arriba)):
		var b := otro_lado(terreno, position.x, dir, arriba)
		if is_nan(b):                        # no hay otra orilla (el lago): llega hasta acá
			_vel = 0.0
		elif not _puede_saltar(b):
			_no_salta()
			return
		else:
			_salto = {"a": position, "b": Vector2(b, terreno.apoyo(animado, b, arriba)), "t": 0.0,
				"dur": clampf(absf(b - position.x) / maxf(_vel, 380.0), 0.35, 0.9)}
			return
	else:
		position.x = x
		position.y = lerpf(position.y, terreno.apoyo(animado, x, arriba), minf(1.0, delta * 18.0))
	_andar()


## Mueve las patas según lo que avanza. Una sola animación por cuadro: poner dos seguidas la reinicia y se desliza.
func _andar() -> void:
	animado.poner("correr", -1, clampf(_vel / velocidad, 0.35, 1.35))


func _en_el_aire(delta: float) -> void:
	_salto["t"] += delta
	var f := minf(1.0, _salto["t"] / _salto["dur"])
	position = (_salto["a"] as Vector2).lerp(_salto["b"], f) - Vector2(0, sin(f * PI) * alto_salto)
	animado.poner(salta, int(f * (animado.cantidad(salta) - 1) * (0.7 if salta == "saltar" else 1.0)))   # el jaguar no usa el final (echado)
	if f >= 1.0:
		_salto = {}
