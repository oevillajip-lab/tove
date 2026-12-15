class_name NinoTrepar
extends Node
## Trepar bordes altos y bajar escalones altos, como en Limbo.
## - Subir (deslizar arriba): si delante hay un borde más alto que el salto, al alcance de las manos.
## - Bajar (deslizar abajo y mantener): en el borde de un escalón de entre 150 y 420 px.
## Usa la animación "subir" (cuadros: agarrado, colgado, tirando, rodilla, arriba),
## alineada a la esquina del borde. Bajar es la misma secuencia al revés.

const ALCANCE_MIN := 26.0      # el borde tiene que estar entre estas alturas sobre los pies
const ALCANCE_MAX := 270.0
const BAJAR_MIN := 150.0       # escalones más bajos se bajan caminando
const BAJAR_MAX := 420.0       # más profundo que esto es un pozo: se cae
const DURACION_CUADRO := 0.13

var nino: Nino
var _secuencia: Array = []
var _t := 0.0
var _esquina := Vector2.ZERO
var _al_terminar: Callable


func iniciar(n: Nino) -> void:
	nino = n


## Deslizar arriba: trepa si hay un borde al alcance. Devuelve true si empezó.
func subir(dir: float) -> bool:
	return nino.animado.tiene("subir") and _probar_subir(dir)


## Deslizar abajo en un borde: se cuelga y baja. Devuelve true si empezó.
func bajar(dir: float) -> bool:
	return nino.is_on_floor() and nino.animado.tiene("subir") and _probar_bajar(dir)


func _probar_subir(dir: float) -> bool:
	var p := nino.global_position
	var frente := p.x + dir * 50.0
	var borde := _rayo(Vector2(frente, p.y - ALCANCE_MAX), Vector2(frente, p.y - ALCANCE_MIN))
	if borde.is_empty() or borde.normal.y > -0.7:
		return false
	var cara := _rayo(Vector2(p.x, borde.position.y + 6), Vector2(p.x + dir * 100, borde.position.y + 6))
	if cara.is_empty() or absf(cara.normal.x) < 0.7:
		return false   # una loma no es un borde: se sube caminando
	var esquina := Vector2(cara.position.x, borde.position.y)
	if not _rayo(esquina + Vector2(dir * 24, -4), esquina + Vector2(dir * 24, -150)).is_empty():
		return false   # no hay lugar arriba
	_empezar(esquina, dir, [0, 1, 2, 3, 4], func():
		nino.global_position = esquina + Vector2(dir * 30, 0)
		nino.velocity = Vector2.ZERO)
	return true


func _probar_bajar(dir: float) -> bool:
	var p := nino.global_position
	var adelante := p.x + dir * 30.0
	if not _rayo(Vector2(adelante, p.y - 10), Vector2(adelante, p.y + 40)).is_empty():
		return false   # todavía hay suelo adelante
	var abajo := _rayo(Vector2(adelante + dir * 20, p.y), Vector2(adelante + dir * 20, p.y + BAJAR_MAX + 1))
	if abajo.is_empty() or abajo.position.y - p.y < BAJAR_MIN:
		return false   # pozo o escalón bajo: se cae o baja caminando
	var cara := _rayo(Vector2(adelante + dir * 10, p.y + 8), Vector2(p.x - dir * 10, p.y + 8))
	if cara.is_empty():
		return false
	var esquina := Vector2(cara.position.x, p.y)
	var colgado := nino.animado.pies_en("subir", 1)
	_empezar(esquina, -dir, [3, 2, 1], func():
		nino.global_position = esquina + Vector2(dir * 24, colgado)
		nino.velocity = Vector2.ZERO)
	return true


func _empezar(esquina: Vector2, mirar: float, cuadros: Array, al_terminar: Callable) -> void:
	_esquina = esquina
	_secuencia = cuadros
	_t = 0.0
	_al_terminar = al_terminar
	nino.trepando = true
	nino.velocity = Vector2.ZERO
	nino.global_position = esquina
	nino.animado.mirando = mirar
	nino.animado.position.y = 0.0
	_colision(false)
	_mostrar()


func _process(delta: float) -> void:
	if _secuencia.is_empty():
		return
	_t += delta
	if _t >= DURACION_CUADRO:
		_t = 0.0
		_secuencia.pop_front()
		if _secuencia.is_empty():
			_terminar()
			return
	_mostrar()


func _mostrar() -> void:
	nino.animado.poner("subir", _secuencia[0])


func _terminar() -> void:
	_al_terminar.call()
	nino.animado.position.y = Nino.HUNDIR
	_colision(true)
	nino.trepando = false


func _colision(activa: bool) -> void:
	for c in nino.get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", not activa)


func _rayo(desde: Vector2, hasta: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(desde, hasta)
	q.exclude = [nino.get_rid()]
	q.collision_mask = Nino.CAPA_SUELO   # las ramas no son bordes
	return nino.get_world_2d().direct_space_state.intersect_ray(q)
