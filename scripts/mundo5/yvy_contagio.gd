class_name YvyContagio
extends RefCounted
## El niño quemó a uno: corre desesperado, y solo se prenden los que él alcanza (los toca), y los que alcanzan esos. Los demás se
## asustan y escapan, unos a la izquierda y otros a la derecha. Por donde pasa uno ardiendo, y donde cae, el fuego salta a las
## matas (Incendio.brote). Unos pocos salen ardiendo detrás del niño, hasta el agua.

const ARDE_VEL := 345.0
const ASUSTADO := 185.0        # más lento que el que arde: siempre lo alcanza
const TOCA := 58.0             # tan cerca se tocan...
const TARDA := 0.16            # ... y en este rato se prende
const DEJA := 0.8              # s que arde antes de prender las matas que roza
const SIGUEN := 4              # los que lo siguen
const VEL_SIGUEN := 296.0      # el niño corre a 330

var _bichos: Array[YvyPora]
var _nino: Nino
var _incendio: Incendio
var _agua_x := 0.0
var _de := {}                  # por bicho: {rumbo, cambia (s), arde (s, -1 si no), cerca (s tocando a uno que arde), dura, sigue}
var _siguen := 0


func _init(bichos: Array[YvyPora], n: Nino, incendio: Incendio, agua_x: float) -> void:
	_bichos = bichos
	_nino = n
	_incendio = incendio
	_agua_x = agua_x
	for i in bichos.size():
		_de[bichos[i]] = {"rumbo": 1.0 if i % 2 == 0 else -1.0, "cambia": 0.0, "arde": -1.0, "cerca": 0.0, "miro": false,
				"dura": randf_range(2.8, 4.8), "sigue": false, "meta": agua_x + 30.0 + fposmod(i * 57.0, 190.0)}


func prender(b: YvyPora) -> void:
	var d: Dictionary = _de[b]
	if d["arde"] >= 0.0:
		return
	d["arde"] = 0.0
	d["cambia"] = 0.0
	b.arder()
	Ambiente.tocar(b, "fuego", -8.0, randf_range(1.1, 1.35))


func ardiendo(b: YvyPora) -> bool:
	return _de[b]["arde"] >= 0.0


func paso(delta: float) -> void:
	for b in _bichos:
		var d: Dictionary = _de[b]
		if b.es_arbusto():
			b.levantarse(1.0 if b.position.x > _nino.global_position.x else -1.0)
		if b.estado != YvyPora.Estado.CORRE:
			continue
		if ardiendo(b):
			_quemandose(b, d, delta)
		else:
			_asustado(b, d, delta)


func _quemandose(b: YvyPora, d: Dictionary, delta: float) -> void:
	d["arde"] += delta
	var x := _nino.global_position.x
	if d["arde"] > DEJA and b.position.x < x - 150.0:      # roza las matas y las prende
		_incendio.brote(b.position.x)
	if d["sigue"]:                               # arde detrás de él, hasta el agua
		b.correr(1.0, VEL_SIGUEN, -INF, d["meta"], delta)
		if b.position.x >= d["meta"] - 1.0 or d["arde"] > 9.0:
			b.caer()
		return
	d["cambia"] -= delta
	if d["cambia"] <= 0.0:                       # va y viene, a ciegas: se lleva por delante al que tenga cerca
		d["cambia"] = randf_range(0.5, 1.0)
		var otro := _sin_prender(b.position.x)
		d["rumbo"] = signf(otro.position.x - b.position.x + 0.01) if otro else -d["rumbo"]
	b.correr(d["rumbo"], ARDE_VEL, x - 900.0, minf(x + 760.0, _agua_x - 60.0), delta)
	if d["arde"] > 1.2 and _siguen < SIGUEN and b.position.x < x - 120.0 and _incendio.arde():
		d["sigue"] = true
		_siguen += 1
	elif d["arde"] > d["dura"]:
		b.caer()
		_incendio.brote(b.position.x)


func _asustado(b: YvyPora, d: Dictionary, delta: float) -> void:
	var peor: YvyPora = null
	for o in _bichos:
		if ardiendo(o) and o.estado == YvyPora.Estado.CORRE and (peor == null or absf(o.position.x - b.position.x) < absf(peor.position.x - b.position.x)):
			peor = o
	var lejos := b.position.x - peor.position.x if peor else INF
	d["cerca"] = d["cerca"] + delta if absf(lejos) < TOCA or _incendio.cerca(b.position.x, 40.0) else 0.0
	if d["cerca"] > TARDA:
		prender(b)
		return
	d["cambia"] -= delta
	if d["cambia"] <= 0.0:                       # del susto cada uno sale para cualquier lado; después, lejos del fuego
		d["cambia"] = randf_range(0.7, 1.3)
		d["rumbo"] = signf(lejos + 0.01) if d["miro"] and peor else d["rumbo"]
		d["miro"] = true
	b.correr(d["rumbo"], ASUSTADO, _nino.global_position.x - 900.0, _agua_x - 60.0, delta)


func _sin_prender(x: float) -> YvyPora:
	var r: YvyPora = null
	for b in _bichos:
		if not ardiendo(b) and (r == null or absf(b.position.x - x) < absf(r.position.x - x)):
			r = b
	return r
