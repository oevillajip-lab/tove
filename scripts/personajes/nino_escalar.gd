class_name NinoEscalar
extends Node
## Subir y bajar por las lianas de ladera (LianaLadera), que cuelgan de una rama al borde de la pared.
## Sin lianas no se escala: no hay paredes, rocas ni piedritas escalables (regla de Oscar).
## - Doble toque al lado de la liana (o saltar contra ella manteniendo el dedo): se agarra y queda en posición.
## - Soltar el dedo: queda quieto en la pared (no cae).
## - Deslizar arriba y mantener: sube (al llegar arriba pasa solo el borde con subir).
## - Deslizar abajo y mantener: baja (al tocar el piso se suelta solo).
## - Deslizar abajo y soltar: se suelta y cae, salvo que la caída lo mate: ahí se queda sujeto.
## - Desde arriba, deslizar abajo en el borde: baja y queda sujeto a la liana (desde_arriba).
## - Deslizar hacia atrás (lado opuesto a la pared): se suelta y salta hacia ese lado.

const VEL := 40.0
const PASO := [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3]
const MANTENER := 0.2          # s apretado para que sea bajar escalando (menos: soltarse y caer)
const PIES := 100.0            # de las manos a los pies, trepando (piernas encogidas)
const PEGADO := 16.0           # el cuerpo, a esta distancia de la cara de la pared
const SOBRE_PRESA := -6.0      # una presa que no se pisa (liana, raíz): las manos quedan sobre ella
const BAJO_PUNTA := 14.0       # px bajo la punta de la liana donde se toma al bajar del borde
const SUELTA_CERCA := 70.0     # pies a menos de esto del suelo: baja con soltar_pared

var nino: Nino
var trepar: NinoTrepar         # pasa por encima del borde al llegar arriba
var activo := false
var _dir := 1.0                # hacia la pared
var _baja := 0.0
var _moviendo := false
var _cuadro := 0.0
var _liana: LianaLadera        # la que tiene agarrada (null: roca u otra presa)
var _ignorar := 0.0            # recién saltó o soltó: no vuelve a agarrarse al instante
var _corrido := Vector2.ZERO   # viene del borde: el cuerpo se desliza hasta la liana, sin saltar
var _soltando := -1.0          # > -1: pasa la animación soltar_pared (s transcurridos)


func iniciar(n: Nino) -> void:
	nino = n


## Doble toque desde el suelo junto a una liana de ladera: se agarra y queda en posición.
func desde_el_pie() -> bool:
	return agarrar(98.0)


## En el aire manteniendo el dedo (o desde el pie): se agarra a una liana de ladera.
func agarrar(alcance := 46.0, dir := nino.mirando) -> bool:
	if activo or _ignorar > 0.0:
		return false
	var cara := _pared(nino.global_position.y, dir, 60.0, alcance)   # también si está parado delante de la liana
	if cara.is_empty() or not _pared_detras(cara.position.y, dir):
		return false
	_empezar(cara, dir)
	return true


## Bajó del borde y ahí empieza una liana: las manos pasan del borde a la liana.
func desde_arriba(esquina: Vector2, dir: float) -> bool:
	var antes := nino.global_position
	var manos := antes + nino.animado.mano()
	nino.global_position = esquina + Vector2(-dir * PEGADO, PIES + 8.0)
	var cara := _pared(nino.global_position.y, dir)
	if cara.is_empty():
		nino.global_position = antes
		return false
	nino.global_position.y = maxf(nino.global_position.y, cara.position.y + PIES + BAJO_PUNTA)   # las manos en la liana, no encima
	var firme := _pared(nino.global_position.y, dir)
	nino.mirando = dir
	_empezar(firme if not firme.is_empty() else cara, dir)
	_corrido = manos - nino.global_position - Vector2(_dir * 9.0, -PIES)
	_mostrar()
	return true


func _empezar(cara: Dictionary, dir: float) -> void:
	activo = true
	_dir = dir
	nino.mirando = dir
	_baja = 0.0
	_soltando = -1.0
	_corrido = Vector2.ZERO
	_cuadro = 0.0
	nino.trepando = true
	nino.velocity = Vector2.ZERO
	nino.global_position.x = _x_de(cara)
	_liana = cara.collider as LianaLadera
	Ambiente.tocar(nino, "liana", -14.0)
	_mostrar()


## La liana se agarra mirando hacia su pared, nunca de espaldas a ella.
func _pared_detras(y: float, dir: float) -> bool:
	var x := nino.global_position.x
	return not _rayo(Vector2(x, y), Vector2(x + dir * 130.0, y)).is_empty()


const ALCANCE := Vector2(-50.0, 60.0)   # px desde las manos (negativo: más arriba), probando cada 8 px
func _pared(pies_y: float, dir: float, atras := 60.0, alcance := 46.0) -> Dictionary:
	var x := nino.global_position.x
	for dy in range(int(ALCANCE.x), int(ALCANCE.y) + 1, 8):
		var y: float = pies_y - PIES + dy
		var r := _rayo(Vector2(x - dir * atras, y), Vector2(x + dir * alcance, y), true)
		if not r.is_empty() and absf(r.normal.x) > 0.3 and (r.collider as Node).is_in_group("escalable"):
			return r
	return {}


func _physics_process(delta: float) -> void:
	_ignorar = maxf(0.0, _ignorar - delta)
	if not activo:
		return
	if _soltando >= 0.0:
		_bajar_soltando(delta)
		return
	if _corrido != Vector2.ZERO:       # pasando del borde a la liana, las manos por la rama
		_corrido = _corrido.move_toward(Vector2.ZERO, delta * 190.0)
		_mostrar()
		return
	var e := Input.get_axis("izquierda", "derecha")
	if e * _dir < -0.5:
		_saltar_atras()
		return
	var arriba := Input.is_action_pressed("saltar")
	var abajo := Input.is_action_pressed("bajar")
	if not abajo and _baja > 0.0 and _baja < MANTENER:
		_soltar()
		return
	_baja = _baja + delta if abajo and not arriba else 0.0
	_moviendo = false
	if arriba:
		_mover(-1.0, delta)
	elif _baja >= MANTENER:
		_mover(1.0, delta)
	if activo and _soltando < 0.0:
		_mostrar()


func _mover(paso: float, delta: float) -> void:
	var y := nino.global_position.y + paso * VEL * delta
	if paso > 0.0 and _suelo_bajo() - y < 2.0:   # llegó abajo: se para y suelta
		_terminar(Vector2(nino.global_position.x - _dir * 6.0, _suelo_bajo()))
		return
	var cara := _pared(y, _dir)
	if paso < 0.0 and (cara.is_empty() or y - cara.position.y < PIES) and trepar.pasar_borde(_dir):
		activo = false
		return
	if cara.is_empty():
		return   # sin pared (o sin lugar arriba): no avanza
	if paso < 0.0 and not _rayo(Vector2(nino.global_position.x, y - PIES - 20.0), Vector2(nino.global_position.x, y - PIES - 60.0)).is_empty():
		return   # un techo encima de las manos
	nino.global_position = Vector2(_x_de(cara), y)
	_liana = cara.collider as LianaLadera
	_moviendo = true
	_cuadro -= paso * VEL * delta * PASO.size() / 48.0


func _x_de(cara: Dictionary) -> float:
	var presa := ((cara.collider as CollisionObject2D).collision_layer & Nino.CAPA_SUELO) == 0
	return cara.position.x - _dir * (SOBRE_PRESA if presa else PEGADO)


func _mostrar() -> void:
	var a := nino.animado
	a.mirando = _dir
	a.rotation = 0.0
	a.poner("escalar_arriba", PASO[posmod(int(_cuadro), PASO.size())])
	a.position = Vector2.ZERO
	a.position = Vector2(_dir * 9.0, -PIES) - a.mano() + _corrido
	if _liana:
		_liana.usar(_dir, _moviendo)
		a.position.x += _liana.corrida_en(nino.global_position.y - PIES)


## Deslizar hacia el lado opuesto a la pared: se suelta y salta hacia ese lado.
func _saltar_atras() -> void:
	_ignorar = 0.3
	_terminar(nino.global_position)
	nino.mirando = -_dir
	nino.velocity = Vector2(-_dir * 260.0, Nino.SALTO * 0.8)


## Deslizar abajo y soltar: se suelta y cae (cerca del suelo usa soltar_pared). Si la caída lo
## mataría no se suelta: para bajar hay que mantener.
func _soltar() -> void:
	if _suelo_bajo() - nino.global_position.y > Nino.CAIDA_ALTA - 20.0:
		_baja = 0.0
		return
	_ignorar = 0.3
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


func _rayo(desde: Vector2, hasta: Vector2, escalar := false) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(desde, hasta)
	q.exclude = [nino.get_rid()]
	q.collision_mask = Nino.CAPA_SUELO | (Nino.CAPA_ESCALAR if escalar else 0)
	return nino.get_world_2d().direct_space_state.intersect_ray(q)


func abortar() -> void:
	if activo:
		_terminar(nino.global_position)
