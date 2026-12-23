class_name YvyCerco
extends Node2D
## Rodeado: los Yvy Póra de la última tierra se paran todos y se acercan despacito, unos de pie y otros como matas que se
## mueven, y la cámara se va cerrando con ellos. Sacudir la leña los aleja un poquito; si no, lo agarran. Cuando la llama ya
## casi no da, los tiene encima, esperando que se apague. Ahí llega el viento, primero sin ruido: se doblan los árboles, a
## ellos se les sacuden las ramas de la cabeza y la llama se aviva. Uno se le tira igual, y se prende: se pasan el fuego entre
## ellos (YvyContagio) y el monte empieza a arder de a poco (Incendio). El viento lo salvó. La segunda vez es más corto.
## cfg: {x (dónde lo encierran), agua_x (el primer charco), fin_x}

const DURA := 15.0
const PACIENCIA := 5.5         # s sin sacudir la leña hasta que se le van encima
const CERCA := 100.0           # lo más cerca que llegan mientras la llama da
const ENCIMA := 64.0           # ... y cuando se está apagando
const BRASA := 0.2             # tamaño de la llama a punto de apagarse
const ACECHAN := 2.2           # s encima de él, esperando
const SOPLA := 4.2             # s de viento antes de que uno se tire
const SALTO := 0.5
const ZOOM := 1.75

var bichos: Array[YvyPora] = []
var fase := "espera"           # espera, cerco, acecho, viento, salta, fuego, fin
var incendio: Incendio
var _cfg := {}
var _nino: Nino
var _esc: Escena
var _t := 0.0
var _falta := DURA
var _calma := 0.0              # s desde la última sacudida
var _asusta := 0.0
var _visto := false
var _sonido: AudioStreamPlayer
var _saltador: YvyPora
var _salta_de := 0.0
var _hojas := 0.0
var _contagio: YvyContagio


func iniciar(cfg: Dictionary, n: Nino, esc: Escena, suyos: Array[YvyPora]) -> void:
	_cfg = cfg
	_nino = n
	_esc = esc
	bichos = suyos
	add_to_group("miedo_fuego")


func manda() -> bool:
	return fase != "espera"


func termino() -> bool:
	return fase in ["fuego", "fin"] and _nino.global_position.x > float(_cfg["agua_x"])


## La grieta pasa por abajo: ahí no lo rodea nadie.
func _en_su_piso() -> bool:
	return bichos.any(func(b): return absf(b.position.y - _nino.global_position.y) < 400.0)


func _pasar(f: String) -> void:
	fase = f
	_t = 0.0


## Un golpe de leña: los que están cerca retroceden un poco y se quedan quietos.
func espantar(desde: Vector2, _radio: float) -> void:
	if fase == "cerco" and desde.distance_to(_nino.global_position) < 300.0:
		_calma = 0.0
		_asusta = 0.55


func _physics_process(delta: float) -> void:
	if not _nino.activo:
		return
	_t += delta
	var cam := get_viewport().get_camera_2d() as Camara
	match fase:
		"espera":
			if _nino.global_position.x > float(_cfg["x"]) and _nino.lena.tiene and _nino.is_on_floor() and _en_su_piso():
				if _visto:
					_falta = 7.0
				_visto = true
				_calma = 0.0
				cam.encuadrar(self, 0.0, 1.08)
				_pasar("cerco")
		"cerco":
			_cercar(delta)
		"acecho":
			_acechar(delta)
		"viento":
			_ventarron(delta)
		"salta":
			_saltar()
		"fuego":
			_arden(delta)
			if _nino.global_position.x > float(_cfg["fin_x"]):
				cam.soltar(self)
				Viento.tormenta = 0.0
				Ambiente.apagar(_sonido, 4.0)
				_nino.lena.apagar()
				_pasar("fin")
		"fin":
			_arden(delta)


func _cercar(delta: float) -> void:
	_calma += delta
	_asusta = maxf(0.0, _asusta - delta)
	var x := _nino.global_position.x
	if not _nino.lena.tiene:                     # la soltó: se le vienen todos
		_calma = 99.0
	var k := clampf(_t / _falta, 0.0, 1.0)
	_nino.lena.fuego.scale = Vector2.ONE * lerpf(1.0, 0.34, k)
	(get_viewport().get_camera_2d() as Camara).encuadrar(self, 0.0, lerpf(1.08, ZOOM, k))      # el encierro
	if int(_t * 60.0) % 75 == 0:                 # chispas que caen y los hacen saltar para atrás
		_nino.lena.fuego.avivar(0.5)
	var puestos := {-1.0: 0, 1.0: 0}
	var orden := bichos.duplicate()
	orden.sort_custom(func(a, b): return absf(a.position.x - x) < absf(b.position.x - x))
	for i in orden.size():
		var b: YvyPora = orden[i]
		var lado := signf(b.position.x - x + 0.01)
		var puesto: int = puestos[lado]
		puestos[lado] += 1
		var mata: bool = bichos.find(b) % 4 == 3          # uno de cada cuatro viene como mata
		var hasta := lerpf(250.0, CERCA, k) + puesto * 74.0
		if _calma > PACIENCIA:
			hasta = 0.0
		var d := absf(b.position.x - x)
		if b.es_arbusto() and not mata and _t > 0.12 * i:
			b.levantarse(-lado)
		var paso := 0.0
		if _asusta > 0.0 and d < 420.0:
			paso = 215.0
		elif d > hasta + 6.0 and (_calma > 1.5 or _t < 4.0):
			paso = -(150.0 if d > 520.0 else 62.0) if _calma <= PACIENCIA else -230.0
		if b.estado == YvyPora.Estado.CORRE:
			b.correr(lado * signf(paso) if paso != 0.0 else -lado, absf(paso), -INF, INF, delta)
			b.animado.mirando = -lado                       # siempre de frente a él
		elif b.es_arbusto() and paso != 0.0 and d < 900.0:
			b.arrastrar(lado * paso * delta * 0.8)
		if d < 46.0 and absf(b.position.y - _nino.global_position.y) < 90.0:
			YvyMonte.atrapar(self, b, _nino)
			return
	if k >= 1.0 and _calma < PACIENCIA:
		_nino.congelado = true
		_pasar("acecho")


## La llama titila y se achica; ellos ya están encima, quietos, esperando que se apague.
func _acechar(delta: float) -> void:
	var titila := 0.05 * sin(_t * 17.0) * sin(_t * 5.0)
	_nino.lena.fuego.scale = Vector2.ONE * (lerpf(0.34, BRASA, minf(1.0, _t / 1.2)) + titila)
	_arrimar(ENCIMA, 85.0, delta)
	if _t > ACECHAN:
		_pasar("viento")


## Cada uno a su puesto alrededor del niño, de frente a él; si ya llegó, se queda quieto.
func _arrimar(cerca: float, vel: float, delta: float) -> void:
	var x := _nino.global_position.x
	var orden := bichos.duplicate()
	orden.sort_custom(func(a, b): return absf(a.position.x - x) < absf(b.position.x - x))
	var puestos := {-1.0: 0, 1.0: 0}
	for b: YvyPora in orden:
		var lado := signf(b.position.x - x + 0.01)
		var hasta: float = cerca + puestos[lado] * 58.0
		puestos[lado] += 1
		if b.es_arbusto():
			b.levantarse(-lado)
		var falta := absf(b.position.x - x) - hasta
		b.correr(-lado, vel if falta > 4.0 else 0.0, -INF, INF, delta)


## El viento: primero se ve (se dobla el monte, se les agitan las cabezas), después se oye. La llama revive.
func _ventarron(delta: float) -> void:
	_soplar(delta, smoothstep(0.0, 1.8, _t))
	if _sonido == null and _t > 1.3:
		_sonido = Ambiente.tocar(self, "vendaval", -3.0)
	_nino.lena.fuego.scale = Vector2.ONE * lerpf(BRASA, 1.9, smoothstep(1.4, 3.4, _t))
	if _t > 1.4:
		_nino.lena.fuego.avivar(0.7)
	for b in bichos:
		b.agitar(smoothstep(0.2, 1.6, _t))
	_arrimar(lerpf(ENCIMA, ENCIMA + 26.0, smoothstep(1.8, 3.4, _t)), 40.0, delta)
	if _t > SOPLA:
		_saltador = null
		for b in bichos:                             # el más cercano del lado de atrás; si no hay, el más cercano
			var d := _nino.global_position.x - b.position.x
			if b.estado == YvyPora.Estado.CORRE and (_saltador == null or _lejania(d) < _lejania(_nino.global_position.x - _saltador.position.x)):
				_saltador = b
		_salta_de = _saltador.position.x
		_pasar("salta")


## Dobla todo el monte, a bocanadas, y se lleva hojas por el aire.
func _soplar(delta: float, k: float) -> void:
	Viento.tormenta = k * (2.7 + 0.6 * sin(_t * 2.6) + 0.3 * sin(_t * 6.1))
	_hojas -= delta * k
	var fx := get_tree().get_first_node_in_group("efectos") as Efectos
	if _hojas <= 0.0 and fx:
		_hojas = 0.09
		fx.hojitas(_nino.global_position + Vector2(randf_range(-1300.0, 500.0), randf_range(-520.0, -40.0)), 3, 1.4)


static func _lejania(d: float) -> float:
	return d if d > 0.0 else 600.0 - d


## Se le tira encima igual, y la llama lo prende.
func _saltar() -> void:
	var b := _saltador
	var f := minf(1.0, _t / SALTO)
	var lado := signf(_salta_de - _nino.global_position.x + 0.01)
	b.animado.mirando = -lado
	b.saltar(f, lerpf(_salta_de, _nino.global_position.x + 34.0 * lado, f))
	if f < 1.0:
		return
	b.estado = YvyPora.Estado.CORRE
	Ambiente.tocar(self, "fuego", 0.0, 0.9)
	_nino.lena.fuego.avivar(1.0)
	var x := _nino.global_position.x
	incendio = Incendio.new()
	add_child(incendio)
	incendio.iniciar(_nino, _esc, x - 420.0, float(_cfg["agua_x"]) - 40.0)
	_contagio = YvyContagio.new(bichos, _nino, incendio, float(_cfg["agua_x"]))
	_contagio.prender(b)
	_nino.congelado = false
	(get_viewport().get_camera_2d() as Camara).encuadrar(self, 90.0, 0.9)
	_pasar("fuego")


func _arden(delta: float) -> void:
	_nino.lena.fuego.scale = _nino.lena.fuego.scale.move_toward(Vector2.ONE, delta)
	_contagio.paso(delta)
	if fase == "fuego":
		_soplar(delta, lerpf(1.0, 0.45, smoothstep(0.0, 5.0, _t)))


## Murió: otra vez el cerco, más corto.
func reponer() -> void:
	Ambiente.apagar(_sonido, 0.5)
	_sonido = null
	if termino():
		return
	Viento.tormenta = 0.0
	for b in bichos:
		b.agitar(0.0)
	if incendio:
		incendio.apagar()
		incendio = null
	_nino.congelado = false
	(get_viewport().get_camera_2d() as Camara).soltar(self)
	_pasar("espera")
