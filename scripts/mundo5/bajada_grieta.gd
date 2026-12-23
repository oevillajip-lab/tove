class_name BajadaGrieta
extends Node2D
## Bajar por la grieta. Todo sale de una bajada medida con el niño real ("tiempos" de grieta.json, uno por escalón: los mide
## probar_mundo5c.gd --solo=medir). La piedra pasa por cada punta MARGEN segundos después: siempre se puede, nunca hay azar.
## Al principio caen piedritas, después piedras; desde el primer descanso rueda la piedra y detrás se cierra la grieta.
## En cada descanso donde se guarda, el margen vuelve a empezar entero.

signal al_fondo(roca: RocaRueda)

const MARGEN := [1.55, 1.42]             # s que la piedra va detrás: en el primer descanso y al final
const CAE := 0.36                        # s que tarda en caer un escalón
const DE_MEDIO := 0.6                    # s del medio de un descanso a su punta, arrancando de quieto
const ZAFAR := 1.55                      # s que hay para salir de abajo desde que se toca el fondo

var tramos: Array = []
var tiempos: Array = []
var salva: Array = []
var roca: RocaRueda
var activa := false
var _nino: Nino
var _o := Vector2.ZERO
var _reloj := NAN                        # el tiempo de la bajada medida; NAN: la piedra todavía no viene
var _en := -1                            # escalón donde va el niño
var _roca_en := -1
var _toco := NAN                         # cuándo tocó el fondo
var _cerrado := 0
var _tapas: Array[Polygon2D] = []
var _piedras: PiedrasQueCaen
var _espera := 0.0
var _prox := 1.0
var _rng := RandomNumberGenerator.new()


func iniciar(n: Nino, datos: Dictionary, o: Vector2) -> void:
	_nino = n
	_o = o
	tramos = datos["tramos"]
	tiempos = datos["tiempos"]
	salva = datos["salva"]
	_rng.seed = 5
	_piedras = PiedrasQueCaen.new()
	add_child(_piedras)
	roca = RocaRueda.new()
	add_child(roca)
	roca.visible = false


## Vuelve a empezar desde donde reapareció el niño.
func reponer() -> void:
	_en = _escalon()
	_reloj = NAN
	_toco = NAN
	_roca_en = -1
	_espera = 0.0
	roca.visible = false
	roca.rodar(false)
	activa = true
	_cerrar(maxi(0, _en - 2) if _en >= int(salva[0]) else 0)


func _escalon() -> int:
	var p := Vector2(_nino.global_position.x, _nino.pies_y()) - _o
	for i in tramos.size():
		var t: Array = tramos[i]
		if absf(p.y - t[2]) < 60.0 and p.x > minf(t[0], t[1]) - 40.0 and p.x < maxf(t[0], t[1]) + 40.0:
			return i
	return -1


func _physics_process(delta: float) -> void:
	if not activa or not _nino.activo:
		return
	if _nino.is_on_floor():
		var i := _escalon()
		if i >= 0 and i != _en:
			_en = i
			_piso(i)
	_caen(delta)
	if tiempos.is_empty():
		return
	if is_nan(_reloj):
		_arrancar(delta)
		return
	_reloj += delta
	_mover_roca()


func _piso(i: int) -> void:
	if tiempos.is_empty() or i == 0:
		return
	if i == int(salva[0]) + 1 and is_nan(_reloj):       # la primera vez: tiembla todo y viene
		_reloj = tiempos[i - 1] + CAE
		_sacudir(9.0, 0.8)
	elif not is_nan(_reloj) and i in salva.map(func(s): return int(s)):
		_reloj = minf(_reloj, tiempos[i - 1] + CAE)
	if i == tramos.size() - 1 and is_nan(_toco) and not is_nan(_reloj):
		_toco = _reloj


## Reapareció en un descanso: la piedra espera a que se mueva (o unos segundos).
func _arrancar(delta: float) -> void:
	if _en < int(salva[0]) or _en == int(salva[0]) and _cerrado == 0:
		return
	_espera += delta
	if _en < tramos.size() - 1 and (absf(_nino.velocity.x) > 25.0 or _espera > 2.5):
		_reloj = tiempos[_en] - DE_MEDIO
		_sacudir(9.0, 0.8)


func margen(i: int) -> float:
	var s0 := float(salva[0])
	return lerpf(MARGEN[0], MARGEN[1], clampf((i - s0) / (tramos.size() - s0), 0.0, 1.0))


## Cuándo pasa la piedra por la punta del escalón i.
func paso(i: int) -> float:
	var t: float = tiempos[i] + margen(i)
	if i == tramos.size() - 2 and not is_nan(_toco):
		return maxf(t, _toco + ZAFAR - CAE)
	return t


func _mover_roca() -> void:
	var i := maxi(_roca_en, int(salva[0]) - 1)
	while i < tramos.size() - 1 and _reloj > paso(i):
		i += 1
	if i != _roca_en:
		if _roca_en < 0:
			roca.visible = true
			roca.rodar(true)
			roca.position = _lugar(i)
		_roca_en = i
		_cerrar(maxi(0, i - 1))
	var a := _lugar(i)
	roca.llevar(a if i < tramos.size() - 2 else roca.position.lerp(a, 0.4))
	if roca.aplasta(_nino):
		roca.matar(_nino)
	if i == tramos.size() - 1 and _reloj > paso(i - 1) + CAE:
		activa = false
		roca.rodar(false)
		roca.golpe(1.0)
		_cerrar(tramos.size() - 1)
		al_fondo.emit(roca)


## La piedra en el escalón i: cae de la punta de arriba (si hay vuelta, pega contra la pared) y rueda hasta la suya.
func _lugar(i: int) -> Vector2:
	var t: Array = tramos[i]
	var ant: Array = tramos[i - 1]
	var dur := paso(i) - paso(i - 1) if i < tramos.size() - 1 else CAE + 0.4
	var s := _reloj - paso(i - 1)
	var cae := minf(CAE, dur * 0.5)
	var r := RocaRueda.RADIO
	var dir := signf(t[1] - t[0])
	var vuelta := signf(ant[1] - ant[0]) != dir
	var pega: float = t[0] + dir * r if vuelta else ant[1] + dir * 95.0
	var h: float = t[2] - ant[2]
	var f := clampf(s / cae, 0.0, 1.0)
	if f < 1.0:
		if s > cae - 0.02 and s < cae and _reloj > 0.0:
			roca.golpe(0.35)
		return _o + Vector2(lerpf(ant[1], pega, f), ant[2] - r + h * f * f)
	var g := clampf((s - cae) / maxf(0.05, dur - cae), 0.0, 1.0)
	if i == tramos.size() - 1:
		g = 0.0
	return _o + Vector2(lerpf(pega, t[1], g), t[2] - r - absf(sin(minf(1.0, g * 2.0) * PI)) * 14.0)


## La grieta se cierra detrás de la piedra: los primeros "cuantos" escalones quedan tapados.
func _cerrar(cuantos: int) -> void:
	if cuantos < _cerrado:
		for k in _tapas:
			k.queue_free()
		_tapas.clear()
		_cerrado = 0
	var de_golpe := cuantos - _cerrado > 2
	while _cerrado < cuantos:
		_tapar(tramos[_cerrado], de_golpe)
		_cerrado += 1


func _tapar(t: Array, de_golpe: bool) -> void:
	var dir := signf(t[1] - t[0])
	var largo := absf(t[1] - t[0]) + 60.0
	var pts := PackedVector2Array([Vector2(-60, 14), Vector2(-60, -330)])
	for k in 9:                                      # el frente, de roca partida
		pts.append(Vector2(largo + _rng.randf_range(-24.0, 14.0), -330.0 + 43.0 * k))
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = Color.BLACK
	p.z_index = 6
	p.position = _o + Vector2(t[0], t[2])
	p.scale = Vector2(dir, 1.0)
	add_child(p)
	_tapas.append(p)
	if not de_golpe:
		p.scale.x = dir * 0.05
		create_tween().tween_property(p, "scale:x", dir, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Lo que se desprende del techo: polvo y piedritas al principio, piedras más grandes después. No lastiman: avisan.
func _caen(delta: float) -> void:
	_prox -= delta
	if _prox > 0.0 or _en < 0:
		return
	var f := clampf(_en / float(salva[0]), 0.0, 1.0)
	_prox = lerpf(1.1, 0.5, f) * _rng.randf_range(0.7, 1.3)
	var i := mini(_en + 1, tramos.size() - 2)
	var t: Array = tramos[i]
	var x := lerpf(t[0], t[1], _rng.randf_range(0.2, 0.9))
	var techo := _o + Vector2(x, t[2] - 236.0)
	PiedrasQueCaen.polvo(self, techo, 70.0, 7, true)
	_piedras.soltar(techo, _o.y + t[2] + 6.0, _rng.randf_range(8.0, 14.0) + 20.0 * f * _rng.randf(), false, 0.0)
	if _rng.randf() < 0.35 + 0.3 * f:
		_sacudir(2.0 + 4.0 * f, 0.5)


func _sacudir(fuerza: float, s: float) -> void:
	(get_viewport().get_camera_2d() as Camara).temblar(fuerza, s)
	if fuerza > 8.0:
		Ambiente.tocar(self, "terremoto", -3.0, 0.9)
