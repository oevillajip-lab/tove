class_name YvyCerco
extends Node2D
## Rodeado: los Yvy Póra de la última tierra se paran todos y se acercan despacito, unos de pie y otros como matas que se
## mueven. Sacudir la leña los aleja un poquito; si no, lo agarran. La leña se va apagando y, cuando están encima, llega un
## vendaval: la llama se aviva, ellos se prenden y corren ardiendo, y el fuego avanza desde atrás (Incendio). En los charcos
## caen y se consumen. La segunda vez que se intenta, el cerco es más corto; una vez prendido el monte no se repite.
## cfg: {x (dónde lo encierran), agua_x (el primer charco), fin_x}

const DURA := 15.0
const PACIENCIA := 5.5         # s sin sacudir la leña hasta que se le van encima
const CERCA := 95.0            # lo más cerca que se quedan

var bichos: Array[YvyPora] = []
var fase := "espera"           # espera, cerco, viento, fuego, fin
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
var _hasta_agua: Array[float] = []


func iniciar(cfg: Dictionary, n: Nino, esc: Escena, suyos: Array[YvyPora]) -> void:
	_cfg = cfg
	_nino = n
	_esc = esc
	bichos = suyos
	for i in bichos.size():
		_hasta_agua.append(float(cfg["agua_x"]) + 30.0 + fposmod(i * 57.0, 190.0))
	add_to_group("miedo_fuego")


func manda() -> bool:
	return fase != "espera"


func termino() -> bool:
	return fase in ["fuego", "fin"] and _nino.global_position.x > float(_cfg["agua_x"])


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
			if _nino.global_position.x > float(_cfg["x"]) and _nino.lena.tiene and _nino.is_on_floor():
				if _visto:
					_falta = 7.0
				_visto = true
				_calma = 0.0
				cam.encuadrar(self, 0.0, 1.08)
				_pasar("cerco")
		"cerco":
			_cercar(delta)
		"viento":
			_ventarron()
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
		_sonido = Ambiente.tocar(self, "vendaval", -3.0)
		Viento.tormenta = 1.0
		_pasar("viento")


## El vendaval: todo se dobla, la llama se agranda y el fuego les salta a ellos, de atrás hacia adelante.
func _ventarron() -> void:
	_nino.lena.fuego.scale = Vector2.ONE * lerpf(0.34, 2.7, smoothstep(0.7, 1.7, _t))
	if _t > 0.7:
		_nino.lena.fuego.avivar(0.8)
	for b in bichos:
		if b.es_arbusto():
			b.levantarse(signf(_nino.global_position.x - b.position.x))
		elif b.estado == YvyPora.Estado.CORRE:
			b.animado.poner("caminar", -1, 0.25)
		if _t > 1.5 + clampf((b.position.x - _nino.global_position.x + 500.0) / 900.0, 0.0, 1.2):
			if b.scale.x > 0.0 and not b.has_meta("arde"):
				b.set_meta("arde", true)
				b.arder()
				Ambiente.tocar(self, "fuego", -8.0, 1.2)
	if _t > 2.9:
		_prender()


func _prender() -> void:
	for b in bichos:
		if not b.has_meta("arde"):
			b.set_meta("arde", true)
			b.arder()
	if incendio:
		incendio.queue_free()
	incendio = Incendio.new()
	add_child(incendio)
	incendio.iniciar(_nino, _esc, _nino.global_position.x - 520.0, float(_cfg["agua_x"]) - 40.0)
	_nino.congelado = false
	(get_viewport().get_camera_2d() as Camara).encuadrar(self, 90.0, 0.9)
	_pasar("fuego")


## Corren ardiendo para el lado del agua (los de atrás, perdidos entre las llamas) y ahí caen y se consumen.
func _arden(delta: float) -> void:
	_nino.lena.fuego.scale = _nino.lena.fuego.scale.move_toward(Vector2.ONE, delta)
	for i in bichos.size():
		var b := bichos[i]
		if b.estado != YvyPora.Estado.CORRE:
			continue
		var meta := _hasta_agua[i]
		b.correr(1.0, 262.0 + 23.0 * (i % 6), -INF, meta, delta)
		if b.position.x >= meta - 1.0 or _t > 6.0 + 0.9 * (i % 7) or b.position.x < incendio.x - 60.0:
			b.caer()


## Murió: antes del fuego, otra vez el cerco (más corto); después, el monte ya ardiendo desde el punto de control.
func reponer() -> void:
	var ardia := fase in ["viento", "fuego", "fin"]
	Ambiente.apagar(_sonido, 0.5)
	if termino():
		return
	Viento.tormenta = 0.0
	for b in bichos:
		b.remove_meta("arde")
	_nino.congelado = false
	(get_viewport().get_camera_2d() as Camara).soltar(self)
	if not ardia or _nino.global_position.x < float(_cfg["x"]) - 60.0:
		_pasar("espera")
		return
	Viento.tormenta = 1.0
	_sonido = Ambiente.tocar(self, "vendaval", -3.0)
	for i in bichos.size():
		bichos[i].position.x = _nino.global_position.x + 260.0 + 90.0 * i
		bichos[i].levantarse(1.0)
	_prender()
