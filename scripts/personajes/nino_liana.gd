class_name NinoLiana
extends Node
## Colgarse de una liana y balancearse. En el aire, si las manos pasan cerca de una
## liana, se agarra. Colgado es un péndulo: deslizar hacia un lado da impulso para ese
## lado; deslizar arriba se suelta y sale volando; deslizar abajo se deja caer.

const AGARRE := 55.0            # distancia de las manos a la liana para agarrarla
const IMPULSO := 2.6            # cuánto empuja balancearse hacia un lado (rad/s²)
const MAX_ANG := 1.15           # no pasa de esto (≈66°)

var nino: Nino
var liana: Liana = null
var _dist := 0.0                # dónde se agarró, desde el amarre
var _ignorar := 0.0             # recién soltada: no la vuelve a agarrar enseguida
var _colgado := 0.0             # cuánto hace que se agarró (al principio no se suelta)


func iniciar(n: Nino) -> void:
	nino = n


func colgado() -> bool:
	return liana != null


## En el aire: busca una liana al alcance de las manos. true si se agarró.
func agarrar() -> bool:
	if _ignorar > 0.0 or liana != null:
		return false
	var manos := nino.global_position + Vector2(nino.mirando * 8.0, -Nino.MANOS + 10.0)
	for l in nino.get_tree().get_nodes_in_group("lianas"):
		var lia := l as Liana
		var a := lia.global_position
		var b := lia.punto(lia.largo)
		for punto in [manos, manos + Vector2(0, 45)]:   # las manos o el pecho la tocan: se agarra
			var c := Geometry2D.get_closest_point_to_segment(punto, a, b)
			if c.distance_to(punto) < AGARRE and c.distance_to(a) > 60.0:
				_tomar(lia, c)
				return true
	return false


func _tomar(lia: Liana, c: Vector2) -> void:
	liana = lia
	lia.ocupada = true
	Ambiente.tocar(nino, "liana", -12.0)
	_dist = clampf(c.distance_to(lia.global_position), 80.0, lia.largo)
	# la velocidad que traía se convierte en balanceo
	var tangente := Vector2(-cos(lia.angulo), -sin(lia.angulo))
	lia.vel_ang = nino.velocity.dot(tangente) / _dist
	nino.trepando = true
	_colgado = 0.0
	nino.velocity = Vector2.ZERO
	nino.animado.position.y = 0.0
	nino.animado.poner("colgado", 0)


func _physics_process(delta: float) -> void:
	_ignorar = maxf(0.0, _ignorar - delta)
	if liana == null:
		return
	var e := Input.get_axis("izquierda", "derecha")
	if absf(e) > 0.1:
		nino.mirando = signf(e)
	# péndulo: la gravedad lo trae al centro; el impulso suma para el lado que empuja
	var acel := -Liana.GRAVEDAD / _dist * sin(liana.angulo) - e * IMPULSO
	liana.vel_ang = (liana.vel_ang + acel * delta) * (1.0 - 0.08 * delta)
	liana.angulo = clampf(liana.angulo + liana.vel_ang * delta, -MAX_ANG, MAX_ANG)
	if absf(liana.angulo) >= MAX_ANG:
		liana.vel_ang *= -0.2
	nino.global_position = liana.punto(_dist)
	nino.animado.mirando = nino.mirando
	nino.animado.poner("colgado", int(Time.get_ticks_msec() / 66.0) % nino.animado.cantidad("colgado"))
	nino.animado.rotation = liana.angulo * 0.6
	_colgado += delta
	if _colgado < 0.3:
		return
	if Input.is_action_just_pressed("saltar"):
		soltar(true)
	elif Input.is_action_pressed("bajar"):
		soltar(false)


## Se suelta: con impulso (sale con la velocidad del balanceo) o dejándose caer.
func soltar(saltando: bool) -> void:
	if liana == null:
		return
	var tangente := Vector2(-cos(liana.angulo), -sin(liana.angulo))
	var v := tangente * liana.vel_ang * _dist
	liana.ocupada = false
	liana = null
	_ignorar = 0.45
	nino.animado.rotation = 0.0
	nino.animado.position.y = Nino.HUNDIR
	nino.global_position += Vector2(0, 136.0)   # estaba tomado de las manos: los pies van abajo
	nino.trepando = false
	nino.velocity = v * 1.1 + (Vector2(0, -330) if saltando else Vector2.ZERO)
	if absf(nino.velocity.x) > 10.0:
		nino.mirando = signf(nino.velocity.x)


func abortar() -> void:
	if liana:
		soltar(false)
