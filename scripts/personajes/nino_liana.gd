class_name NinoLiana
extends Node
## Colgarse de una liana y balancearse. En el aire, si las manos pasan cerca de una
## liana, se agarra. Colgado es un péndulo: deslizar hacia un lado da impulso para ese
## lado; deslizar arriba se suelta y sale volando; deslizar abajo se deja caer.
## La base manda: colgado, el cuerpo nunca atraviesa el suelo ni los bordes del pozo
## (si el vaivén lo lleva contra la roca, choca y rebota), y no se agarra tan abajo que
## el vaivén lo meta en la base (se toma más arriba, subiendo las manos de a poco).
## En una liana trepable: mantener arriba sube, mantener abajo baja; un toque corto
## (arriba o abajo) se suelta igual que en las otras.

const AGARRE := 25.0            # las manos tienen que llegar al tallo (el que se ve, con su curva)
const IMPULSO := 0.28          # cuánto empuja balancearse hacia un lado (rad/s²): suave, la liana pesa
const MAX_AMPLITUD := 0.15     # el vaivén justo para cruzar: controlado, sin pasarse de largo
const SUAVE := 0.45            # desde acá la liana frena de a poco (no rebota contra un tope)
const TOMA := 0.5              # cuánto del envión se lleva la liana al agarrarla
const PIES := 136.0            # colgado de las manos, los pies quedan acá abajo
const REBOTE := 0.25           # cuánto del vaivén le queda al chocar contra la roca
const MANTENER := 0.2          # s apretado para que sea trepar (menos: un toque, se suelta)
const VEL_TREPA := 40.0        # px/s subiendo o bajando (lo que avanza la animación trepar_liana)
const ARRIBA_MIN := 80.0       # no sube más cerca del amarre que esto

var nino: Nino
var liana: Liana = null
var _dist := 0.0                # dónde se agarró, desde el amarre
var _ignorar := 0.0             # recién soltada: no la vuelve a agarrar enseguida
var _colgado := 0.0             # cuánto hace que se agarró (al principio no se suelta)
var _forma := CapsuleShape2D.new()
var _sube := 0.0                # cuánto hace que mantiene arriba / abajo (liana trepable)
var _baja := 0.0
var trepando := false           # subiendo o bajando en este momento
var _trepo := false             # ya trepó en esta liana: queda en la pose de trepar (sin saltar de una animación a otra)
var _cuadro := 0.0              # por dónde va trepar_liana (bajando, va para atrás)


func iniciar(n: Nino) -> void:
	nino = n
	_forma.radius = 13.0            # la misma cápsula del cuerpo del niño
	_forma.height = 128.0


func colgado() -> bool:
	return liana != null


const ESTIRA := 90.0             # a esta distancia ya estira los brazos hacia la liana
var estirando := false          # NinoAnim lo muestra con los brazos arriba (así se ve que la alcanza)


## En el aire: busca una liana al alcance de las manos. true si se agarró.
func agarrar() -> bool:
	estirando = false
	if _ignorar > 0.0 or liana != null:
		return false
	var manos := nino.global_position + Vector2(nino.mirando * 8.0, -Nino.MANOS + 10.0)
	for l in nino.get_tree().get_nodes_in_group("lianas"):
		var lia := l as Liana
		var cerca: Array = lia.cercano(manos)
		var c: Vector2 = cerca[0]
		var d: float = cerca[1]
		var se_puede := d > 60.0 and d <= _limite(lia, d) + 2.0   # más abajo, el vaivén lo mete en la roca: no se agarra
		if se_puede and c.distance_to(manos) < ESTIRA:
			estirando = true
		if c.distance_to(manos) < AGARRE and se_puede:
			_tomar(lia, lia.punto(d))
			return true
	return false


func _tomar(lia: Liana, c: Vector2) -> void:
	liana = lia
	lia.ocupada = true
	Ambiente.tocar(nino, "liana", -12.0)
	_dist = clampf(c.distance_to(lia.global_position), 80.0, lia.largo)
	# la velocidad que traía se convierte en balanceo
	var tangente := Vector2(-cos(lia.angulo), -sin(lia.angulo))
	lia.vel_ang = clampf(nino.velocity.dot(tangente) * TOMA / _dist, -0.35, 0.35)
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
	var a := liana.angulo
	var acel := -Liana.GRAVEDAD / _dist * sin(a)
	var w2 := Liana.GRAVEDAD / _dist
	var amplitud := sqrt(a * a + liana.vel_ang * liana.vel_ang / w2)   # hasta dónde llega este vaivén
	if e * liana.vel_ang < 0.0 and amplitud < MAX_AMPLITUD:   # empuja a favor: le da cuerda, hasta un tope
		acel -= e * IMPULSO
	if absf(a) > SUAVE:   # más allá cuesta cada vez más: frena suave
		acel -= signf(a) * 12.0 * (absf(a) - SUAVE)
	liana.vel_ang = (liana.vel_ang + acel * delta) * (1.0 - 0.05 * delta)
	_mover(delta)
	nino.animado.mirando = nino.mirando
	if _trepo and nino.animado.cantidad("trepar_liana") > 0:
		nino.animado.poner("trepar_liana", posmod(int(_cuadro), nino.animado.cantidad("trepar_liana")))
	else:
		nino.animado.poner("colgado", int(Time.get_ticks_msec() / 66.0) % nino.animado.cantidad("colgado"))
	nino.animado.rotation = liana.angulo * 0.5
	# las manos (no el ancla del dibujo) justo sobre el tallo: se ve agarrado
	nino.global_position = liana.punto(_dist) - (nino.animado.mano() - nino.animado.position).rotated(nino.animado.rotation)
	_colgado += delta
	if _colgado < 0.3:
		return
	if liana.trepable:
		_trepar(delta)
	elif Input.is_action_just_pressed("saltar"):
		soltar(true)
	elif Input.is_action_pressed("bajar"):
		soltar(false)


## Liana trepable: mantener sube o baja por el tallo; un toque corto se suelta.
func _trepar(delta: float) -> void:
	var arriba := Input.is_action_pressed("saltar")
	var abajo := Input.is_action_pressed("bajar")
	if not arriba and _sube > 0.0 and _sube < MANTENER:
		soltar(true)
		return
	if not abajo and _baja > 0.0 and _baja < MANTENER:
		soltar(false)
		return
	_sube = _sube + delta if arriba else 0.0
	_baja = _baja + delta if abajo and not arriba else 0.0
	var paso := -1.0 if _sube >= MANTENER else (1.0 if _baja >= MANTENER else 0.0)
	trepando = false
	if paso == 0.0:
		return
	var d := clampf(_dist + paso * VEL_TREPA * delta, ARRIBA_MIN, liana.largo)
	if paso > 0.0 and _choca(_pies(liana, d, liana.angulo)):
		return   # bajando, los pies no se meten en la base
	trepando = d != _dist
	_dist = d
	if trepando:
		_trepo = true
		_cuadro -= paso * nino.animado.fps("trepar_liana") * delta


## Avanza el vaivén (y sube las manos si hace falta) sin meter el cuerpo en la base:
## si el paso lo lleva contra el suelo o la roca, no avanza y rebota para el otro lado.
## Si ya estaba tocando (recién agarrado contra un borde), lo deja salir.
func _mover(delta: float) -> void:
	var angulo := liana.angulo + liana.vel_ang * delta
	var dist := _dist
	if _choca(_pies(liana, dist, angulo)) and not _choca(_pies(liana, dist, liana.angulo)):
		# nunca atraviesa el borde: choca y rebota para el otro lado (no se estira)
		if absf(liana.vel_ang) > 0.06:
			Ambiente.tocar(nino, "aterrizar", -24.0, 1.3)
		liana.vel_ang = -liana.vel_ang * REBOTE
		return
	liana.angulo = angulo
	_dist = dist


## Hasta dónde puede ir agarrado: si en algún punto del vaivén los pies tocarían la base,
## se agarra más arriba (de a 15 px), nunca por debajo de lo que el vaivén deja libre.
func _limite(lia: Liana, dist: float) -> float:
	var d := dist
	while d > 120.0:
		var libre := true
		for k in 5:
			if _choca(_pies(lia, d, lerpf(-MAX_AMPLITUD, MAX_AMPLITUD, k / 4.0))):
				libre = false
				break
		if libre:
			return d
		d -= 15.0
	return d


## Dónde quedan los pies colgado a cierta distancia del amarre, con la liana en un ángulo.
func _pies(lia: Liana, dist: float, angulo: float) -> Vector2:
	return lia.global_position + Vector2(-sin(angulo), cos(angulo)) * dist + Vector2(0, PIES)


## ¿El cuerpo, con los pies acá, se mete en la base (suelo, roca, tronco)?
func _choca(pies: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _forma
	q.transform = Transform2D(0.0, pies + Vector2(0, -64))
	q.collision_mask = Nino.CAPA_SUELO
	q.exclude = [nino.get_rid()]
	for r in nino.get_world_2d().direct_space_state.intersect_shape(q, 6):
		if r.collider is StaticBody2D:   # los animales no frenan la liana
			return true
	return false


## Se suelta: con impulso (sale con la velocidad del balanceo) o dejándose caer.
func soltar(saltando: bool) -> void:
	if liana == null:
		return
	var tangente := Vector2(-cos(liana.angulo), -sin(liana.angulo))
	var v := tangente * liana.vel_ang * _dist
	liana.ocupada = false
	liana = null
	_sube = 0.0
	_baja = 0.0
	trepando = false
	_trepo = false
	_ignorar = 0.45
	nino.animado.rotation = 0.0
	nino.animado.position.y = Nino.HUNDIR
	nino.global_position += Vector2(0, 136.0)   # estaba tomado de las manos: los pies van abajo
	nino.trepando = false
	v = v.limit_length(430.0)   # soltarse nunca lanza más fuerte que un salto corriendo
	nino.velocity = v + (Vector2(0, -310) if saltando else Vector2.ZERO)
	if absf(nino.velocity.x) > 10.0:
		nino.mirando = signf(nino.velocity.x)


func abortar() -> void:
	if liana:
		soltar(false)
