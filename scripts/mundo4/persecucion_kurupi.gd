class_name PersecucionKurupi
extends Node2D
## El final del mundo 4. El niño camina solo unos pasos, la cámara se abre y queda a la derecha; por
## la izquierda sube Kurupí de un salto desde abajo del paredón, enorme, y avanza a paso lento. Desde la derecha viene el Jasy Jateré, se
## inclina, levanta la vara al cielo y le echa su polvo de luna (JasyLuna): el niño brilla y corre más. Vuelve el control y empieza la corrida: Kurupí primero, y de a uno se suman su jaguar, los
## Yvy Póras del camino, otros dos jaguares y los murciélagos. Termina en la laguna (FinalLaguna).
## Si muere, la escena no se repite: vuelve al último punto de control, ya brilla y Kurupí arranca enseguida.
## cfg: {tipo: "kurupi_persigue", x (dónde se detiene), jaguares: [dx, ...] (desde dónde se suma cada
##       uno), borde_x (el paredón), fin_x (la laguna), yvys: [dx, ...] (arbustos que se levantan), murcielagos: dx}

const APURO := 1.3
const VEL_YVY := 385.0

var nino: Nino
var escena: Escena
var _cam: Camara
var _x := 0.0
var _borde_x := 0.0
var _fase := "espera"          # espera, camina, sube, entra, jasy, polvo, corto, corre, laguna, atrapado, murio
var _t := 0.0
var _kurupi: Corredor
var _jasy: JasyLuna
var _fin_x := INF
var _desde_aca := 0.0          # donde arrancó esta vez
var _jaguares: Array[Corredor] = []
var _desde: Array[float] = []
var _yvys: Array[YvyPora] = []
var _bichos: NubeMurcielagos
var _bichos_x := 0.0
var _estela: PolvoLuna
var _vista := false            # la escena completa se ve una sola vez


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	escena = esc
	_x = float(cfg["x"])
	_borde_x = float(cfg.get("borde_x", _x - 1250.0))
	_fin_x = float(cfg.get("fin_x", INF))
	_kurupi = _corredor("res://mitos/kurupi", 300.0, 60.0, 0.6)
	_kurupi.salta = "salto_corriendo"
	_kurupi.velocidad = 430.0
	for i in (cfg["jaguares"] as Array).size():
		var g := _corredor("res://animales/jaguar", [215.0, 420.0, 520.0][i % 3], [55.0, 120.0, 90.0][i % 3], [1.5, 0.9, 1.9][i % 3])
		g.animado.tam = [1.12, 0.96, 1.0][i % 3]
		_jaguares.append(g)
		_desde.append(_x + float(cfg["jaguares"][i]))
	for d in cfg["yvys"]:
		var y := YvyPora.new()
		add_child(y)
		y.iniciar(_x + float(d), esc.terreno)
		_yvys.append(y)
	_bichos_x = _x + float(cfg.get("murcielagos", 99999))
	_jasy = JasyLuna.new()
	add_child(_jasy)
	_jasy.iniciar(nino, esc.terreno)


func _corredor(carpeta: String, deja: float, vaiven: float, ritmo: float) -> Corredor:
	var c := Corredor.new()
	add_child(c)
	c.iniciar(carpeta, nino, escena.terreno, _x - 1500.0)
	c.deja = deja
	c.vaiven = vaiven
	c.ritmo = ritmo
	c.visible = false
	c.alcanzo.connect(_alcanzo)
	return c


func _pasar(f: String) -> void:
	_fase = f
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	var x := nino.global_position.x
	if not nino.activo and _fase in ["espera", "camina", "sube", "entra", "jasy", "polvo", "corto", "corre"]:
		if _fase != "espera":
			_pasar("murio")
		return
	match _fase:
		"espera":
			if x > _x - 160.0 and nino.is_on_floor():
				_cam = get_viewport().get_camera_2d() as Camara
				nino.congelado = true
				_desde_aca = x
				_pasar("camina" if not _vista else "corto")
		"camina":                            # unos pasos solo, y se detiene
			nino.guion = 0.4 if x < _x else 0.0
			if _cam:
				_cam.encuadrar(self, -330.0, 0.8)
			if x >= _x and _t > 2.0:
				nino.guion = 0.0
				_kurupi.visible = true
				Ambiente.tocar(self, "jaguar_rugido", -10.0, 0.62)
				_pasar("sube")
		"sube":                              # sale de un salto de lo hondo y la tierra tiembla
			var f := minf(1.0, _t / 0.85)
			var piso := escena.terreno.apoyo(_kurupi.animado, _borde_x + 130.0, nino.global_position.y - 420.0)
			_kurupi.position = Vector2(_borde_x - 150.0, piso + 560.0).lerp(Vector2(_borde_x + 130.0, piso), f) - Vector2(0, sin(f * PI) * 230.0)
			_kurupi.animado.poner("salto_corriendo", int(f * (_kurupi.animado.cantidad("salto_corriendo") - 1)))
			if f >= 1.0:
				if _cam:
					_cam.temblar(9.0, 0.45)
				PiedrasQueCaen.polvo(self, _kurupi.position, 90.0, 12)
				Ambiente.tocar(self, "aterrizar", 0.0, 0.55)
				_pasar("entra")
		"entra":                             # Kurupí, a paso pesado; el niño se da vuelta a mirarlo
			var hasta := _x - 560.0
			if _kurupi.position.x < hasta:
				_kurupi.position.x += 118.0 * delta
				_kurupi.poner_en(_kurupi.position.x)
				_kurupi.animado.poner("caminar", -1, 1.0)
			elif _t > 0.0 and _kurupi.animado.animation != "lanzazo":
				_kurupi.animado.poner("lanzazo", 0)      # plantado, la lanza en alto
				_t = 0.0
				Ambiente.tocar(self, "jaguar_rugido", -8.0, 0.7)
			elif _kurupi.animado.animation == "lanzazo" and _t > 0.7:
				_jasy.poner_en(_x + 900.0, -1.0)
				Ambiente.tocar(self, "jasy_silbido", -6.0)
				_pasar("jasy")
			if _kurupi.position.x > _x - 820.0 and _cam:
				nino.mirando = 1.0               # la cámara ya está abierta: no la mueve
		"jasy":
			if _jasy.llegar(_x + 165.0, delta):
				_pasar("polvo")
		"polvo":
			if _jasy.bendecir(delta):
				_brillar(1.4)
				_kurupi.animado.play("lanzazo")
			if _jasy.termino():
				_largar()
		"corto":
			if _t > 0.35 and _estela == null:
				_kurupi.poner_en(_piso_atras(_desde_aca - 760.0))
				_kurupi.visible = true
				_brillar(0.4)
			if _t > 0.8:
				_largar()
		"corre":
			_correr(delta, x)
			if x > _fin_x - 1900.0 and not _jasy.visible:
				_jasy.poner_en(_fin_x - 110.0, -1.0)         # lo espera en la orilla
			if x > _fin_x - 420.0 and nino.is_on_floor():
				_pasar("laguna")
				var f := FinalLaguna.new()
				add_child(f)
				f.iniciar(self, _fin_x)
	if _fase in ["corre", "murio", "atrapado"] and nino.global_position.x < _fin_x - 1900.0:
		_jasy.irse(delta)
	if _fase in ["murio", "atrapado"] and _t > 0.5 and nino.activo:
		_reponer()


func _brillar(dura: float) -> void:
	_estela = PolvoLuna.estela(nino)
	create_tween().tween_property(nino, "brillo", 0.95, dura)


func _largar() -> void:
	_vista = true
	nino.apuro = APURO
	nino.mirando = 1.0
	nino.congelado = false
	nino.guion = 0.0
	_kurupi.corriendo = true
	if _cam:
		_cam.encuadrar(self, 60.0, 0.86)         # corriendo se ve a los de atrás y lo que viene
	Ambiente.tocar(self, "jaguar_rugido", -4.0)
	_pasar("corre")


func _correr(delta: float, x: float) -> void:
	for i in _jaguares.size():
		var g := _jaguares[i]
		if not g.visible and x > _desde[i]:
			g.poner_en(_piso_atras(x - 1050.0))
			g.visible = true
			g.corriendo = true
			Ambiente.tocar(self, "jaguar_rugido", -10.0, [1.0, 1.15, 0.9][i % 3])
	for y in _yvys:
		if y.es_arbusto() and y.position.x < x - 95.0 and y.position.x > x - 260.0:
			y.levantarse(1.0)
		y.correr(1.0, VEL_YVY, y.x_inicial, _borde(y), delta)
		if y.estado == YvyPora.Estado.CORRE and (y.position.x < x - 1000.0 or y.position.x >= _borde(y) - 1.0):
			y.esconderse()
		if y.estado == YvyPora.Estado.CORRE and absf(x - y.position.x) < 50.0 and absf(nino.global_position.y - y.position.y) < 90.0:
			y.agarrar()
			_atrapar()
	if _bichos == null and x > _bichos_x and x < _fin_x - 1500.0:
		_bichos = NubeMurcielagos.new()
		add_child(_bichos)
		_bichos.iniciar(nino)


## Dónde se le termina la tierra a cada Yvy Póra (no salta: ahí vuelve a ser arbusto).
func _borde(y: YvyPora) -> float:
	if not y.has_meta("borde"):
		var b := y.x_inicial
		while b < y.x_inicial + 900.0 and not is_nan(escena.terreno.altura_en(b + 60.0, y.position.y - 200.0)):
			b += 20.0
		y.set_meta("borde", b)
	return y.get_meta("borde")


func _piso_atras(x: float) -> float:
	while is_nan(escena.terreno.altura_en(x, nino.global_position.y - 420.0)):
		x -= 30.0
	return x


func kurupi() -> Corredor:
	return _kurupi


func jasy() -> JasyLuna:
	return _jasy


func todos() -> Array[Corredor]:
	var r: Array[Corredor] = [_kurupi]
	r.append_array(_jaguares)
	return r


## Salió Mbói Tu'ĩ: los jaguares huyen, los Yvy Póra vuelven a ser arbustos y los murciélagos se dispersan.
func asustar() -> void:
	for g in _jaguares:
		g.set_meta("huye", true)
		g.animado.poner("correr")
	for y in _yvys:
		y.esconderse()
	if _bichos:
		_bichos.irse()


## Del otro lado de la laguna: se le apaga el brillo y sigue solo.
func terminar() -> void:
	create_tween().tween_property(nino, "brillo", 0.0, 3.0)
	if _estela:
		_estela.queue_free()
		_estela = null


func _alcanzo(quien: Corredor) -> void:
	if quien == _kurupi:
		quien.animado.poner("lanzazo", 8)
		quien.animado.play("lanzazo")
	else:
		quien.animado.poner("saltar", 4)
	_atrapar()


func _atrapar() -> void:
	if not nino.activo:
		return
	_pasar("atrapado")
	nino.morir()                             # primero: morir() no avisa si ya no está activo
	nino.atrapado(true)
	nino.animado.speed_scale = 1.8


## Reapareció: todos vuelven a esperar.
func _reponer() -> void:
	for c in todos():
		c.corriendo = false
		c.visible = false
	for y in _yvys:
		y.reiniciar()
	if _bichos:
		_bichos.queue_free()
		_bichos = null
	_jasy.visible = false
	if _estela:
		_estela.queue_free()
		_estela = null
	if _cam:
		_cam.soltar(self)
	nino.congelado = false
	_pasar("espera")
