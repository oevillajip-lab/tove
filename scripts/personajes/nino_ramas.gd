class_name NinoRamas
extends Node
## Colgarse de ramas y subir a ellas; bajarse de una rama.
## Las ramas son plataformas de un solo sentido (capa Nino.CAPA_RAMAS, grupo "ramas"):
## se atraviesan desde abajo y se camina encima. Las animaciones están ancladas
## al punto de la rama donde se agarra (agarrarse, colgado, subir_rama).

const CABEZA := 95.0          # la rama tiene que estar entre la cabeza y las manos estiradas
const SECUENCIA := [["agarrarse", 0.3], ["colgado", 0.7], ["subir_rama", 1.55]]   # sin apuro

var nino: Nino
var _paso := -1
var _t := 0.0
var _punto := Vector2.ZERO
var _desde := 0
var _soltando := 0.0          # se está descolgando de la rama
var _atravesar := 0.0         # ignora las ramas un momento (para no volver a pararse)
var _vaiven := 0.0            # tiempo desde que se colgó (la rama rebota)


func iniciar(n: Nino) -> void:
	nino = n


## En el aire: si las manos llegan a una rama, se agarra y sube. Mismo salto de siempre.
func agarrar() -> bool:
	if not nino.animado.tiene("agarrarse"):
		return false
	var p := nino.global_position
	for dx in [0.0, nino.mirando * 30.0, -nino.mirando * 20.0]:
		var hit := _rayo(Vector2(p.x + dx, p.y - CABEZA), Vector2(p.x + dx, p.y - Nino.MANOS - 12.0))
		if not hit.is_empty() and hit.position.y < p.y - CABEZA + 2.0:
			_punto = hit.position
			_desde = 2      # ya está en el aire: arranca con los brazos arriba
			var arbol: Node = hit.collider.get_parent() if hit.collider else null
			if arbol and arbol.has_method("sacudir"):
				arbol.sacudir(_punto, 1.0)   # la rama recibe el peso
			_empezar()
			return true
	return false


## Deslizar abajo estando en una rama (o colgado): se suelta y cae.
func soltarse() -> void:
	if _paso == 1:
		_terminar(false)
	elif nino.en_rama and _soltando <= 0.0:   # se agacha, se cuelga y se suelta: cae poco, sin ruido
		nino.animado.poner("bajar_rama", 0)
		nino.trepando = true
		nino.velocity = Vector2.ZERO
		_soltando = 0.35


func _empezar() -> void:
	_paso = 0
	_t = 0.0
	nino.trepando = true
	nino.velocity = Vector2.ZERO
	nino.global_position = _punto + Vector2(0, 7.0)   # las manos rodean la rama, no quedan encima
	nino.animado.position.y = 0.0
	_vaiven = 0.0
	nino.animado.mirando = nino.mirando
	_colision(false)


func _process(delta: float) -> void:
	if _soltando > 0.0:
		_soltando -= delta
		if _soltando <= 0.0:
			nino.collision_mask = Nino.CAPA_SUELO
			nino.global_position.y += 150.0          # colgado de la rama, y se suelta
			nino.trepando = false
			_atravesar = 0.4
	if _atravesar > 0.0:
		_atravesar -= delta
		if _atravesar <= 0.0:
			nino.collision_mask = Nino.CAPA_SUELO | Nino.CAPA_RAMAS
	if _paso < 0:
		return
	_t += delta
	_vaiven += delta
	# la rama cede con el peso: baja un poco, rebota y se calma
	nino.animado.position.y = 5.0 * sin(_vaiven * 9.0) * exp(-_vaiven * 2.2) + 3.0 * (1.0 - exp(-_vaiven * 6.0))
	var nombre: String = SECUENCIA[_paso][0]
	var dura: float = SECUENCIA[_paso][1]
	if _paso == 1 and Input.is_action_pressed("bajar"):
		_terminar(false)
		return
	if _t >= dura:
		_t = 0.0
		_paso += 1
		if _paso >= SECUENCIA.size():
			_terminar(true)
			return
		nombre = SECUENCIA[_paso][0]
		dura = SECUENCIA[_paso][1]
	var n := nino.animado.cantidad(nombre)
	var i := int(_t / dura * n)
	if _paso == 0:
		i = _desde + int(_t / dura * (n - _desde))
	if nombre == "colgado":      # se balancea a su ritmo
		i = int(_t * nino.animado.fps(nombre)) % n
	nino.animado.poner(nombre, mini(n - 1, i))


## Dónde están los pies: colgado de la rama, cuelgan bastante más abajo que las manos.
func pies_y() -> float:
	if _paso in [0, 1]:   # agarrándose o colgado
		return _punto.y + Nino.MANOS
	return nino.global_position.y


## arriba: termina parado sobre la rama; si no, se suelta y cae.
func _terminar(arriba: bool) -> void:
	_paso = -1
	nino.animado.position.y = Nino.HUNDIR
	var f := nino.animado.fin("subir_rama")
	nino.global_position = _punto + (Vector2(f.x, -2.0) if arriba else Vector2(0, 150))
	if arriba:   # en una rama inclinada (un tronco caído): los pies justo sobre la rama, donde quedan
		var hit := _rayo(nino.global_position + Vector2(0, -40), nino.global_position + Vector2(0, 40))
		if hit:
			nino.global_position.y = hit.position.y - 2.0
	_colision(true)
	nino.trepando = false
	if not arriba:
		nino.collision_mask = Nino.CAPA_SUELO
		_atravesar = 0.4


func _colision(activa: bool) -> void:
	for c in nino.get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", not activa)


func _rayo(desde: Vector2, hasta: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(desde, hasta)
	q.collision_mask = Nino.CAPA_RAMAS
	q.hit_from_inside = true
	return nino.get_world_2d().direct_space_state.intersect_ray(q)


## Una rama baja de costado no es pared: se pasa por debajo (deja de chocar con ramas un momento).
func atravesar(t: float) -> void:
	nino.collision_mask = Nino.CAPA_SUELO
	_atravesar = maxf(_atravesar, t)


## Lo atraparon colgado: se suelta.
func abortar() -> void:
	if _paso >= 0:
		_terminar(false)
	_soltando = 0.0
