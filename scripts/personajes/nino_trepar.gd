class_name NinoTrepar
extends Node
## Trepar bordes altos y bajar bordes/acantilados. Misma regla que las ramas:
## - Agarrarse: saltar hacia un borde y mantener el dedo -> queda colgado sin subir solo.
## - Subir: desde colgado, deslizar hacia arriba -> sube al borde y queda arriba.
## - Soltarse: desde colgado, soltar el dedo -> cae.
## - Bajar: en el borde, deslizar abajo y soltar -> baja y cae; mantener -> baja y queda colgado.
##   Si en esa pared cuelga una liana que se escala, baja y queda sujeto a ella (no cae).

const MIN_BORDE := 55.0        # más bajo que esto no se trepa: se pasa saltando
const PEGADO := 10.0           # px que el dibujo se mete en la pared al colgarse: se ve agarrado
const VENTANA := 28.0          # el borde, entre las manos estiradas (más este margen) y la rodilla
const DESDE_LIANA := 45.0       # escalando, la liana cuelga separada de la pared: el borde se busca esto más allá
const BAJAR_MIN := 80.0        # escalones más bajos se bajan caminando

var nino: Nino
var _secuencia: Array = []
var _cuadros_subir: Array = []
var _t := 0.0
var _esquina := Vector2.ZERO
var _mirar := 1.0
var _colgado := false
var _ignorar := 0.0            # recién soltado: no se re-agarra al instante
var _corrido := Vector2.ZERO   # viene de una liana: el dibujo se arrima al borde de a poco, sin saltar
var _al_terminar: Callable
var _anim := "subir"           # la animación de la secuencia


func iniciar(n: Nino) -> void:
	nino = n


func colgado() -> bool:
	return _colgado


## Colgado del borde o pasando por encima de él.
func en_el_borde() -> bool:
	return _colgado or not _secuencia.is_empty()


## La altura de los pies: cuelgan por debajo del borde del que se agarra.
func pies_y() -> float:
	return _esquina.y + nino.animado.pies_en(_anim, nino.animado.frame)


## En el aire: si las manos llegan al borde de delante, se agarra y queda colgado
## (o sube directo si viene de una liana de ladera con directo = true).
func agarrar(dir: float, anim := "subir", directo := false) -> bool:
	if not directo and _ignorar > 0.0:
		return false
	if not nino.animado.tiene(anim) or not _secuencia.is_empty() or _colgado:
		return false
	_anim = anim
	return _probar_subir(dir, directo)


## Deslizar abajo en un borde: baja por el borde (suelta si levantó el dedo, queda colgado si mantiene).
func bajar(dir: float) -> bool:
	_anim = "subir"
	return nino.is_on_floor() and _secuencia.is_empty() and not _colgado and nino.animado.tiene("subir") and _probar_bajar(dir)


## Escalando llegó arriba: pasa solo por encima del borde. Las manos salen de donde estaban.
func pasar_borde(dir: float) -> bool:
	var manos := nino.global_position + nino.animado.mano()
	if not agarrar(dir, "subir", true):
		return false
	nino.animado.position = Vector2.ZERO
	_corrido = manos - nino.global_position - nino.animado.mano()
	nino.animado.position = _corrido
	return true


func _probar_subir(dir: float, directo: bool) -> bool:
	var p := nino.global_position
	var manos := p.y - Nino.MANOS
	var lejos := DESDE_LIANA if directo else 0.0
	var frente := p.x + dir * (40.0 + lejos)
	var borde := _rayo(Vector2(frente, manos - VENTANA), Vector2(frente, p.y - MIN_BORDE))
	if borde.is_empty() or borde.normal.y > -0.6:
		return false
	var cara := {}
	for baja in ([10, 20, 30, 40] if directo else [10]):   # desde una liana, el borde puede ser redondeado
		cara = _rayo(Vector2(p.x, borde.position.y + baja), Vector2(p.x + dir * (70.0 + lejos), borde.position.y + baja))
		if not cara.is_empty() and absf(cara.normal.x) >= 0.5:
			break
	if cara.is_empty() or absf(cara.normal.x) < 0.5:
		return false   # una loma suave no es un borde: se sube caminando
	var esquina := Vector2(cara.position.x, borde.position.y)
	if directo:
		var lomo := _rayo(esquina + Vector2(dir * 8.0, -12.0), esquina + Vector2(dir * 8.0, 50.0))
		if not lomo.is_empty():
			esquina.y = lomo.position.y
	var suelo := _rayo(p + Vector2(0, -4), p + Vector2(0, 600))
	var abajo: float = minf(suelo.position.y if not suelo.is_empty() else p.y, _superficie(p.x))   # sobre el agua, desde la superficie: de una orilla al ras no se agarra, cae al agua
	if abajo - esquina.y < MIN_BORDE:
		return false
	if not _rayo(esquina + Vector2(dir * 24, -40), esquina + Vector2(dir * 24, -150)).is_empty():
		return false   # no hay lugar arriba
	var cuadros := []
	for i: int in nino.animado.orden(_anim):
		if cuadros.is_empty() and esquina.y + nino.animado.pies_en(_anim, i) > abajo + 4.0:
			continue
		cuadros.append(i)
	if cuadros.is_empty():
		cuadros = [nino.animado.cantidad(_anim) - 1]
	_esquina = esquina
	_mirar = dir
	_cuadros_subir = cuadros
	if directo:
		_empezar(esquina, dir, cuadros, _al_subir)
	else:
		_quedar_colgado(esquina, dir, cuadros[0])
	return true


func _probar_bajar(dir: float) -> bool:
	var p := nino.global_position
	var adelante := p.x + dir * 30.0
	if not _rayo(Vector2(adelante, p.y - 10), Vector2(adelante, p.y + BAJAR_MIN)).is_empty():
		return false   # todavía hay suelo adelante o es un escalón bajo
	if _superficie(adelante) < p.y + MIN_BORDE:
		return false   # la orilla del agua no es un borde: se entra caminando
	var cara := _rayo(Vector2(adelante + dir * 10, p.y + 8), Vector2(p.x - dir * 10, p.y + 8))
	if cara.is_empty():
		return false
	var esquina := Vector2(cara.position.x, p.y)
	_esquina = esquina
	_mirar = -dir
	var total := nino.animado.cantidad("subir")
	_cuadros_subir = nino.animado.orden("subir")
	var rev: Array = []
	for i in range(total - 1, 0, -2):
		rev.append(i)
	if rev.is_empty():
		rev = [1]
	_empezar(esquina, -dir, rev, func():
		if nino.seguir_por_liana(esquina, -dir):   # hay una liana en la pared: baja por ella, sin soltarse
			return
		if nino.agarrando():
			_quedar_colgado(esquina, -dir, 0)
		else:
			_soltar_borde())
	return true


## La altura del agua en x (INF si no hay).
func _superficie(x: float) -> float:
	var esc := get_tree().get_first_node_in_group("escena") as Escena
	var agua := esc.agua_en(x) if esc else null
	return agua.superficie if agua else INF


func _al_subir() -> void:
	var f := nino.animado.fin(_anim)
	nino.global_position = _esquina + Vector2(f.x if absf(f.x) > 8.0 else _mirar * 30.0, -1.0)
	nino.velocity = Vector2.ZERO


func _quedar_colgado(esquina: Vector2, mirar: float, cuadro: int) -> void:
	_esquina = esquina
	_mirar = mirar
	_colgado = true
	_secuencia.clear()
	Gestos.subir_colgado = false
	nino.trepando = true
	nino.velocity = Vector2.ZERO
	nino.global_position = esquina + Vector2(mirar * PEGADO, 7.0)
	nino.animado.mirando = mirar
	nino.animado.position.y = 0.0
	_colision(false)
	nino.animado.poner(_anim, cuadro)


func _soltar_borde() -> void:
	_colgado = false
	_secuencia.clear()
	_ignorar = 0.35
	var pies := nino.animado.pies_en("subir", 1)
	nino.global_position = _esquina + Vector2(-_mirar * 24.0, pies)
	nino.velocity = Vector2.ZERO
	nino.animado.position.y = Nino.HUNDIR
	_colision(true)
	nino.trepando = false


func _empezar(esquina: Vector2, mirar: float, cuadros: Array, al_terminar: Callable) -> void:
	_esquina = esquina
	_mirar = mirar
	_colgado = false
	_secuencia = cuadros.duplicate()
	_t = 0.0
	_al_terminar = al_terminar
	nino.trepando = true
	nino.velocity = Vector2.ZERO
	nino.global_position = esquina + Vector2(mirar * PEGADO, 7.0)
	nino.animado.mirando = mirar
	nino.animado.position.y = 0.0
	_colision(false)
	_mostrar()


func _process(delta: float) -> void:
	_ignorar = maxf(0.0, _ignorar - delta)
	if _colgado:
		if Gestos.subir_colgado or Input.is_action_just_pressed("saltar"):
			Gestos.subir_colgado = false
			_empezar(_esquina, _mirar, _cuadros_subir, _al_subir)
		elif not nino.agarrando():
			_soltar_borde()
		return
	if _secuencia.is_empty():
		return
	if _corrido != Vector2.ZERO:
		_corrido = _corrido.move_toward(Vector2.ZERO, delta * 130.0)
		nino.animado.position = _corrido
	_t += delta
	if _secuencia.size() <= 3 and _al_terminar == _al_subir and nino.eje() * _mirar > 0.0:      # ya está arriba: si quiere correr, corre
		_secuencia.clear()
		_terminar()
		return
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
	_corrido = Vector2.ZERO
	nino.animado.position.x = 0.0
	_al_terminar.call()
	if _colgado:
		return
	_colision(true)
	if nino.escalando():
		return
	nino.animado.position.y = Nino.HUNDIR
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


func abortar() -> void:
	if not _secuencia.is_empty() or _colgado:
		_secuencia.clear()
		_colgado = false
		_corrido = Vector2.ZERO
		nino.animado.position.x = 0.0
		nino.animado.position.y = Nino.HUNDIR
		_colision(true)
		nino.trepando = false
