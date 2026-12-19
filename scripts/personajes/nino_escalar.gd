class_name NinoEscalar
extends Node
## Escalar por presas: piedritas, raíces o lianas sobre la pared (plantas sin "sólido") con
## "escalable" tildado en el editor (también rocas sólidas o suelo, que se escalan enteros).
## Pasa de una presa a la siguiente si le queda al alcance de la mano (ALCANCE).
## Saltando contra una, se agarra. Mantener arriba sube, mantener abajo baja;
## arriba de todo pasa por encima del borde (escalar_arriba, con NinoTrepar).
## Un toque corto arriba salta hacia atrás, lejos de la pared; un toque corto abajo se suelta:
## cerca del suelo baja con soltar_pared, más alto se cae.

const VEL := 40.0
## Climbing.fbx. Alternar extensión y tracción antes de pasar la pierna sobre el borde.
const PASO := [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3]
const MANTENER := 0.2          # s apretado para que sea trepar (menos: un toque)
const PIES := 100.0            # de las manos a los pies, trepando (piernas encogidas)
const PEGADO := 16.0           # el cuerpo, a esta distancia de la cara de la pared
const SOBRE_PRESA := -6.0      # una presa que no se pisa (liana, raíz): las manos quedan sobre ella
const SUELTA_CERCA := 70.0     # pies a menos de esto del suelo: baja con soltar_pared

var nino: Nino
var trepar: NinoTrepar         # pasa por encima del borde al llegar arriba
var activo := false
var _dir := 1.0                # hacia la pared
var _sube := 0.0
var _baja := 0.0
var _cuadro := 0.0
var _soltando := -1.0          # > -1: pasa la animación soltar_pared (s transcurridos)
var _recien := false           # se agarró saltando: hasta soltar ese salto, no cuenta como trepar


func iniciar(n: Nino) -> void:
	nino = n


## En el aire, saltando contra una pared escalable: se agarra. true si se agarró.
func agarrar() -> bool:
	var cara := _pared(nino.global_position.y, nino.mirando, 4.0)   # solo lo que tiene delante
	if cara.is_empty():
		return false
	activo = true
	_dir = nino.mirando
	_sube = 0.0
	_baja = 0.0
	_soltando = -1.0
	_recien = true
	_cuadro = 0.0
	nino.trepando = true
	nino.velocity = Vector2.ZERO
	nino.global_position.x = _x_de(cara)
	Ambiente.tocar(nino, "liana", -14.0)
	_mostrar()
	return true


## Algo escalable delante, al alcance de las manos (de un poco arriba de ellas hasta el pecho),
## con los pies en y. {} si no hay. Así pasa de presa en presa: si la siguiente piedrita queda
## más lejos que eso, no sigue.
const ALCANCE := Vector2(-50.0, 60.0)   # px desde las manos (negativo: más arriba), probando cada 8 px
func _pared(pies_y: float, dir: float, atras := 60.0) -> Dictionary:
	var x := nino.global_position.x
	for dy in range(int(ALCANCE.x), int(ALCANCE.y) + 1, 8):
		var y: float = pies_y - PIES + dy
		var r := _rayo(Vector2(x - dir * atras, y), Vector2(x + dir * 46.0, y), true)   # trepando, desde atrás: con las manos sobre la presa ya está encima de ella
		if not r.is_empty() and absf(r.normal.x) > 0.3 and (r.collider as Node).is_in_group("escalable"):
			return r
	return {}


func _physics_process(delta: float) -> void:
	if not activo:
		return
	if _soltando >= 0.0:
		_bajar_soltando(delta)
		return
	var arriba := Input.is_action_pressed("saltar")
	var abajo := Input.is_action_pressed("bajar")
	if _recien:   # el salto con que se agarró: soltarlo no es un toque; mantenerlo, sí trepa
		_sube = _sube + delta if arriba else 0.0
		_recien = arriba and _sube < MANTENER
		if _recien or not arriba:
			return
	if not arriba and _sube > 0.0 and _sube < MANTENER:
		_saltar_atras()
		return
	if not abajo and _baja > 0.0 and _baja < MANTENER:
		_soltar()
		return
	_sube = _sube + delta if arriba else 0.0
	_baja = _baja + delta if abajo and not arriba else 0.0
	if _sube >= MANTENER:
		_mover(-1.0, delta)
	elif _baja >= MANTENER:
		_mover(1.0, delta)
	if activo and _soltando < 0.0:
		_mostrar()


func _mover(paso: float, delta: float) -> void:
	var y := nino.global_position.y + paso * VEL * delta
	if paso > 0.0 and _suelo_bajo() - y < 2.0:   # llegó abajo: se para
		_terminar(Vector2(nino.global_position.x - _dir * 6.0, _suelo_bajo()))
		return
	var cara := _pared(y, _dir)
	# La última presa puede seguir a la altura del pecho cuando las manos ya
	# superaron el borde. Si esperamos a perderla, queda por debajo de MIN_BORDE.
	if paso < 0.0 and (cara.is_empty() or y - cara.position.y < PIES) and trepar.agarrar(_dir, "escalar_arriba"):
		activo = false
		return
	if cara.is_empty():
		return   # sin pared (o sin lugar arriba): no avanza
	if paso < 0.0 and not _rayo(Vector2(nino.global_position.x, y - PIES - 20.0), Vector2(nino.global_position.x, y - PIES - 60.0)).is_empty():
		return   # un techo encima de las manos
	nino.global_position = Vector2(_x_de(cara), y)
	_cuadro -= paso * VEL * delta * PASO.size() / 48.0


## Dónde queda el niño frente a lo que agarró: pegado a una pared, o con las manos sobre la presa.
func _x_de(cara: Dictionary) -> float:
	var presa := ((cara.collider as CollisionObject2D).collision_layer & Nino.CAPA_SUELO) == 0
	return cara.position.x - _dir * (SOBRE_PRESA if presa else PEGADO)


func _mostrar() -> void:
	var a := nino.animado
	a.mirando = _dir
	a.rotation = 0.0
	a.poner("escalar_arriba", PASO[posmod(int(_cuadro), PASO.size())])
	a.position = Vector2.ZERO
	a.position = Vector2(_dir * 9.0, -PIES) - a.mano()


## Un toque arriba: salta hacia atrás, lejos de la pared (mirando para ese lado).
func _saltar_atras() -> void:
	_terminar(nino.global_position)
	nino.mirando = -_dir
	nino.velocity = Vector2(-_dir * 230.0, Nino.SALTO * 0.75)


## Un toque abajo: cerca del suelo baja con soltar_pared; más alto, se cae.
func _soltar() -> void:
	if _suelo_bajo() - nino.global_position.y < SUELTA_CERCA and nino.animado.tiene("soltar_pared"):
		_soltando = 0.0
		nino.animado.position = Vector2(0.0, -PIES)
		return
	_terminar(nino.global_position + Vector2(-_dir * 6.0, 0.0))


func _bajar_soltando(delta: float) -> void:
	_soltando += delta
	var a := nino.animado
	var n := a.cantidad("soltar_pared")
	var i := int(_soltando * a.fps("soltar_pared"))
	if i >= n:
		var f := a.fin("soltar_pared")
		_terminar(Vector2(nino.global_position.x + f.x * _dir, _suelo_bajo()))
		return
	a.mirando = _dir
	a.poner("soltar_pared", i)


func _terminar(pies: Vector2) -> void:
	activo = false
	nino.global_position = pies
	nino.animado.position = Vector2(0.0, Nino.HUNDIR)
	nino.velocity = Vector2.ZERO
	nino.trepando = false


func _suelo_bajo() -> float:
	var p := nino.global_position
	var r := _rayo(p + Vector2(-_dir * 20.0, -10.0), p + Vector2(-_dir * 20.0, 2000.0))
	return r.position.y if not r.is_empty() else INF


## escalar: también ve las lianas de la pared (que no se pisan).
func _rayo(desde: Vector2, hasta: Vector2, escalar := false) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(desde, hasta)
	q.exclude = [nino.get_rid()]
	q.collision_mask = Nino.CAPA_SUELO | (Nino.CAPA_ESCALAR if escalar else 0)
	return nino.get_world_2d().direct_space_state.intersect_ray(q)


func abortar() -> void:
	if activo:
		_terminar(nino.global_position)
