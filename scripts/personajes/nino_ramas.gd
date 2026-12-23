class_name NinoRamas
extends Node
## Colgarse de ramas y subir a ellas; bajarse de una rama.
## El dedo representa la mano del niño:
## - Agarrarse: saltar hacia una rama y mantener el dedo -> queda colgado sin subirse solo.
## - Subir: desde colgado, deslizar otra vez hacia arriba -> se sube a la rama y queda de pie.
## - Soltarse: desde colgado, soltar el dedo -> cae (a la rama de abajo si hay una).
## - Bajar: arriba de la rama, deslizar abajo -> reproduce subir_rama en reversa hasta colgarse;
##   si soltó el dedo cae a la rama de abajo, si mantiene presionado queda colgado.

enum Estado { NADA, AGARRANDO, COLGADO, SUBIENDO, BAJANDO }

const CABEZA := 95.0          # la rama tiene que estar entre la cabeza y las manos estiradas
const DURA_AGARRAR := 0.25
const DURA_SUBIR := 0.9
const DURA_BAJAR := 0.72      # subir_rama en reversa, ágil y natural

var nino: Nino
var _estado := Estado.NADA
var _t := 0.0
var _punto := Vector2.ZERO
var _desde := 2
var _rama_actual: Node = null        # la rama donde está colgado o bajando
var _rama_excepcion: Node = null     # solo ignora la rama recién soltada (cae sobre la de abajo)
var _excepcion_t := 0.0
var _ignorar_agarre := 0.0           # breve pausa tras soltarse para no re-agarrar la misma rama
var _atravesar := 0.0                # solo cuando choca de costado contra una punta de rama
var _vaiven := 0.0                   # tiempo desde que se colgó (la rama rebota)


func iniciar(n: Nino) -> void:
	nino = n


func colgado() -> bool:
	return _estado == Estado.AGARRANDO or _estado == Estado.COLGADO


## En el aire con dedo mantenido: si las manos llegan a una rama, se agarra y queda colgado.
func agarrar() -> bool:
	if _estado != Estado.NADA or _atravesar > 0.0 or _ignorar_agarre > 0.0 or not nino.animado.tiene("agarrarse"):
		return false
	var p := nino.global_position
	for dx in [0.0, nino.mirando * 30.0, -nino.mirando * 20.0]:
		var hit := _rayo(Vector2(p.x + dx, p.y - CABEZA), Vector2(p.x + dx, p.y - Nino.MANOS - 12.0))
		if not hit.is_empty() and hit.position.y < p.y - CABEZA + 2.0:
			if hit.collider == _rama_excepcion and _excepcion_t > 0.0:
				continue
			_punto = hit.position
			_rama_actual = hit.collider
			_desde = 2
			var arbol: Node = hit.collider.get_parent() if hit.collider else null
			if arbol and arbol.has_method("sacudir"):
				arbol.sacudir(_punto, 1.0)
			_empezar(Estado.AGARRANDO)
			return true
	return false


## Deslizar abajo estando arriba de una rama: reproduce subir_rama en reversa hasta quedar colgado.
func soltarse() -> void:
	if _estado == Estado.COLGADO:
		_terminar(false)
	elif nino.en_rama and _estado == Estado.NADA:
		var hit := _rayo(nino.global_position + Vector2(0, -12.0), nino.global_position + Vector2(0, 32.0))
		_punto = hit.position if not hit.is_empty() else nino.global_position
		_rama_actual = hit.collider if not hit.is_empty() else null
		_estado = Estado.BAJANDO
		_t = 0.0
		_vaiven = 0.0
		nino.trepando = true
		nino.velocity = Vector2.ZERO
		nino.global_position = _punto + Vector2(0, 7.0)
		nino.animado.position.y = 0.0
		nino.animado.mirando = nino.mirando
		var total := nino.animado.cantidad("subir_rama")
		nino.animado.poner("subir_rama", maxi(0, total - 1))
		_colision(false)


func _empezar(estado: Estado) -> void:
	_estado = estado
	_t = 0.0
	_vaiven = 0.0
	Gestos.subir_colgado = false
	nino.trepando = true
	nino.velocity = Vector2.ZERO
	nino.global_position = _punto + Vector2(0, 7.0)
	nino.animado.position.y = 0.0
	nino.animado.mirando = nino.mirando
	_colision(false)


func _process(delta: float) -> void:
	if _ignorar_agarre > 0.0:
		_ignorar_agarre = maxf(0.0, _ignorar_agarre - delta)
	if _excepcion_t > 0.0:
		_excepcion_t -= delta
		if _excepcion_t <= 0.0 and _rama_excepcion != null:
			if is_instance_valid(_rama_excepcion):
				nino.remove_collision_exception_with(_rama_excepcion)
			_rama_excepcion = null
	if _atravesar > 0.0:
		_atravesar -= delta
		if _atravesar <= 0.0:
			nino.collision_mask = Nino.CAPA_SUELO | Nino.CAPA_RAMAS
	if _estado == Estado.NADA:
		return
	_t += delta
	match _estado:
		Estado.BAJANDO:
			var total := nino.animado.cantidad("subir_rama")
			if _t >= DURA_BAJAR or total <= 1:
				if nino.agarrando():
					_empezar(Estado.COLGADO)
				else:
					_terminar(false)
				return
			var prog := clampf(_t / DURA_BAJAR, 0.0, 1.0)
			var i := clampi(int((1.0 - prog) * (total - 1)), 0, total - 1)
			nino.animado.poner("subir_rama", i)
		Estado.AGARRANDO:
			_vaiven += delta
			_aplicar_vaiven()
			if Gestos.subir_colgado or Input.is_action_just_pressed("saltar"):
				Gestos.subir_colgado = false
				_estado = Estado.SUBIENDO
				_t = 0.0
				return
			if not nino.agarrando():
				_terminar(false)
				return
			var n := nino.animado.cantidad("agarrarse")
			var i := _desde + int(_t / DURA_AGARRAR * (n - _desde))
			nino.animado.poner("agarrarse", mini(n - 1, i))
			if _t >= DURA_AGARRAR:
				_estado = Estado.COLGADO
				_t = 0.0
		Estado.COLGADO:
			_vaiven += delta
			_aplicar_vaiven()
			if Gestos.subir_colgado or Input.is_action_just_pressed("saltar"):
				Gestos.subir_colgado = false
				_estado = Estado.SUBIENDO
				_t = 0.0
				return
			if not nino.agarrando():
				_terminar(false)
				return
			var n := nino.animado.cantidad("colgado")
			var i := int(_t * nino.animado.fps("colgado")) % n
			nino.animado.poner("colgado", i)
		Estado.SUBIENDO:
			_vaiven += delta
			_aplicar_vaiven()
			if _t >= DURA_SUBIR:
				_terminar(true)
				return
			var orden := nino.animado.orden("subir_rama")
			nino.animado.poner("subir_rama", orden[mini(orden.size() - 1, int(_t / DURA_SUBIR * orden.size()))])


func _aplicar_vaiven() -> void:
	nino.animado.position.y = 5.0 * sin(_vaiven * 9.0) * exp(-_vaiven * 2.2) + 3.0 * (1.0 - exp(-_vaiven * 6.0))


func pies_y() -> float:
	if colgado():
		return _punto.y + Nino.MANOS
	return nino.global_position.y


## arriba: termina parado sobre la rama; si no, se suelta y cae (aterrizando en la rama de abajo si hay una).
func _terminar(arriba: bool) -> void:
	_estado = Estado.NADA
	nino.animado.position.y = Nino.HUNDIR
	var f := nino.animado.fin("subir_rama")
	nino.global_position = _punto + (Vector2(f.x, -2.0) if arriba else Vector2(0, 150))
	if arriba:
		var hit := _rayo(nino.global_position + Vector2(0, -40), nino.global_position + Vector2(0, 40))
		if hit:
			nino.global_position.y = hit.position.y - 2.0
		else:                                  # rama corta: queda donde puso las manos, no pasa de la punta
			nino.global_position = _punto + Vector2(0, -2.0)
	_colision(true)
	nino.trepando = false
	if not arriba:
		_ignorar_agarre = 0.25
		if _rama_actual != null and is_instance_valid(_rama_actual):
			if _rama_excepcion != null and is_instance_valid(_rama_excepcion):
				nino.remove_collision_exception_with(_rama_excepcion)
			_rama_excepcion = _rama_actual
			nino.add_collision_exception_with(_rama_excepcion)
			_excepcion_t = 0.35
		else:
			nino.collision_mask = Nino.CAPA_SUELO
			_atravesar = 0.14
	_rama_actual = null


func _colision(activa: bool) -> void:
	for c in nino.get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", not activa)


func _rayo(desde: Vector2, hasta: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(desde, hasta)
	q.collision_mask = Nino.CAPA_RAMAS
	q.hit_from_inside = true
	return nino.get_world_2d().direct_space_state.intersect_ray(q)


func atravesar(t: float) -> void:
	nino.collision_mask = Nino.CAPA_SUELO
	_atravesar = maxf(_atravesar, t)


func abortar() -> void:
	if _estado != Estado.NADA:
		_terminar(false)
