class_name YvyContagio
extends RefCounted
## Los Yvy Póra se prenden unos a otros: el que arde corre desesperado sin saber a dónde, el que está al lado se asusta y
## escapa, unos a la izquierda y otros a la derecha, y al que alcanzan le pasan el fuego. Al rato caen y donde caen crece un
## fuego (Incendio.brote). Unos pocos salen ardiendo detrás del niño, hasta el agua.

const ARDE_VEL := 345.0
const ASUSTADO := 190.0        # más lento que el que arde: siempre lo alcanza
const PASA := 95.0             # a esta distancia le salta el fuego...
const TARDA := 0.14            # ... en este rato
const CHISPA := 0.45           # cada tanto el viento lleva una chispa al que sigue...
const VUELA := 330.0           # ... si no está más lejos que esto
const SIGUEN := 4              # los que lo siguen
const VEL_SIGUEN := 296.0      # el niño corre a 330

var _bichos: Array[YvyPora]
var _nino: Nino
var _incendio: Incendio
var _agua_x := 0.0
var _de := {}                  # por bicho: {rumbo, cambia (s), arde (s, -1 si no), cerca (s junto a uno que arde), dura, sigue}
var _siguen := 0
var _chispa := 0.6


func _init(bichos: Array[YvyPora], n: Nino, incendio: Incendio, agua_x: float) -> void:
	_bichos = bichos
	_nino = n
	_incendio = incendio
	_agua_x = agua_x
	for i in bichos.size():
		_de[bichos[i]] = {"rumbo": 1.0 if i % 2 == 0 else -1.0, "cambia": 0.0, "arde": -1.0, "cerca": 0.0, "miro": false,
				"dura": randf_range(2.6, 4.6), "sigue": false, "meta": agua_x + 30.0 + fposmod(i * 57.0, 190.0)}


func prender(b: YvyPora) -> void:
	var d: Dictionary = _de[b]
	if d["arde"] >= 0.0:
		return
	d["arde"] = 0.0
	b.arder()
	Ambiente.tocar(b, "fuego", -10.0, randf_range(1.1, 1.35))


func paso(delta: float) -> void:
	_chispa -= delta
	if _chispa <= 0.0:
		_chispa = CHISPA
		_volar()
	for b in _bichos:
		var d: Dictionary = _de[b]
		if b.es_arbusto():
			b.levantarse(1.0 if b.position.x > _nino.global_position.x else -1.0)
		if b.estado != YvyPora.Estado.CORRE:
			continue
		if d["arde"] >= 0.0:
			_quemandose(b, d, delta)
		else:
			_asustado(b, d, delta)


func _quemandose(b: YvyPora, d: Dictionary, delta: float) -> void:
	d["arde"] += delta
	var x := _nino.global_position.x
	if d["sigue"]:                               # arde detrás de él, hasta el agua
		b.correr(1.0, VEL_SIGUEN, -INF, d["meta"], delta)
		if b.position.x >= d["meta"] - 1.0 or d["arde"] > 9.0:
			b.caer()
		return
	d["cambia"] -= delta
	if d["cambia"] <= 0.0:                       # va y viene: se tira encima del que tenga cerca, o para cualquier lado
		d["cambia"] = randf_range(0.5, 1.1)
		var otro := _sin_prender(b.position.x)
		d["rumbo"] = signf(otro.position.x - b.position.x + 0.01) if otro else -d["rumbo"]
	b.correr(d["rumbo"], ARDE_VEL, x - 900.0, minf(x + 760.0, _agua_x - 60.0), delta)
	if d["arde"] > 1.2 and _siguen < SIGUEN and b.position.x < x - 120.0 and x > _incendio.nace + 260.0:
		d["sigue"] = true
		_siguen += 1
	elif d["arde"] > d["dura"]:
		b.caer()
		_incendio.brote(b.position.x)


func _asustado(b: YvyPora, d: Dictionary, delta: float) -> void:
	var peor: YvyPora = null
	for o in _bichos:
		if _de[o]["arde"] >= 0.0 and o.estado == YvyPora.Estado.CORRE and (peor == null or absf(o.position.x - b.position.x) < absf(peor.position.x - b.position.x)):
			peor = o
	if peor == null:
		if b.position.x < _incendio.x + 40.0:    # nadie lo alcanzó: lo agarran las llamas
			prender(b)
		return
	var lejos := b.position.x - peor.position.x
	if absf(lejos) < PASA:
		d["cerca"] += delta
		if d["cerca"] > TARDA:
			prender(b)
			return
	d["cambia"] -= delta
	if d["cambia"] <= 0.0:                       # del susto cada uno sale para cualquier lado; después, lejos del fuego
		d["cambia"] = randf_range(0.7, 1.3)
		d["rumbo"] = signf(lejos + 0.01) if d["miro"] else d["rumbo"]
		d["miro"] = true
	b.correr(d["rumbo"], ASUSTADO, _nino.global_position.x - 900.0, _agua_x - 60.0, delta)


## El viento sopla hacia adelante: la chispa salta del que arde al primero que tenga a la derecha.
func _volar() -> void:
	for b in _bichos:
		if _de[b]["arde"] < 0.35 or b.estado != YvyPora.Estado.CORRE:
			continue
		for o in _bichos:
			var d := o.position.x - b.position.x
			if _de[o]["arde"] < 0.0 and o.estado == YvyPora.Estado.CORRE and d > 0.0 and d < VUELA:
				prender(o)
				return


func _sin_prender(x: float) -> YvyPora:
	var r: YvyPora = null
	for b in _bichos:
		if _de[b]["arde"] < 0.0 and (r == null or absf(b.position.x - x) < absf(r.position.x - x)):
			r = b
	return r
