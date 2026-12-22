class_name NinoNadar
extends Node
## Nadar en agua honda: el dedo marca hacia dónde (adelante, abajo se hunde, arriba sale). Sin
## dirección flota despacio hacia arriba. El fondo es mortal: pasado un nivel ya no puede volver
## y se ahoga. Llegando a la otra orilla sale solo. Lo prende el lugar (RioHondo).

const VEL := 205.0            # px/s nadando
const FLOTA := 26.0           # px/s que sube solo
const CUERPO := 34.0          # del punto del niño (los pies) a donde va el eje del cuerpo
const AIRE := 14.0            # con la cabeza así de cerca de la superficie, está arriba

var nino: Nino
var activo := false
var _agua: Agua
var _fondo := 330.0           # px bajo la superficie: desde ahí se lo traga
var _vel := Vector2.ZERO
var _giro := 0.0
var _saliendo := false
var _traga := 0.0
var _brazada := 0.0


func iniciar(n: Nino) -> void:
	nino = n


## Entró al agua: desde acá nada. fondo: hasta dónde se puede bajar.
func empezar(agua: Agua, fondo: float) -> void:
	if activo:
		return
	activo = true
	_agua = agua
	_fondo = fondo
	_vel = Vector2(nino.velocity.x * 0.5, minf(nino.velocity.y * 0.45, 330.0))
	_giro = 0.0
	_traga = 0.0
	_saliendo = false
	nino.trepando = true
	nino.animado.position = Vector2.ZERO


## El medio del cuerpo (lo que buscan los peces).
func cuerpo() -> Vector2:
	return nino.global_position + Vector2(0, -CUERPO)


func _physics_process(delta: float) -> void:
	if not activo or _saliendo:
		return
	if not nino.activo:                      # murió: se hunde despacio
		nino.global_position.y += 40.0 * delta
		return
	var quiere := Vector2(Input.get_axis("izquierda", "derecha"), Input.get_axis("saltar", "bajar"))
	if nino.congelado:
		quiere = Vector2.ZERO
	var hondura := cuerpo().y - _agua.superficie
	var meta := quiere.limit_length(1.0) * VEL
	if quiere.y == 0.0:
		meta.y = -FLOTA
	if hondura > _fondo:                     # el fondo se lo traga: ya no vuelve
		_traga += delta
		meta = Vector2(meta.x * 0.3, 120.0)
		if _traga > 1.1:
			nino.morir()
	_vel = _vel.lerp(meta, minf(1.0, delta * 3.2))
	var p := nino.global_position + _vel * delta
	var tope := _agua.superficie + CUERPO + AIRE
	if p.y < tope:
		p.y = tope
		_vel.y = maxf(_vel.y, 0.0)
	nino.global_position = p
	_chocar()
	_mostrar(quiere, delta)


## Las orillas y las rocas de abajo frenan: nunca las atraviesa.
func _chocar() -> void:
	var c := cuerpo()
	for d in [Vector2(46, 0), Vector2(-46, 0), Vector2(0, 26)]:
		var q := PhysicsRayQueryParameters2D.create(c, c + d)
		q.collision_mask = Nino.CAPA_SUELO
		q.exclude = [nino.get_rid()]
		var hit := nino.get_world_2d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			nino.global_position += hit.position - (c + d)
			if d.x != 0.0:
				_vel.x = 0.0


func _mostrar(quiere: Vector2, delta: float) -> void:
	var a := nino.animado
	if absf(quiere.x) > 0.1:
		nino.mirando = signf(quiere.x)
	a.mirando = nino.mirando
	a.position = Vector2(0, -CUERPO)
	var nada := quiere.length() > 0.1
	var inclina := 0.0
	if nada:
		a.poner("nadar", -1, 1.35)
		inclina = clampf(_vel.y / VEL, -1.0, 1.0) * 0.75
		if absf(quiere.x) < 0.1:
			inclina = signf(quiere.y) * 1.1
	else:
		a.poner("flotar")
	_giro = lerp_angle(_giro, inclina * nino.mirando, minf(1.0, delta * 5.0))
	a.rotation = _giro
	_brazada -= delta
	if nada and _brazada <= 0.0 and cuerpo().y - _agua.superficie < 40.0:   # cerca de arriba, salpica y abre olas
		_brazada = 0.55
		_agua.onda(nino.global_position.x + 30.0 * nino.mirando, 0.7)
		var fx := get_tree().get_first_node_in_group("efectos") as Efectos
		fx.salpicar(Vector2(nino.global_position.x + 34.0 * nino.mirando, _agua.superficie), "chica", 0.6)
		Ambiente.tocar(nino, "paso_agua", -18.0)


## Llegó a la orilla: sale solo y queda parado en `donde`.
func salir(donde: Vector2) -> void:
	if not activo or _saliendo:
		return
	_saliendo = true
	nino.mirando = signf(donde.x - nino.global_position.x)
	var a := nino.animado
	a.mirando = nino.mirando
	a.rotation = 0.0
	a.poner("nadar_orilla", 0)
	a.play("nadar_orilla")
	a.speed_scale = 1.9
	var tw := create_tween()
	tw.tween_property(nino, "global_position", Vector2(donde.x, donde.y), 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if activo:
			abortar()
			nino.velocity = Vector2.ZERO)


func abortar() -> void:
	if not activo:
		return
	activo = false
	_saliendo = false
	nino.animado.position = Vector2(0, Nino.HUNDIR)
	nino.animado.rotation = 0.0
	nino.trepando = false
