class_name YvyContagio
extends RefCounted
## El primero que se quemó corre desesperado para la derecha y prende a los que están ahí. Esos corren para la izquierda y se
## llevan por delante a los de ese lado, que no tienen tiempo de huir. Solo se prende el que otro (o el fuego del monte) TOCA.
## Por donde pasa uno ardiendo, y donde cae, el fuego salta a las matas (Incendio.brote), siempre detrás del niño.
## Unos pocos salen ardiendo detrás de él, hasta el agua: si lo alcanzan, lo matan.

const ARDE_VEL := 345.0
const ASUSTADO := {1.0: 150.0, -1.0: 95.0}      # más lentos que el que arde: siempre los alcanza
const TOCA := 58.0             # tan cerca se tocan...
const TARDA := 0.12            # ... y en este rato se prende
const DEJA := 0.8              # s que arde antes de prender las matas que roza
const SIGUEN := 4              # los que lo siguen
const VEL_SIGUEN := 296.0      # el niño corre a 330
const ALCANCE := 46.0

var _bichos: Array[YvyPora]
var _nino: Nino
var _incendio: Incendio
var _agua_x := 0.0
var _de := {}                  # por bicho: {rumbo, arde (s, -1 si no), cerca (s tocando a uno que arde), dura, sigue, meta}
var _primero: YvyPora
var _siguen := 0


func _init(bichos: Array[YvyPora], n: Nino, incendio: Incendio, agua_x: float) -> void:
	_bichos = bichos
	_nino = n
	_incendio = incendio
	_agua_x = agua_x
	for i in bichos.size():
		var lado := 1.0 if bichos[i].position.x > n.global_position.x else -1.0
		_de[bichos[i]] = {"rumbo": lado, "arde": -1.0, "cerca": 0.0, "dura": randf_range(3.4, 5.0), "sigue": false,
				"meta": agua_x + 30.0 + fposmod(i * 57.0, 190.0)}


func prender(b: YvyPora, donde: Vector2) -> void:
	var d: Dictionary = _de[b]
	if d["arde"] >= 0.0:
		return
	d["arde"] = 0.0
	if _primero == null:
		_primero = b
		d["rumbo"] = 1.0 if _bichos.any(func(o): return o != b and o.position.x > b.position.x) else -1.0
	else:
		d["rumbo"] = -1.0
	b.arder(donde)
	Ambiente.tocar(b, "fuego", -8.0, randf_range(1.1, 1.35))


func ardiendo(b: YvyPora) -> bool:
	return _de[b]["arde"] >= 0.0


func paso(delta: float) -> void:
	for b in _bichos:
		var d: Dictionary = _de[b]
		if b.es_arbusto():
			b.levantarse(d["rumbo"])
		if b.estado != YvyPora.Estado.CORRE:
			continue
		if ardiendo(b):
			_quemandose(b, d, delta)
		else:
			_asustado(b, d, delta)


func _quemandose(b: YvyPora, d: Dictionary, delta: float) -> void:
	d["arde"] += delta
	var x := _nino.global_position.x
	var atras := b.position.x < x - 150.0
	if d["arde"] > DEJA and atras:               # roza las matas y las prende
		_incendio.brote(b.position.x)
	if d["sigue"]:                               # arde detrás de él, hasta el agua
		b.correr(1.0, VEL_SIGUEN, -INF, d["meta"], delta)
		if Alcance.llega(_nino, b.position, ALCANCE, YvyPora.ALTO):
			YvyMonte.atrapar(b, b, _nino)
		elif b.position.x >= d["meta"] - 1.0 or d["arde"] > 9.0:
			b.caer()
		return
	b.correr(d["rumbo"], ARDE_VEL, x - 900.0, _agua_x - 60.0, delta)
	if d["arde"] > 1.2 and _siguen < SIGUEN and d["rumbo"] < 0.0 and b.position.x < x - 420.0 and _incendio.arde():
		d["sigue"] = true
		_siguen += 1
	elif d["arde"] > d["dura"] or b == _primero and d["arde"] > 1.0 and not _queda_alguno(b):
		b.caer()
		if atras:
			_incendio.brote(b.position.x)


## Le queda alguno por delante sin prender.
func _queda_alguno(b: YvyPora) -> bool:
	return _bichos.any(func(o): return not ardiendo(o) and o.position.x > b.position.x - 40.0)


func _asustado(b: YvyPora, d: Dictionary, delta: float) -> void:
	var lo_toca := _incendio.cerca(b.position.x, 40.0) or _bichos.any(func(o): return ardiendo(o) \
			and o.estado == YvyPora.Estado.CORRE and absf(o.position.x - b.position.x) < TOCA)
	d["cerca"] = d["cerca"] + delta if lo_toca else 0.0
	if d["cerca"] > TARDA:
		prender(b, b.global_position + Vector2(-20.0 * d["rumbo"], -75.0))      # del lado del que lo tocó
		return
	b.correr(d["rumbo"], ASUSTADO[d["rumbo"]], _nino.global_position.x - 900.0, _agua_x - 60.0, delta)
