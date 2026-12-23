class_name PersecucionAoAo
extends Node2D
## El Ao Ao. Después del silencio aparece desde atrás, hace sus gestos de toro y se larga: se corre, se suben árboles que
## ellos embisten (ArbolTumbado) y se van sumando los de su manada (ManadaAoAo). Solo una palmera los frena: la rondan y se
## van; al avanzar un poco vuelven a salir de atrás, y así hasta cruzar fin_x, del otro lado del árbol grande. Recién ahí
## dejan de seguirlo. Si lo agarran vuelve al último punto de control y ellos arrancan enseguida (la escena se ve una vez).
## cfg: {disparo_x, x (donde se frena), tamanos, refuerzos_x: [desde qué x se suma cada uno], pindo_x, segunda_x, fin_x,
##       arboles: [{x, golpes, limite_x...}]}

const ARRANCA := 70.0          # px que se mueve después de reaparecer hasta que vuelven
const DESPUES := 620.0         # px que se avanza después de una palmera antes de que vuelvan

var nino: Nino
var escena: Escena
var manada: ManadaAoAo
var arboles: Array[ArbolTumbado] = []
var fase := "espera"           # espera, entra, gestos, corto, corre, pindo, calma, fin, atrapado, aguarda
var _cfg := {}
var _cam: Camara
var _t := 0.0
var _vista := false
var _refuerzos: Array = []
var _en: ArbolTumbado          # el árbol que están golpeando
var _vuelven := 0.0            # desde qué x vuelven a salir
var _quieto := 0.0             # dónde reapareció
var _todos := false            # ya se sumaron todos


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	add_to_group("peligros")
	escena = esc
	_cfg = cfg
	_refuerzos = cfg["refuerzos_x"]
	_vuelven = float(cfg["segunda_x"])
	manada = ManadaAoAo.new()
	add_child(manada)
	manada.iniciar(n, esc.terreno, cfg["tamanos"])
	for a in manada.todos:
		a.limite = float(cfg["fin_x"])
	manada.alcanzo.connect(_atrapar)
	manada.golpeo.connect(func():
		if _en:
			_en.golpe())
	manada.se_fueron.connect(_calma)
	for c in cfg["arboles"]:
		var t := ArbolTumbado.new()
		add_child(t)
		t.iniciar(c, n)
		arboles.append(t)
	if n.global_position.x > float(cfg["pindo_x"]) + 200.0:      # se entró más adelante (pruebas, mundos.html)
		_vista = true
		_pasar("calma")


func acecha() -> bool:
	return fase in ["entra", "gestos", "corto", "corre", "pindo", "atrapado"]


func _pasar(f: String) -> void:
	fase = f
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	_cam = get_viewport().get_camera_2d() as Camara
	var x := nino.global_position.x
	if not nino.activo and fase != "atrapado":
		_pasar("atrapado")
	match fase:
		"espera":
			if x > float(_cfg["x"]) - 140.0 and nino.is_on_floor() and nino.activo and not Peligros.hay(self):   # si todavía pasa la estampida, sin control lo pisarían
				nino.congelado = true
				_pasar("corto" if _vista else "entra")
		"entra":
			_entra(x)
		"gestos":
			_gestos()
		"corto":
			if _t > 0.35 and not manada.todos[0].visible:
				manada.sumar(manada.todos[0], 900.0)
				manada.ruge(-4.0)
			if _t > 0.6:
				_largar(480.0)
		"corre":
			_correr(delta, x)
		"pindo":
			manada.rondar(delta)
			if fase == "pindo" and (nino.is_on_floor() or nino.trepando) and not nino.en_palmera() and not manada.visibles().is_empty():
				manada.olvidar_palmera()
				manada.perseguir()
				_pasar("corre")
		"calma":
			if x > _vuelven and nino.is_on_floor():
				_segunda()
		"fin":                                    # del otro lado: rugen, dan la vuelta y se van
			var fila := manada.visibles()
			fila.sort_custom(func(a, b): return a.position.x < b.position.x)
			for i in fila.size():
				if _t > 2.5 + 1.0 * i and not fila[i].modo in [AoAo.Modo.VA, AoAo.Modo.GIRA]:
					fila[i].ir(fila[i].position.x - 2600.0, 300.0)
		"aguarda":                                # recién salen cuando el niño arranca: nunca lo agarran parado
			if absf(x - _quieto) > ARRANCA:
				_retomar(x)
		"atrapado":
			if _t > 0.5 and nino.activo:
				_reponer()


## Aparece por la izquierda, a paso lento; el niño, quieto.
func _entra(x: float) -> void:
	var a := manada.todos[0]
	_cam.encuadrar(self, -330.0, 0.8)
	if not a.visible and _t > 1.1:
		a.poner_en(manada.con_suelo(x - 1330.0, -1.0))
		a.animado.mirando = 1.0
		a.visible = true
		a.ir(x - 640.0, 128.0)
		manada.ruge(-13.0)
	if a.visible and _t > 1.3:
		if _t < 4.0:
			nino.mirando = 1.0
		if a.llego():
			a.gesto("escarbar", 2)
			_pasar("gestos")


func _gestos() -> void:
	var a := manada.todos[0]
	if int(_t * 60.0) % 34 == 12 and _t < 4.0:               # la tierra que tira para atrás
		PiedrasQueCaen.polvo(self, a.position + Vector2(20, -12), 70.0, 7)
	if absf(_t - 1.7) < 0.009 or absf(_t - 3.9) < 0.009:
		manada.ruge(-6.0)
	if a.modo == AoAo.Modo.QUIETO:
		manada.ruge(-1.0)
		a.perseguir()
		_largar(480.0)


func _largar(cerca: float) -> void:
	_vista = true
	Ambiente.callado = false
	Viento.callado = false
	nino.mirando = 1.0
	nino.congelado = false
	manada.deja(cerca)
	_cam.encuadrar(self, 60.0, 0.86)
	_pasar("corre")


## Esta vez no hay escena: ya vienen corriendo, todos.
func _segunda() -> void:
	_todos = true
	_largar(400.0)
	for a in manada.todos:
		manada.sumar(a, 1000.0)
	manada.ruge(-2.0)


func _calma() -> void:
	_cam.soltar(self)
	_vuelven = maxf(float(_cfg["segunda_x"]), nino.global_position.x + DESPUES)
	_pasar("calma")


func _correr(delta: float, x: float) -> void:
	if nino.en_palmera():
		_en = null
		_todos = true
		_cam.encuadrar(self, 0.0, 0.8)
		manada.rodear(x)
		_pasar("pindo")
		return
	if x > float(_cfg["fin_x"]) + 240.0 and nino.is_on_floor():
		_cam.soltar(self)
		_pasar("fin")
		return
	for i in range(1, manada.todos.size()):
		if not manada.todos[i].visible and (_todos or x > float(_refuerzos[i - 1])):
			manada.sumar(manada.todos[i], 1050.0)
			manada.ruge(-9.0)
	var en: ArbolTumbado = null
	for t in arboles:
		if t.tiene_al_nino() and (en == null or en.caido):      # si cayó sobre el de al lado, van por ese
			en = t
	if en:
		_en = en
		manada.asediar(en, delta)
	elif _en == null or _en.caido or x > _en.limite_x or nino.is_on_floor():
		if _en == null or not (_en.cayendo and x > _en.limite_x):     # si cae justo ahora, esperan a que termine
			_en = null
			manada.perseguir()


func _atrapar() -> void:
	if not nino.activo:
		return
	_pasar("atrapado")
	nino.morir()                             # primero: morir() no avisa si ya no está activo
	nino.atrapado(true)
	nino.animado.speed_scale = 1.8
	manada.ruge(-2.0)


## Reapareció: vuelven a salir de atrás; los árboles que tiene por delante, en pie.
func _reponer() -> void:
	_en = null
	manada.olvidar_palmera()
	manada.guardar()
	var x := nino.global_position.x
	for t in arboles:
		if t.x > x - 420.0:
			t.reponer()
	nino.congelado = false
	_cam.soltar(self)
	_quieto = x
	_pasar("aguarda")


func _retomar(x: float) -> void:
	if x > float(_cfg["fin_x"]):
		_pasar("fin")
	elif x > float(_cfg["pindo_x"]) + 200.0:
		if x > float(_cfg["segunda_x"]):
			_segunda()
		else:
			_pasar("calma")
	elif x > float(_cfg["x"]) - 140.0:
		_pasar("corto")
	else:
		_pasar("espera")
