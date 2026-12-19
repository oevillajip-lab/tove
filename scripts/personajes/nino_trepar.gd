class_name NinoTrepar
extends Node
## Trepar bordes altos y bajar escalones altos, como en Limbo.
## - Subir: no hay un salto especial. El niño salta siempre igual y, si en ese
##   salto sus manos llegan al borde que tiene delante, se agarra y sube.
## - Bajar (deslizar abajo y mantener): en el borde de un escalón de entre 150 y 420 px.
## Usa la animación "subir" (cuadros: agarrado, colgado, tirando, rodilla, arriba),
## alineada a la esquina del borde. Bajar es la misma secuencia al revés.

const MIN_BORDE := 55.0        # más bajo que esto no se trepa: se pasa saltando
const PEGADO := 10.0          # px que el dibujo se mete en la pared al colgarse: se ve agarrado
const VENTANA := 28.0          # el borde, entre las manos estiradas (más este margen) y la rodilla
const BAJAR_MIN := 150.0       # escalones más bajos se bajan caminando
const BAJAR_MAX := 420.0       # más profundo que esto es un pozo: se cae

var nino: Nino
var _secuencia: Array = []
var _t := 0.0
var _esquina := Vector2.ZERO
var _al_terminar: Callable
var _anim := "subir"           # la animación de la secuencia (escalando una pared: "escalar_arriba")


func iniciar(n: Nino) -> void:
	nino = n


## En el aire: si las manos llegan al borde de delante, se agarra y sube. true si empezó.
## anim: con qué animación sube (la de escalar, si viene de una pared escalable).
func agarrar(dir: float, anim := "subir") -> bool:
	if not nino.animado.tiene(anim) or not _secuencia.is_empty():
		return false
	_anim = anim
	return _probar_subir(dir)


## Deslizar abajo en un borde: se cuelga y baja. Devuelve true si empezó.
func bajar(dir: float) -> bool:
	_anim = "subir"
	return nino.is_on_floor() and nino.animado.tiene("subir") and _probar_bajar(dir)


func _probar_subir(dir: float) -> bool:
	var p := nino.global_position
	var manos := p.y - Nino.MANOS
	var frente := p.x + dir * 40.0
	var borde := _rayo(Vector2(frente, manos - VENTANA), Vector2(frente, p.y - MIN_BORDE))
	if borde.is_empty() or borde.normal.y > -0.6:
		return false
	var cara := _rayo(Vector2(p.x, borde.position.y + 10), Vector2(p.x + dir * 70, borde.position.y + 10))
	if cara.is_empty() or absf(cara.normal.x) < 0.5:
		return false   # una loma suave no es un borde: se sube caminando
	var esquina := Vector2(cara.position.x, borde.position.y)
	var suelo := _rayo(p + Vector2(0, -4), p + Vector2(0, 600))
	var abajo: float = suelo.position.y if not suelo.is_empty() else p.y
	if abajo - esquina.y < MIN_BORDE:
		return false
	if not _rayo(esquina + Vector2(dir * 24, -40), esquina + Vector2(dir * 24, -150)).is_empty():
		return false   # no hay lugar arriba
	# colgado no puede tener los pies bajo tierra: empieza en el primer cuadro que entra
	var cuadros := []
	for i in nino.animado.cantidad(_anim):
		if cuadros.is_empty() and esquina.y + nino.animado.pies_en(_anim, i) > abajo + 4.0:
			continue
		cuadros.append(i)
	if cuadros.is_empty():
		cuadros = [nino.animado.cantidad(_anim) - 1]
	_empezar(esquina, dir, cuadros, func():
		var f := nino.animado.fin(_anim)    # termina parado arriba, donde quedan sus pies
		nino.global_position = esquina + Vector2(f.x if absf(f.x) > 8.0 else dir * 30.0, -1.0)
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
	nino.global_position = esquina + Vector2(mirar * PEGADO, 7.0)   # las manos agarran el borde, el cuerpo contra la pared
	nino.animado.mirando = mirar
	nino.animado.position.y = 0.0
	_colision(false)
	_mostrar()


func _process(delta: float) -> void:
	if _secuencia.is_empty():
		return
	_t += delta
	if _t >= 1.0 / nino.animado.fps(_anim):
		_t = 0.0
		_secuencia.pop_front()
		if _secuencia.is_empty():
			_terminar()
			return
	_mostrar()


func _mostrar() -> void:
	nino.animado.poner(_anim, _secuencia[0])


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


## Lo atraparon a mitad de camino: deja todo como está, sin terminar de subir.
func abortar() -> void:
	if _secuencia.is_empty():
		return
	_secuencia.clear()
	nino.animado.position.y = Nino.HUNDIR
	_colision(true)
	nino.trepando = false
