class_name YvyMonte
extends Node2D
## El monte lleno de Yvy Póra. Con la leña encendida en la mano solo se mueven, expectantes; apenas el niño la suelta se
## levantan todos los de esa tierra y lo corren, hasta que vuelve a agarrarla. Donde él ya no está vuelven a ser matas.
## En la última tierra se paran todos y lo encierran (YvyCerco).
## cfg: {disparo_x, tierras: [{x, hasta_x, matas: [[dx, tamaño], ...]}, ...], lena_x (desde acá reaparece con la leña),
##       cerco: lo de YvyCerco}

const VEL := 285.0
const TARDA := 0.8            # s hasta que se levanta el primero; los demás, de a uno
const ALCANCE := 50.0

var nino: Nino
var tierras: Array = []        # {x, hasta_x, bichos, sin (s sin leña)}
var cerco: YvyCerco
var _lena_x := 0.0
var _murio := false


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	add_to_group("peligros")
	_lena_x = float(cfg["lena_x"])
	for t in cfg["tierras"]:
		var bichos: Array[YvyPora] = []
		for m in t["matas"]:
			var b := YvyPora.new()
			add_child(b)
			b.iniciar(float(t["x"]) + float(m[0]), esc.terreno, float(m[1]))
			bichos.append(b)
		tierras.append({"x": float(t["x"]), "hasta_x": float(t["hasta_x"]), "bichos": bichos, "sin": 0.0})
	cerco = YvyCerco.new()
	add_child(cerco)
	cerco.iniciar(cfg["cerco"], n, esc, tierras[-1]["bichos"])


func acecha() -> bool:
	return nino.activo and tierras.any(func(t): return t["sin"] > 0.0)


func _physics_process(delta: float) -> void:
	if not nino.activo:
		_murio = true
		return
	if _murio:
		_murio = false
		for t in tierras:
			t["sin"] = 0.0
			for b in t["bichos"]:
				b.reiniciar()
		if nino.global_position.x > _lena_x and not cerco.termino():
			nino.lena.dar()
		cerco.reponer()
	for t in tierras:
		if cerco.termino():              # los de las otras tierras tampoco: se quedan siendo matas
			t["sin"] = 0.0
			for b in t["bichos"]:
				if t["bichos"] != cerco.bichos:
					b.esconderse()
		elif t["bichos"] != cerco.bichos or not cerco.manda():
			_tierra(t, delta)


func _tierra(t: Dictionary, delta: float) -> void:
	var p := nino.global_position
	var con := nino.lena.tiene
	var aca: bool = p.x > t["x"] - 20.0 and p.x < t["hasta_x"] + 20.0
	if con or not aca:
		t["sin"] = 0.0
	elif not nino.colgado_de_borde() or t["sin"] > 0.0:      # recién cuando pisa su tierra (no colgado del borde)
		t["sin"] += delta
	for i in t["bichos"].size():
		var b: YvyPora = t["bichos"][i]
		var d := p.x - b.position.x
		if con or not aca or p.y < b.position.y - 215.0:
			b.esconderse()
			if absf(d) < 330.0 and b.es_arbusto() and aca:       # expectante: tiembla y se asoma cuando pasa cerca
				b.inquietar(0.95 - absf(d) / 500.0)
		elif b.es_arbusto():
			if t["sin"] > TARDA + 0.17 * i:
				b.levantarse(signf(d))
		elif b.estado == YvyPora.Estado.CORRE:
			b.correr(signf(d + 0.01), VEL - 11.0 * (i % 5), t["x"] + 50.0, t["hasta_x"] - 50.0, delta)
			if toca(b):
				atrapar(self, b, nino)
				return


func toca(b: YvyPora) -> bool:
	return Alcance.llega(nino, b.position, ALCANCE * b.scale.x, YvyPora.ALTO)


## Uno lo agarra: igual que en la persecución.
static func atrapar(quien: Node, b: YvyPora, n: Nino) -> void:
	b.agarrar()
	n.morir()                            # primero: morir() no avisa si ya no está activo
	n.atrapado(true)
	n.animado.speed_scale = 1.8
	Ambiente.tocar(quien, "hojas", -2.0, 0.5)
