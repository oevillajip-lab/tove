class_name PersecucionAoAo
extends Node2D
## El Ao Ao. Después del silencio aparece desde atrás, hace sus gestos de toro y se larga: se corre, se suben árboles que
## ellos tumban (ArbolTumbado) y se van sumando los de su manada. En el pindó no le hacen nada: dan vueltas, miran, huelen y
## se van. Más adelante vuelven, ya corriendo, hasta un barranco que solo se pasa desde el árbol grande.
## Si lo agarran vuelve al último punto de control y ellos arrancan enseguida (la escena se ve una sola vez).
## cfg: {disparo_x, x (donde se frena), tamanos, refuerzos_x: [desde qué x se suma cada uno], pindo_x, segunda_x, fin_x,
##       arboles: [{x, golpes, limite_x}]}

const HUECOS := [0.0, 190.0, 330.0, 120.0, 450.0, 560.0]    # cuánto más atrás que el primero va cada uno

var nino: Nino
var escena: Escena
var manada: Array[AoAo] = []
var arboles: Array[ArbolTumbado] = []
var fase := "espera"           # espera, entra, gestos, corto, corre, pindo, calma, segunda, fin, atrapado
var _cfg := {}
var _cam: Camara
var _t := 0.0
var _vista := false
var _refuerzos: Array = []
var _colgado := 0.0            # s que lleva colgado al alcance de ellos
var _en: ArbolTumbado          # el árbol que están golpeando
var _se_van := 0


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	escena = esc
	_cfg = cfg
	_refuerzos = cfg["refuerzos_x"]
	for i in (cfg["tamanos"] as Array).size():
		var a := AoAo.new()
		add_child(a)
		a.armar(n, esc.terreno, float(cfg["tamanos"][i]))
		a.ritmo = randf_range(0.5, 1.1)
		a.vaiven = 45.0
		a.limite = float(cfg["fin_x"])
		a.alcanzo.connect(func(_c): _atrapar())
		a.golpeo.connect(func(): _golpe())
		manada.append(a)
	for c in cfg["arboles"]:
		var t := ArbolTumbado.new()
		add_child(t)
		t.iniciar(c, n)
		arboles.append(t)
	if n.global_position.x > float(cfg["pindo_x"]) + 200.0:      # se entró más adelante (pruebas, mundos.html)
		_vista = true
		_pasar("calma")


func _pasar(f: String) -> void:
	fase = f
	_t = 0.0


func _deja(cerca: float) -> void:
	for i in manada.size():
		manada[i].deja = cerca + HUECOS[i % HUECOS.size()]


func _physics_process(delta: float) -> void:
	_t += delta
	_cam = get_viewport().get_camera_2d() as Camara
	var x := nino.global_position.x
	if not nino.activo and not nino.derribo.activo and fase != "atrapado":
		_pasar("atrapado")
	match fase:
		"espera":
			if x > float(_cfg["x"]) - 140.0 and nino.is_on_floor() and nino.activo:
				nino.congelado = true
				_pasar("corto" if _vista else "entra")
		"entra":
			_entra(x)
		"gestos":
			_gestos()
		"corto":
			if _t > 0.35 and not manada[0].visible:
				manada[0].soltar_en(_atras(x - 900.0))
				_ruge(-4.0)
			if _t > 0.6:
				_largar(480.0)
		"corre":
			_correr(delta, x)
			if x > float(_cfg["pindo_x"]) - 260.0 and nino.escalando():
				_al_pindo()
		"pindo":
			_rondar(x)
		"calma":
			if x > float(_cfg["segunda_x"]) and nino.is_on_floor():
				_segunda(x)
		"segunda":
			_correr(delta, x)
			if x > float(_cfg["fin_x"]) + 240.0 and nino.is_on_floor():
				_cam.soltar(self)
				_pasar("fin")
		"fin":                                    # del otro lado: rugen, dan la vuelta y se van
			for i in manada.size():
				if _t > 2.5 + 0.8 * i and manada[i].visible and manada[i].modo != AoAo.Modo.VA and manada[i].modo != AoAo.Modo.GIRA:
					manada[i].ir(manada[i].position.x - 2600.0, 300.0)
		"atrapado":
			if _t > 0.5 and nino.activo:
				_reponer()


## Aparece por la izquierda, a paso lento; el niño, quieto.
func _entra(x: float) -> void:
	var a := manada[0]
	_cam.encuadrar(self, -330.0, 0.8)
	if not a.visible and _t > 1.1:
		a.poner_en(_atras(x - 1330.0))
		a.visible = true
		a.ir(x - 640.0, 128.0)
		_ruge(-13.0)
	if a.visible and _t > 1.3:
		if _t < 4.0:
			nino.mirando = 1.0
		if a.llego():
			a.gesto("escarbar", 2)
			_pasar("gestos")


func _gestos() -> void:
	var a := manada[0]
	if int(_t * 60.0) % 34 == 12 and _t < 4.0:               # la tierra que tira para atrás
		PiedrasQueCaen.polvo(self, a.position + Vector2(20, -12), 70.0, 7)
	if absf(_t - 1.7) < 0.009 or absf(_t - 3.9) < 0.009:
		_ruge(-6.0)
	if a.modo == AoAo.Modo.QUIETO:
		_ruge(-1.0)
		a.perseguir()
		_largar(480.0)


func _largar(cerca: float) -> void:
	_vista = true
	Ambiente.callado = false
	Viento.callado = false
	nino.mirando = 1.0
	nino.congelado = false
	_deja(cerca)
	_cam.encuadrar(self, 60.0, 0.86)
	_pasar("corre")


func _segunda(x: float) -> void:
	_deja(400.0)
	for i in manada.size():
		manada[i].soltar_en(_atras(x - 1000.0 - HUECOS[i]))
	_ruge(-2.0)
	_cam.encuadrar(self, 60.0, 0.86)
	_pasar("segunda")


func _correr(delta: float, x: float) -> void:
	for i in range(1, manada.size()):
		if not manada[i].visible and fase == "corre" and x > float(_refuerzos[i - 1]):
			manada[i].soltar_en(_atras(x - 1050.0 - HUECOS[i] * 0.4))
			_ruge(-9.0)
	var en: ArbolTumbado = null
	for t in arboles:
		if t.tiene_al_nino():
			en = t
	if en:
		_en = en
		_acosar(en, delta)
	elif _en and (_en.caido or x > _en.limite_x or nino.is_on_floor()):
		if not (_en.cayendo and x > _en.limite_x):           # si cae justo ahora, esperan a que termine
			_en = null
			for a in manada:
				if a.visible and a.modo != AoAo.Modo.PERSIGUE:
					a.perseguir()


## Está arriba del árbol: el primero lo embiste, los otros llegan y miran para arriba. Colgado al alcance, lo agarran.
func _acosar(t: ArbolTumbado, delta: float) -> void:
	var n := 0
	for i in manada.size():
		var a := manada[i]
		if not a.visible:
			continue
		var lugar := t.x - 160.0 * a.animado.tam - n * 215.0
		n += 1
		if a.modo == AoAo.Modo.PERSIGUE:
			a.ir(lugar, 430.0, "escarbar" if n == 1 else ["mirar_arriba", "escarbar", "quieto"][i % 3])
		elif n == 1 and a.llego() and not t.cayendo and not t.caido and a.animado.animation != "embestir" and a.tiempo() > 1.1:
			a.gesto("embestir")
		elif n == 1 and (t.cayendo or t.caido) and a.animado.animation == "embestir" and a.animado.frame > 22:
			a.gesto("mirar_arriba")
	var cerca := manada.any(func(a): return a.visible and a.llego() and absf(a.position.x - nino.global_position.x) < 260.0)
	_colgado = _colgado + delta if cerca and nino.esta_colgado() and manada[0].position.y - nino.pies_y() < 70.0 else 0.0
	if _colgado > 1.6:
		_atrapar()


func _golpe() -> void:
	if _en:
		_en.golpe()


## En la palmera: llegan todos, la rodean, miran, huelen... y de a uno se van.
func _al_pindo() -> void:
	_pasar("pindo")
	_se_van = 0
	_cam.encuadrar(self, 0.0, 0.8)
	var p := float(_cfg["pindo_x"])
	for i in manada.size():
		var a := manada[i]
		if not a.visible:
			a.poner_en(_atras(nino.global_position.x - 1250.0 - HUECOS[i]))
			a.visible = true
		a.ir(p + [-150.0, 215.0, -390.0, 440.0, -600.0, 90.0][i % 6], 390.0 - 20.0 * i, ["mirar_arriba", "oler", "mirar_arriba", "quieto", "oler", "mirar_arriba"][i % 6])


func _rondar(x: float) -> void:
	var p := float(_cfg["pindo_x"])
	for i in manada.size():
		var a := manada[i]
		var turno := 9.0 + 1.1 * i
		if _t > turno:                                        # se aburren y se van por donde vinieron
			if not a.has_meta("se_va") and a.modo != AoAo.Modo.GIRA:
				a.set_meta("se_va", true)
				a.ir(p - 2300.0, 150.0 + 14.0 * i)
			elif a.position.x < x - 1500.0:
				a.visible = false
		elif a.modo == AoAo.Modo.GESTO and a.tiempo() > 2.0 + 0.5 * i:
			if signf(p - a.position.x) != a.animado.mirando:  # siempre pendientes de la palmera
				a.encarar(signf(p - a.position.x))
			else:                                             # cambia de lugar, dando vueltas
				var otro: float = p + [-1.0, 1.0][randi() % 2] * randf_range(120.0, 470.0)
				a.ir(otro, 118.0 * a.animado.tam, ["mirar_arriba", "oler", "quieto", "mirar_arriba"][randi() % 4])
		if a.visible and nino.activo and not nino.trepando and absf(a.position.x - x) < 95.0 and absf(a.position.y - nino.global_position.y) < 120.0:
			_atrapar()
			return
	if int(_t * 60.0) % 170 == 30 and _t < 13.0:
		Ambiente.tocar(self, "pecari_grunido", -10.0, 0.6)
	if manada.all(func(a): return not a.visible):
		for a in manada:
			a.remove_meta("se_va")
			a.gesto("quieto")
		_cam.soltar(self)
		_pasar("calma")


func _atras(x: float) -> float:
	while is_nan(escena.terreno.altura_en(x, nino.global_position.y - 420.0)):
		x -= 30.0
	return x


## Su voz: un gruñido de cerdo, enorme y grave.
func _ruge(db: float) -> void:
	Ambiente.tocar(self, "pecari_grunido", db, 0.5)
	Ambiente.tocar(self, "jaguar_rugido", db - 4.0, 0.62)


func _atrapar() -> void:
	if not nino.activo:
		return
	_pasar("atrapado")
	nino.morir()                             # primero: morir() no avisa si ya no está activo
	nino.atrapado(true)
	nino.animado.speed_scale = 1.8
	_ruge(-2.0)


## Reapareció: vuelven a salir de atrás; los árboles que tiene por delante, en pie.
func _reponer() -> void:
	_en = null
	_colgado = 0.0
	for a in manada:
		a.visible = false
		a.remove_meta("se_va")
		a.gesto("quieto")
	var x := nino.global_position.x
	for t in arboles:
		if t.x > x - 60.0:
			t.reponer()
	nino.congelado = false
	_cam.soltar(self)
	if x > float(_cfg["fin_x"]):
		_pasar("fin")
	elif x > float(_cfg["pindo_x"]) + 200.0:
		if x > float(_cfg["segunda_x"]):
			_segunda(x)
		else:
			_pasar("calma")
	elif x > float(_cfg["x"]) - 140.0:
		_pasar("corto")
	else:
		_pasar("espera")
