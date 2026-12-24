class_name PersecucionAoAo
extends Node2D
## El Ao Ao. Después del silencio aparece desde atrás, hace sus gestos de toro y se larga: se corre, se suben árboles que
## ellos embisten (ArbolTumbado) y se van sumando los de su manada (ManadaAoAo). Solo una palmera los frena: la rondan y se
## van; al avanzar un poco vuelven a salir de atrás, y así hasta cruzar fin_x, del otro lado del árbol grande. Recién ahí
## dejan de seguirlo. Corren más que él: solo se salva llegando a la palmera siguiente y trepando hasta donde no alcanzan.
## Si lo agarran vuelve al pie de la última palmera y ellos salen otra vez cuando avanza (la escena se ve una sola vez).
## cfg: {disparo_x, x (donde se frena), tamanos, refuerzos_x: [desde qué x se suma cada uno], fin_x,
##       arboles: [{x, golpes, limite_x...}]}

const CAZA := 450.0             # px/s: el niño corre a 330. Alcanza para llegar a la palmera siguiente, no para escaparse
const DESPUES := 350.0         # px que se avanza después de una palmera (o de reaparecer) antes de que vuelvan
const A_SALVO := AoAo.LEJOS_ALTO + 8.0      # px que hay que trepar: más abajo también lo agarran

var nino: Nino
var escena: Escena
var manada: ManadaAoAo
var arboles: Array[ArbolTumbado] = []
var fase := "espera"           # espera, entra, gestos, ruge, corre, pindo, calma, fin, vigilan, atrapado
var _cfg := {}
var _cam: Camara
var _t := 0.0
var _vista := false
var _refuerzos: Array = []
var _en: ArbolTumbado          # el árbol que están golpeando
var _vuelven := 0.0            # desde qué x vuelven a salir
var _todos := false            # ya se sumaron todos


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	add_to_group("peligros")
	escena = esc
	_cfg = cfg
	_refuerzos = cfg["refuerzos_x"]
	manada = ManadaAoAo.new()
	add_child(manada)
	manada.iniciar(n, esc.terreno, cfg["tamanos"])
	manada.cazar(CAZA)
	for a in manada.todos:
		a.limite = float(cfg["fin_x"])
	manada.alcanzo.connect(_atrapar)
	manada.golpeo.connect(func():
		if _en:
			_en.golpe())
	manada.se_fueron.connect(func():
		(get_parent() as Juego).punto_control = Vector2(nino.global_position.x, escena.terreno.altura_en(nino.global_position.x, nino.pies_y() - 10.0) - 20.0)
		_calma())
	for c in cfg["arboles"]:
		var t := ArbolTumbado.new()
		add_child(t)
		t.iniciar(c, n)
		arboles.append(t)
	if n.global_position.x > float(cfg["x"]) + 100.0:      # se entró más adelante (pruebas, mundos.html)
		_vista = true
		if n.global_position.x > float(cfg["fin_x"]):
			_pasar("fin")
		else:
			_calma()


func acecha() -> bool:
	return fase in ["entra", "gestos", "ruge", "corre", "pindo", "atrapado"]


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
				if _vista:
					_salen()
				else:
					nino.congelado = true
					_pasar("entra")
		"entra":
			_entra(x)
		"gestos":
			_gestos()
		"ruge":                                   # ya puede correr: es lo que le dan de ventaja
			if manada.todos[0].modo == AoAo.Modo.QUIETO or _t > 1.4:
				manada.todos[0].perseguir()
				_pasar("corre")
		"corre":
			_correr(delta, x)
		"pindo":
			manada.rondar(delta)
			if fase == "pindo" and (nino.is_on_floor() or nino.trepando) and not _a_salvo() and not manada.visibles().is_empty():
				manada.olvidar_palmera()
				manada.perseguir()
				_pasar("corre")
		"calma":
			if x > _vuelven and nino.is_on_floor():
				_salen()
		"fin":                                    # del otro lado: rugen, dan la vuelta y se van
			var fila := manada.visibles()
			fila.sort_custom(func(a, b): return a.position.x < b.position.x)
			for i in fila.size():
				if _t > 2.5 + 1.0 * i and not fila[i].modo in [AoAo.Modo.VA, AoAo.Modo.GIRA]:
					fila[i].ir(fila[i].position.x - 2600.0, 300.0)
			if x > float(_cfg["fin_x"]) + 3000.0 and nino.activo:      # ya no se ven: si vuelve, están ahí otra vez
				manada.apostar(float(_cfg["fin_x"]) - 260.0, 1.0)
				_pasar("vigilan")
		"vigilan":
			manada.vigilar(delta, 1.0)
			if x < float(_cfg["fin_x"]) + 40.0 and nino.activo:        # cruzó para su lado
				_todos = true
				manada.ruge(0.0)
				_largar()
				manada.perseguir()
		"atrapado":
			if _t > 0.5 and nino.activo:
				_reponer()


## Aparece por la izquierda, a paso lento; el niño, quieto.
func _entra(x: float) -> void:
	var a := manada.todos[0]
	_cam.encuadrar(self, -330.0, 0.8)
	if not a.visible and _t > 1.6:                       # la cámara ya se abrió: entra desde afuera
		a.poner_en(manada.con_suelo(manada.afuera(-1.0), -1.0))
		a.animado.mirando = 1.0
		a.visible = true
		a.ir(x - 580.0, 185.0)
		manada.ruge(-13.0)
	if a.visible:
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
		a.gesto("encabritarse", 1)
		_largar()
		_pasar("ruge")


func _largar() -> void:
	_vista = true
	Ambiente.callado = false
	Viento.callado = false
	nino.mirando = 1.0
	nino.congelado = false
	_cam.encuadrar(self, 60.0, 0.86)
	_pasar("corre")


## Esta vez no hay escena: entran corriendo.
func _salen() -> void:
	_largar()
	for a in manada.todos:
		if a == manada.todos[0] or _todos:
			manada.sumar(a)
	manada.ruge(-2.0)


## En una palmera, y tan arriba que no lo alcanzan.
func _a_salvo() -> bool:
	var y := nino.pies_y()
	return nino.en_palmera() and escena.terreno.altura_en(nino.global_position.x, y - 10.0) - y > A_SALVO


func _calma() -> void:
	if _cam:
		_cam.soltar(self)
	_vuelven = nino.global_position.x + DESPUES
	_pasar("calma")


func _correr(delta: float, x: float) -> void:
	if _a_salvo():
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
			manada.sumar(manada.todos[i])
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
	if x > float(_cfg["fin_x"]):
		_pasar("fin")
	elif x > float(_cfg["x"]) + 100.0:
		_calma()
	else:
		_cam.soltar(self)
		_pasar("espera")
