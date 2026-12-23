class_name YvyCerco
extends Node2D
## Rodeado (el relato es de Oscar, al pie de la letra). El niño NUNCA pierde el control.
## cerco: los Yvy Póra se le acercan; sacudir la leña los frena, pero la llama pierde fuerza y cada vez los frena menos.
## apagada: la leña se apaga. Los tiene encima, a oscuras.
## viento: recién ahí llega el vendaval: se dobla el monte, a ellos se les sacuden las cabezas de matorral, y la brasa revive:
##   se enciende solo la antorcha, más fuerte que nunca.
## ataca: el juego espera. Tiene que ir él hasta uno y sacudirle la leña: así se prende (espantar).
## fuego: ese corre y prende a los que alcanza (YvyContagio); de ellos el fuego salta a las matas (Incendio).
## cfg: {x (dónde lo encierran), agua_x (hasta dónde llega el fuego), fin_x}

const DURA := 15.0
const PACIENCIA := 5.5         # s sin sacudir la leña hasta que se le van encima
const LEJOS := 250.0           # a cuánto lo rodean al principio...
const ENCIMA := 66.0           # ... y con la leña apagada
const RESPETO := 150.0         # la llama reavivada los hace echarse para atrás
const PARED := 50.0            # entre ellos no se puede pasar
const APAGADA := 2.8           # s a oscuras
const REVIVE := 3.4            # s de viento hasta que la llama está fuerte
const LLAMA := 2.3             # cuánto crece la llama con el viento
const ALCANCE := 122.0         # hasta dónde llega la leña al sacudirla
const ZOOM := 1.75

var bichos: Array[YvyPora] = []
var fase := "espera"           # espera, cerco, apagada, viento, ataca, fuego, fin
var incendio: Incendio
var _cfg := {}
var _nino: Nino
var _esc: Escena
var _cam: Camara
var _t := 0.0
var _falta := DURA
var _calma := 0.0              # s desde la última sacudida
var _asusta := 0.0
var _visto := false
var _sonido: AudioStreamPlayer
var _hojas := 0.0
var _contagio: YvyContagio


func iniciar(cfg: Dictionary, n: Nino, esc: Escena, suyos: Array[YvyPora]) -> void:
	_cfg = cfg
	_nino = n
	_esc = esc
	bichos = suyos
	add_to_group("miedo_fuego")
	add_to_group("peligros")


func _exit_tree() -> void:
	Gestos.sin_tirar = false


func manda() -> bool:
	return fase != "espera"


func acecha() -> bool:
	return not fase in ["espera", "fin"]


func termino() -> bool:
	return fase in ["fuego", "fin"] and _nino.global_position.x > float(_cfg["agua_x"])


## La grieta pasa por abajo: ahí no lo rodea nadie.
func _en_su_piso() -> bool:
	return bichos.any(func(b): return absf(b.position.y - _nino.global_position.y) < 400.0)


func _pasar(f: String) -> void:
	fase = f
	_t = 0.0


## Sacudió la leña. Con la llama floja, los que están cerca apenas retroceden; con la reavivada, prende al que alcanza.
func espantar(desde: Vector2, _radio: float) -> void:
	if desde.distance_to(_nino.global_position) > 300.0:
		return
	_calma = 0.0
	if fase == "cerco":
		_asusta = 0.55
	elif fase == "ataca" and _nino.manos.ocupado():      # en el golpe, no al levantar el brazo
		var b := _al_alcance()
		if b:
			_quemar(b)


func _al_alcance() -> YvyPora:
	var r: YvyPora = null
	for b in bichos:
		var d := (b.position.x - _nino.global_position.x) * _nino.mirando
		if d > -20.0 and d < ALCANCE and b.estado == YvyPora.Estado.CORRE and (r == null or d < (r.position.x - _nino.global_position.x) * _nino.mirando):
			r = b
	return r


func _physics_process(delta: float) -> void:
	if not _nino.activo:
		return
	_t += delta
	_cam = get_viewport().get_camera_2d() as Camara
	Gestos.sin_tirar = acecha()
	match fase:
		"espera":
			if _nino.global_position.x > float(_cfg["x"]) and _nino.lena.tiene and _nino.is_on_floor() and _en_su_piso():
				_falta = 8.0 if _visto else _falta
				_visto = true
				_calma = 0.0
				_pasar("cerco")
		"cerco":
			_cercar(delta)
		"apagada":
			_a_oscuras(delta)
		"viento":
			_ventarron(delta)
		"ataca":
			_soplar(delta, 1.0)
			_nino.lena.fuego.avivar(0.6)
			_rodear(lerpf(RESPETO, 105.0, smoothstep(5.0, 12.0, _t)), 0.0 if _nino.manos.ocupado() else 60.0, delta)      # mientras sacude no se le escapan
		"fuego":
			_arden(delta)
			if _nino.global_position.x > float(_cfg["fin_x"]):
				_cam.soltar(self)
				Viento.tormenta = 0.0
				Ambiente.apagar(_sonido, 4.0)
				_nino.lena.apagar()
				_pasar("fin")
		"fin":
			_arden(delta)


## Se acercan. Cada sacudida los echa un poco para atrás, cada vez menos: la llama se va muriendo.
func _cercar(delta: float) -> void:
	_calma += delta
	_asusta = maxf(0.0, _asusta - delta)
	var k := clampf(_t / _falta, 0.0, 1.0)
	var titila := 0.12 * k * sin(_t * 17.0) * sin(_t * 5.0)
	_nino.lena.fuego.scale = Vector2.ONE * (lerpf(1.0, 0.2, k) + titila * 0.5)
	_cam.encuadrar(self, 0.0, lerpf(1.08, ZOOM, k), 60.0 * k)      # el encierro
	if _calma > PACIENCIA:
		for b in _rodear(0.0, 230.0, delta, 0.0):
			if absf(b.position.x - _nino.global_position.x) < 46.0 and absf(b.position.y - _nino.global_position.y) < 90.0:
				YvyMonte.atrapar(self, b, _nino)
				return
		return
	var empuje := lerpf(215.0, 45.0, k) if _asusta > 0.0 else 0.0
	_rodear(lerpf(LEJOS, ENCIMA + 14.0, pow(k, 0.8)), lerpf(75.0, 110.0, k), delta, PARED, empuje)
	if k >= 1.0:
		_nino.lena.fuego.encender(false)
		Ambiente.tocar(self, "fuego", -14.0, 1.9)
		Humo.en(_nino.get_parent(), _nino.lena.llama(), 5.0, 0.8)
		_pasar("apagada")


## Cada uno a su puesto alrededor del niño, de frente a él, unos de pie y otros como matas que se arrastran. pared: a esta
## distancia le cierran el paso. empuje: px/s que retroceden por la sacudida.
func _rodear(cerca: float, vel: float, delta: float, pared := PARED, empuje := 0.0) -> Array[YvyPora]:
	var x := _nino.global_position.x
	var orden := bichos.duplicate()
	orden.sort_custom(func(a, b): return absf(a.position.x - x) < absf(b.position.x - x))
	var puestos := {-1.0: 0, 1.0: 0}
	var paso := {-1.0: -INF, 1.0: INF}
	for i in orden.size():
		var b: YvyPora = orden[i]
		var lado := signf(b.position.x - x + 0.01)
		var hasta: float = cerca + puestos[lado] * 62.0
		if puestos[lado] == 0:
			paso[lado] = b.position.x - lado * pared
		puestos[lado] += 1
		var d := absf(b.position.x - x)
		if b.es_arbusto() and (bichos.find(b) % 4 != 3 or cerca < 100.0) and _t > 0.12 * i:
			b.levantarse(-lado)
		var v := 0.0                                      # hacia afuera (+) o hacia él (-)
		if empuje > 0.0 and d < 420.0:
			v = empuje
		elif d > hasta + 5.0:
			v = -(160.0 if d > 480.0 else vel)
		elif d < hasta - 12.0:
			v = vel
		if b.estado == YvyPora.Estado.CORRE:
			b.correr(lado * signf(v) if v != 0.0 else -lado, absf(v), -INF, INF, delta)
			b.animado.mirando = -lado                       # siempre de frente a él
		elif b.es_arbusto() and v != 0.0:
			b.arrastrar(lado * v * delta * 0.8)
	if pared > 0.0:
		_cerrar_paso(paso[-1.0], paso[1.0])
	return bichos


## Puede moverse, saltar y sacudir la leña, pero entre medio de ellos no pasa.
func _cerrar_paso(desde: float, hasta: float) -> void:
	var x := _nino.global_position.x
	var a := clampf(x, desde, hasta) if desde < hasta else (desde + hasta) / 2.0
	if absf(a - x) > 0.01:
		_nino.global_position.x = move_toward(x, a, 8.0)
		_nino.velocity.x = 0.0


## Sin fuego. Los tiene encima, quietos, y no se oye nada.
func _a_oscuras(delta: float) -> void:
	Viento.callado = true
	_rodear(ENCIMA, 60.0, delta)
	if _t > APAGADA:
		Viento.callado = false
		_sonido = Ambiente.tocar(self, "vendaval", -2.0)
		_pasar("viento")


## El vendaval: se dobla todo el monte, se les sacuden las cabezas, y la brasa revive y crece.
func _ventarron(delta: float) -> void:
	_soplar(delta, smoothstep(0.0, 1.2, _t))
	_cam.encuadrar(self, 0.0, lerpf(ZOOM, 1.3, smoothstep(0.2, 2.6, _t)), 60.0)      # se abre: se ve el monte entero doblado
	if _t > 1.8:
		_nino.lena.fuego.encender()
		_nino.lena.fuego.avivar(0.8)
		_nino.lena.fuego.scale = Vector2.ONE * lerpf(0.15, LLAMA, smoothstep(1.8, REVIVE, _t))
	_rodear(lerpf(ENCIMA, RESPETO, smoothstep(2.2, REVIVE, _t)), 90.0, delta)
	if _t > REVIVE:
		_pasar("ataca")


## Dobla todo el monte, a bocanadas, les agita las ramas de la cabeza y se lleva hojas por el aire.
func _soplar(delta: float, k: float) -> void:
	var bocanada := 0.75 + 0.25 * sin(_t * 2.6) + 0.12 * sin(_t * 6.1)
	Viento.tormenta = k * 4.2 * bocanada
	for b in bichos:
		if b.estado != YvyPora.Estado.CAE:
			b.agitar(k * bocanada)
	_hojas -= delta * k
	var fx := get_tree().get_first_node_in_group("efectos") as Efectos
	if _hojas <= 0.0 and fx:
		_hojas = 0.07
		fx.hojitas(_nino.global_position + Vector2(randf_range(-1100.0, 300.0), randf_range(-480.0, -30.0)), 3, 1.0, 620.0)


## Lo alcanzó con la leña: arde, y sale corriendo.
func _quemar(b: YvyPora) -> void:
	Ambiente.tocar(self, "fuego", 0.0, 0.9)
	_nino.lena.fuego.avivar(1.0)
	incendio = Incendio.new()
	add_child(incendio)
	incendio.iniciar(_nino, _esc, float(_cfg["agua_x"]) - 40.0)
	_contagio = YvyContagio.new(bichos, _nino, incendio, float(_cfg["agua_x"]))
	_contagio.prender(b)
	_cam.encuadrar(self, 90.0, 0.9)
	_pasar("fuego")


func _arden(delta: float) -> void:
	_nino.lena.fuego.scale = _nino.lena.fuego.scale.move_toward(Vector2.ONE, delta * 0.5)
	_contagio.paso(delta)
	if fase == "fuego":
		_soplar(delta, lerpf(1.0, 0.5, smoothstep(1.0, 7.0, _t)))


## Murió: todo apagado, y otra vez el cerco, más corto.
func reponer() -> void:
	Ambiente.apagar(_sonido, 0.5)
	_sonido = null
	if termino():
		return
	Viento.tormenta = 0.0
	Viento.callado = false
	for b in bichos:
		b.agitar(0.0)
	if incendio:
		incendio.apagar()
		incendio = null
	var cam := get_viewport().get_camera_2d() as Camara
	cam.soltar(self)
	_pasar("espera")
