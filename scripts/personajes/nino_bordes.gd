class_name NinoBordes
extends RefCounted
## Dos cosas de los bordes:
## - Nunca queda parado sostenido por un dedo: si se detiene con el cuerpo fuera
##   del borde, da un pasito atrás hasta pisar firme.
## - Si choca corriendo contra algo bajo (un tronco, una piedra), trastabilla.

const PASITO := 140.0       # px/s con que vuelve a pisar firme
const LADO := 14.0          # dónde busca suelo a cada lado del cuerpo
const PIE := 16.0           # el pie de adelante, desde el centro

var n: Nino
var _espera := 0.0
var _subio := 0.0            # acaba de subir un escaloncito (una vez, sin temblar)


func _init(nino: Nino) -> void:
	n = nino


func revisar(eje: float, iba_rapido: bool, delta: float) -> void:
	_espera = maxf(0.0, _espera - delta)
	_subio = maxf(0.0, _subio - delta)
	if not n.is_on_floor():
		return
	var p := n.global_position
	# quieto: el pie de adelante también tiene que pisar firme
	if absf(eje) < 0.1 and absf(n.velocity.x) < 20.0 and not (_pisa(p.x, p.y) and _pisa(p.x + n.mirando * PIE, p.y)):
		var lado := -n.mirando if _pisa(p.x - n.mirando * LADO, p.y) else (n.mirando if _pisa(p.x + n.mirando * LADO * 2.0, p.y) else 0.0)
		n.global_position.x += lado * PASITO * delta
	# trabado contra un escaloncito (una esquina del suelo de hasta ~20 px, o cayó justo en un
	# borde un poco más alto): lo sube solo, nunca frena como una pared invisible
	if _subio <= 0.0 and absf(eje) > 0.1 and absf(n.velocity.x) < 20.0 and (n.is_on_wall() or not _pisa(p.x, p.y)):
		var escalon := _rayo(Vector2(p.x + signf(eje) * LADO * 2.0, p.y - 22.0), Vector2(p.x + signf(eje) * LADO * 2.0, p.y + 2.0))
		if not escalon.is_empty() and p.y - escalon.position.y > 2.0:
			n.global_position = Vector2(p.x + signf(eje) * 10.0, escalon.position.y - 1.0)
			_subio = 0.4
	if iba_rapido and n.is_on_wall() and _espera <= 0.0:
		var dir := n.mirando
		var rodilla := _rayo(p + Vector2(0, -22), p + Vector2(dir * 40, -22))
		var pecho := _rayo(p + Vector2(0, -85), p + Vector2(dir * 40, -85))
		if not rodilla.is_empty() and pecho.is_empty():
			n.golpe = 0.7
			n.lento = Nino.TRASTABILLA
			n.velocity.x = -dir * 40.0
			n.aterrizo.emit(p, 0.6)
			_espera = 1.5


func _pisa(x: float, y: float) -> bool:
	return not _rayo(Vector2(x, y - 6), Vector2(x, y + 20)).is_empty()


func _rayo(desde: Vector2, hasta: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(desde, hasta)
	q.exclude = [n.get_rid()]
	q.collision_mask = Nino.CAPA_SUELO | Nino.CAPA_RAMAS
	return n.get_world_2d().direct_space_state.intersect_ray(q)
