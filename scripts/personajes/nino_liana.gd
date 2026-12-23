class_name NinoLiana
extends Node
## Colgarse de una liana y balancearse. El dedo apoyado es el agarre del niño:
## - En el aire, al pasar al alcance de una liana con el dedo mantenido, se sujeta.
## - Mientras mantenga el dedo, no se suelta: puede balancearse (izquierda/derecha)
##   y subir o bajar por la liana (deslizando arriba/abajo).
## - Al soltar el dedo: si deslizó hacia un costado, salta hacia ese lado; si no, cae.
## - La base manda: colgado, el cuerpo nunca atraviesa el suelo ni los bordes del pozo.

const AGARRE := 44.0            # rango cómodo en el aire; las manos apoyan exacto sobre el tallo negro real
const IMPULSO := 0.36           # balanceo normal y realista (lo justo para tomar envión)
const MAX_AMPLITUD := 0.22      # vaivén normal (~13°), sin péndulo exagerado
const SUAVE := 0.45             # desde acá la liana frena de a poco (no rebota contra un tope)
const TOMA := 0.5               # cuánto del envión se lleva la liana al agarrarla
const DURA := 0.16              # en una liana gruesa queda esta parte del vaivén
const PIES := 136.0             # colgado de las manos, los pies quedan acá abajo
const REBOTE := 0.25            # cuánto del vaivén le queda al chocar contra la roca
const VEL_TREPA := 55.0         # px/s subiendo o bajando por la liana
const ARRIBA_MIN := 80.0        # no sube más cerca del amarre que esto
const TOPE_TREPA := 0.75        # lianas largas (amarre fuera de cuadro): sube como mucho el 25 % de abajo
const LARGA := 1000.0           # desde este largo rige el tope (las sogas cortas, como la de Kurupi, se trepan enteras)
const ESTIRA := 90.0            # a esta distancia ya estira los brazos hacia la liana

var nino: Nino
var liana: Liana = null
var estirando := false          # NinoAnim lo muestra con los brazos arriba (así se ve que la alcanza)
var trepando := false           # subiendo o bajando en este momento
var _dist := 0.0                # dónde se agarró, desde el amarre
var _ignorar := 0.0             # recién soltada: no vuelve a agarrar la misma enseguida
var _ultima: Liana = null       # la liana que acaba de soltar (otra distinta sí se puede agarrar)
var _forma := CapsuleShape2D.new()
var _trepo := false             # ya trepó en esta liana: conserva la pose de trepar
var _cuadro := 0.0              # por dónde va trepar_liana (bajando, va para atrás)
var _colgado := 0.0             # tiempo colgado (para salto con teclado)
var _sube_k := 0.0              # duración de "saltar" en teclado (corto = saltar de la liana)
var _hojas_trepa := 0.0         # distancia trepada desde las últimas hojitas sueltas


func iniciar(n: Nino) -> void:
	nino = n
	_forma.radius = 13.0            # la misma cápsula del cuerpo del niño
	_forma.height = 128.0


func colgado() -> bool:
	return liana != null


## En el aire: busca una liana al alcance de las manos. Solo se agarra si puede_tomar (dedo apoyado).
func agarrar(puede_tomar := true) -> bool:
	estirando = false
	if liana != null:
		return false
	var manos := nino.global_position + Vector2(nino.mirando * 8.0, -Nino.MANOS + 10.0)
	for l in nino.get_tree().get_nodes_in_group("lianas"):
		var lia := l as Liana
		if lia == _ultima and _ignorar > 0.0:
			continue
		var cerca: Array = lia.cercano(manos)
		var c: Vector2 = cerca[0]
		var d: float = cerca[1]
		var se_puede := d > 60.0 and d <= _limite(lia, d) + 2.0
		if se_puede and c.distance_to(manos) < ESTIRA:
			estirando = true
		if puede_tomar and c.distance_to(manos) < AGARRE and se_puede:
			_tomar(lia, lia.punto(d))
			return true
	return false


func _tomar(lia: Liana, c: Vector2) -> void:
	liana = lia
	lia.ocupada = true
	Gestos.solto_liana_dir = 0.0
	Ambiente.tocar(nino, "liana", -12.0)
	lia.sacudir(1.0, c.y)
	_dist = clampf(c.distance_to(lia.global_position), 80.0, lia.largo)
	var tangente := Vector2(-cos(lia.angulo), -sin(lia.angulo))
	lia.vel_ang = clampf(nino.velocity.dot(tangente) * TOMA / _dist, -0.35, 0.35) * (DURA if lia.dura else 1.0)
	nino.trepando = true
	_colgado = 0.0
	_sube_k = 0.0
	_hojas_trepa = 0.0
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
	if Gestos.tactil:
		if not nino.agarrando():
			var dir := Gestos.solto_liana_dir
			Gestos.solto_liana_dir = 0.0
			if dir == 0.0 and absf(e) > 0.1:
				dir = signf(e)
			soltar(dir != 0.0, dir)
			return
	else:
		_colgado += delta
		var arriba := Input.is_action_pressed("saltar")
		if _colgado > 0.3 and not arriba and _sube_k > 0.0 and _sube_k < 0.2:
			soltar(true, signf(e) if absf(e) > 0.1 else nino.mirando)
			return
		_sube_k = _sube_k + delta if arriba else 0.0
	var a := liana.angulo
	var acel := -Liana.GRAVEDAD / _dist * sin(a)
	var w2 := Liana.GRAVEDAD / _dist
	var amplitud := sqrt(a * a + liana.vel_ang * liana.vel_ang / w2)
	var vaiven := DURA if liana.dura else 1.0
	if absf(e) > 0.1 and amplitud < MAX_AMPLITUD * vaiven and e * liana.vel_ang <= 0.06:
		acel -= e * IMPULSO * vaiven
	if absf(a) > SUAVE:
		acel -= signf(a) * 12.0 * (absf(a) - SUAVE)
	liana.vel_ang = (liana.vel_ang + acel * delta) * (1.0 - 0.03 * delta)
	_mover(delta)
	_trepar(delta)
	nino.animado.mirando = nino.mirando
	if _trepo and nino.animado.cantidad("trepar_liana") > 0:
		nino.animado.poner("trepar_liana", posmod(int(_cuadro), nino.animado.cantidad("trepar_liana")))
	else:
		nino.animado.poner("colgado", int(Time.get_ticks_msec() / 66.0) % nino.animado.cantidad("colgado"))
	nino.animado.rotation = liana.angulo * 0.5
	nino.global_position = liana.punto(_dist) - (nino.animado.mano() - nino.animado.position).rotated(nino.animado.rotation)


## Manteniendo el dedo: deslizar arriba sube por la liana; deslizar abajo baja.
func _trepar(delta: float) -> void:
	var arriba := Input.is_action_pressed("saltar")
	var abajo := Input.is_action_pressed("bajar")
	var paso := -1.0 if arriba else (1.0 if abajo else 0.0)
	trepando = false
	if paso == 0.0:
		return
	var tope := ARRIBA_MIN
	if liana.largo >= LARGA:
		tope = minf(liana.largo * TOPE_TREPA, _dist)  # si se agarró más arriba, no sube más
	var d := clampf(_dist + paso * VEL_TREPA * delta, tope, liana.largo)
	if paso > 0.0 and _choca(_pies(liana, d, liana.angulo)):
		return
	trepando = d != _dist
	_dist = d
	if trepando:
		_trepo = true
		_hojas_trepa += absf(paso * VEL_TREPA * delta)
		if _hojas_trepa >= 110.0:
			_hojas_trepa = 0.0
			liana.sacudir(0.45, liana.punto(_dist).y)
		if nino.animado.cantidad("trepar_liana") > 0:
			_cuadro -= paso * nino.animado.fps("trepar_liana") * delta


func _mover(delta: float) -> void:
	var angulo := liana.angulo + liana.vel_ang * delta
	var dist := _dist
	if _choca(_pies(liana, dist, angulo)) and not _choca(_pies(liana, dist, liana.angulo)):
		if absf(liana.vel_ang) > 0.06:
			Ambiente.tocar(nino, "aterrizar", -24.0, 1.3)
		liana.vel_ang = -liana.vel_ang * REBOTE
		return
	liana.angulo = angulo
	_dist = dist


func _limite(lia: Liana, dist: float) -> float:
	var d := dist
	while d > 120.0:
		var libre := true
		for k in 5:
			if _choca(_pies(lia, d, lerpf(-0.18, 0.18, k / 4.0))):
				libre = false
				break
		if libre:
			return d
		d -= 15.0
	return d


func _pies(lia: Liana, dist: float, angulo: float) -> Vector2:
	return lia.global_position + Vector2(-sin(angulo), cos(angulo)) * dist + Vector2(0, PIES)


func _choca(pies: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _forma
	q.transform = Transform2D(0.0, pies + Vector2(0, -64))
	q.collision_mask = Nino.CAPA_SUELO
	q.exclude = [nino.get_rid()]
	for r in nino.get_world_2d().direct_space_state.intersect_shape(q, 6):
		if r.collider is StaticBody2D:
			return true
	return false


## Se suelta: si saltando + dir, salta hacia ese costado; si no, se deja caer con el balanceo.
func soltar(saltando: bool, dir := 0.0) -> void:
	if liana == null:
		return
	var tangente := Vector2(-cos(liana.angulo), -sin(liana.angulo))
	var v := tangente * liana.vel_ang * _dist
	liana.ocupada = false
	_ultima = liana
	liana = null
	trepando = false
	_trepo = false
	_ignorar = 0.28
	nino.animado.rotation = 0.0
	nino.animado.position.y = Nino.HUNDIR
	nino.global_position += Vector2(0, 136.0)
	nino.trepando = false
	v = v.limit_length(440.0)
	# Con teclado, si la liana llevaba balanceo claro aprovecha ese envión para saltar; con los dedos, soltar todo es caer
	if not Gestos.tactil and not saltando and absf(v.x) > 75.0:
		saltando = true
		dir = signf(v.x)
	if saltando and dir != 0.0:
		nino.mirando = dir
		# Mismo impulso y alcance real que corriendo + saltar (y nino.gd conserva la inercia en el aire)
		var vx := clampf(v.x + dir * Nino.CORRER, -440.0, 440.0)
		if vx * dir < Nino.CORRER:
			vx = dir * Nino.CORRER
		nino.velocity = Vector2(vx, Nino.SALTO)
	else:
		nino.velocity = v + (Vector2(0, Nino.SALTO * 0.85) if saltando else Vector2.ZERO)
		if absf(nino.velocity.x) > 10.0:
			nino.mirando = signf(nino.velocity.x)


func abortar() -> void:
	if liana:
		soltar(false)
