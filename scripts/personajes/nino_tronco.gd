class_name NinoTronco
extends Node
## Trepar una palmera abrazado al tronco, de a poco (Climbing_1 de Mixamo).
## - Doble toque al pie, o saltar contra el tronco manteniendo el dedo: se agarra.
## - Deslizar arriba o abajo y mantener: sube o baja. Soltar el dedo: queda quieto, abrazado.
## - Deslizar a un costado: se suelta y salta hacia ese lado.
## - Deslizar abajo y soltar enseguida: se suelta, salvo que la caída lo mate.
## Las manos no patinan: el cuerpo sube lo que sube el dibujo en cada cuadro ("sube" en anim.json).

const ANIM := "trepar_tronco"
const PIES := 100.0            # de las manos a los pies
const VELOCIDAD := 1.25        # del ritmo natural de la animación, subiendo...
const PAUSA := 2.0             # entre brazada y brazada no se queda esperando: esos cuadros pasan rápido
const BAJANDO := 1.5           # ... y bajando
const MANTENER := 0.2          # s apretado para que "abajo" sea bajar y no soltarse
const HUNDE_MANO := 5.0        # px que las manos entran en el dibujo del tronco

var nino: Nino
var activo := false
var _tronco: TroncoTrepable
var _lado := 1.0               # hacia dónde mira: el tronco le queda de ese lado
var _cuadro := 0.0
var _base := 0.0               # altura de las manos al empezar esta brazada
var _baja := 0.0
var _suelto := false           # ya soltó el costado con el que llegó corriendo
var _ignorar := 0.0
var _sube: Array[float] = []   # cuánto subió en cada cuadro (px de pantalla)
var _brazada := 0.0            # cuánto sube en la vuelta entera


func iniciar(n: Nino) -> void:
	nino = n
	var cfg: Dictionary = n.animado.datos.get(ANIM, {})
	for s in cfg.get("sube", []):
		_sube.append(float(s) * float(cfg["escala"]))
	if not _sube.is_empty():
		_brazada = _sube[-1] + _sube[1]


func agarrar(alcance := 44.0) -> bool:
	if activo or _ignorar > 0.0 or _sube.is_empty():
		return false
	var p := nino.global_position
	for t: TroncoTrepable in nino.get_tree().get_nodes_in_group("troncos"):
		var manos := p.y - PIES
		if manos < t.arriba() or manos > t.abajo():
			continue
		var dx: float = t.en(manos)[0] - p.x
		if absf(dx) > alcance:
			continue
		_tronco = t
		_lado = signf(dx) if absf(dx) > 6.0 else nino.mirando
		activo = true
		_cuadro = 0.0
		_base = manos
		_baja = 0.0
		_suelto = false
		nino.trepando = true
		nino.velocity = Vector2.ZERO
		nino.mirando = _lado
		Ambiente.tocar(nino, "rama_cruje", -22.0, 1.2)
		_mostrar()
		return true
	return false


func _manos() -> float:
	return _base - _sube[int(_cuadro)]


func _physics_process(delta: float) -> void:
	_ignorar = maxf(0.0, _ignorar - delta)
	if not activo:
		return
	var e := Input.get_axis("izquierda", "derecha")
	if absf(e) < 0.3:
		_suelto = true
	elif _suelto:
		_soltar(signf(e))
		return
	var arriba := Input.is_action_pressed("saltar")
	var abajo := Input.is_action_pressed("bajar")
	if not abajo and _baja > 0.0 and _baja < MANTENER and _piso() - nino.global_position.y < Nino.CAIDA_ALTA - 20.0:
		_soltar(0.0)
		return
	_baja = _baja + delta if abajo and not arriba else 0.0
	if arriba:
		_mover(VELOCIDAD * delta)
	elif _baja >= MANTENER:
		_mover(-BAJANDO * delta)
	if activo:
		_mostrar()


func _mover(cuanto: float) -> void:
	var antes := [_cuadro, _base]
	var i := int(_cuadro)
	var quieto := cuanto > 0.0 and i + 1 < _sube.size() and _sube[i + 1] - _sube[i] < 1.5
	_cuadro += cuanto * nino.animado.fps(ANIM) * (PAUSA / VELOCIDAD if quieto else 1.0)
	if _cuadro >= _sube.size():
		_cuadro -= _sube.size()
		_base -= _brazada
		Ambiente.tocar(nino, "hojas", -26.0, 1.3)
	elif _cuadro < 0.0:
		_cuadro += _sube.size()
		_base += _brazada
	if _manos() < _tronco.arriba():              # la copa: hasta acá
		_cuadro = antes[0]
		_base = antes[1]
	elif cuanto < 0.0 and _manos() + PIES >= _piso():
		_terminar(Vector2(_pie_x(), _piso()))


func _mostrar() -> void:
	var y := _manos()
	var t := _tronco.en(y)
	nino.global_position = Vector2(t[0] - _lado * _tronco.medio, y + PIES)
	var a := nino.animado
	a.mirando = _lado
	a.rotation = t[1]
	a.poner(ANIM, int(_cuadro))
	a.position = Vector2(_lado * HUNDE_MANO, -PIES)


func _soltar(dir: float) -> void:
	_terminar(nino.global_position)
	if dir != 0.0:
		nino.mirando = dir
		nino.velocity = Vector2(dir * Nino.CORRER, Nino.SALTO)


func _terminar(pies: Vector2) -> void:
	activo = false
	_ignorar = 0.4
	nino.global_position = pies
	nino.animado.rotation = 0.0
	nino.animado.position = Vector2(0.0, Nino.HUNDIR)
	nino.velocity = Vector2.ZERO
	nino.trepando = false


## Dónde pisa al bajar: al pie del tronco (al borde de un barranco, el costado queda en el aire).
func _pie_x() -> float:
	return _tronco.en(_tronco.abajo())[0]


func _piso() -> float:
	var p := Vector2(_pie_x(), nino.global_position.y)
	var q := PhysicsRayQueryParameters2D.create(p - Vector2(0, 40.0), p + Vector2(0, 2000.0))
	q.exclude = [nino.get_rid()]
	q.collision_mask = Nino.CAPA_SUELO
	var r := nino.get_world_2d().direct_space_state.intersect_ray(q)
	return r.position.y if not r.is_empty() else INF


func abortar() -> void:
	if activo:
		_terminar(nino.global_position)
