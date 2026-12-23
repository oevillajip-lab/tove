class_name Grieta
extends Node2D
## Después de los charcos los Ao Ao vienen de frente: hay que correr para atrás, por lo quemado. Terremoto (sin control): la
## tierra se parte, ellos dan vueltas sin entender y vuelven. La única salida es bajar por la grieta (BajadaGrieta) y, abajo,
## la piedra todavía sigue (PiedraFinal). Hasta el terremoto, la boca de la grieta está tapada: es suelo como cualquiera.
## El recorrido está en grieta.json. cfg: {disparo_x, x, y (0: el lugar del mundo), frente_x (desde dónde vienen), tamanos}

const DATOS := "res://escenas/mundo_05/grieta.json"
const HUECOS := [0.0, 210.0, 390.0, 560.0, 800.0]
const DE_LA_BOCA := 430.0                # a esta distancia de la boca empieza a temblar

var nino: Nino
var escena: Escena
var fase := "espera"                     # espera, frente, sismo, vuelven, baja, fin
var bajada: BajadaGrieta
var final: PiedraFinal
var manada: Array[AoAo] = []
var abierta := false
var _cfg := {}
var _datos := {}
var _o := Vector2.ZERO
var _boca := Vector2.ZERO                # de x a x
var _y := 0.0
var _tapa: Node2D
var _tapa_solida: CollisionPolygon2D
var _t := 0.0
var _muerto := false
var _cam: Camara


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	escena = esc
	_cfg = cfg
	_datos = JSON.parse_string(FileAccess.get_file_as_string(DATOS))
	_o = Vector2(float(cfg["x"]), float(cfg["y"]))
	_boca = Vector2(_o.x + _datos["boca"][0], _o.x + _datos["boca"][1])
	_y = esc.terreno.altura_en(_boca.y + 40.0, _o.y + 700.0)
	bajada = BajadaGrieta.new()
	add_child(bajada)
	bajada.iniciar(n, _datos, _o)
	final = PiedraFinal.new()
	add_child(final)
	final.iniciar(n, esc.terreno, _datos, _o)
	bajada.al_fondo.connect(final.dejar)
	for t in cfg["tamanos"]:
		var a := AoAo.new()
		add_child(a)
		a.armar(n, esc.terreno, float(t))
		a.sentido = -1.0
		a.limite = -INF
		a.ritmo = randf_range(0.5, 1.1)
		a.vaiven = 40.0
		a.alcanzo.connect(func(_c): _atrapar())
		manada.append(a)
	if _abajo():
		_abrir(false)
		_reponer()
	else:
		_tapar()


func _abajo() -> bool:
	return nino.global_position.y > _y + 110.0


## La boca, tapada: un pedazo de suelo más.
func _tapar() -> void:
	var a := escena.terreno.altura_en(_boca.x - 14.0, _y - 300.0)
	var b := escena.terreno.altura_en(_boca.y + 14.0, _y - 300.0)
	var pts := PackedVector2Array([Vector2(_boca.x - 8, a), Vector2(_boca.x + 70, a + 4), Vector2(_boca.x + 150, b - 3),
		Vector2(_boca.y + 8, b), Vector2(_boca.y + 8, b + 60), Vector2(_boca.x + 120, b + 84), Vector2(_boca.x - 8, a + 60)])
	_tapa_solida = CollisionPolygon2D.new()
	_tapa_solida.polygon = pts
	escena.terreno.cuerpo.add_child(_tapa_solida)
	_tapa = Node2D.new()
	add_child(_tapa)
	Terreno.dibujar(_tapa, {"puntos": pts, "pasto": true}, escena.datos.get("pasto", {}))


func _abrir(con_ruido := true) -> void:
	abierta = true
	var fondo := Caverna.new()
	add_child(fondo)
	fondo.iniciar(escena, _y)
	if _tapa_solida:
		_tapa_solida.queue_free()
		_tapa_solida = null
	if _tapa:
		_tapa.queue_free()
		_tapa = null
	if not con_ruido:
		return
	var medio := (_boca.x + _boca.y) / 2.0
	var piedras := PiedrasQueCaen.new()
	add_child(piedras)
	for k in 7:
		piedras.soltar(Vector2(_boca.x + 24.0 + 31.0 * k, _y + 30.0), _y + 1500.0, 40.0 + 14.0 * (k % 3), false, 0.0)
	for k in 3:
		PiedrasQueCaen.polvo(self, Vector2(medio + (k - 1) * 90.0, _y + 6.0), 130.0, 22)
	Ambiente.tocar(self, "arbol_cae", 0.0, 0.5)
	_cam.temblar(22.0, 1.4)


func _pasar(f: String) -> void:
	fase = f
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	_cam = get_viewport().get_camera_2d() as Camara
	if not nino.activo:
		_muerto = true
		return
	if _muerto:
		_muerto = false
		_reponer()
	var x := nino.global_position.x
	match fase:
		"espera":
			if x > float(_cfg["frente_x"]) and nino.is_on_floor():
				_salen(x)
		"frente":
			if x < _boca.y + DE_LA_BOCA and nino.is_on_floor():
				_sismo()
		"sismo":
			_tiembla()
		"vuelven":
			if _abajo():
				for a in manada:                 # se frenan en la boca y miran para abajo
					a.limite = _boca.y - 30.0 + 105.0 * manada.find(a)
				bajada.reponer()
				_pasar("baja")
		"baja":
			if _t > 9.0 and manada[0].visible:
				_cam.soltar(self)
				for a in manada:
					a.visible = false
					a.gesto("quieto")
			elif _t < 7.0 and int(_t * 60.0) % 150 == 40:
				_ruge(-6.0 - _t * 2.0)
			if x > _o.x + float(_datos["otro_x"]) + 60.0:
				_pasar("fin")


## Aparecen por la derecha, ya corriendo.
func _salen(x: float) -> void:
	_pasar("frente")
	for i in manada.size():
		var a := manada[i]
		a.limite = -INF
		a.deja = 330.0 + HUECOS[i % HUECOS.size()]
		a.poner_en(minf(x + 1150.0 + HUECOS[i % HUECOS.size()], _o.x + 49300.0))
		a.visible = true
		a.perseguir()
	_cam.encuadrar(self, 40.0, 0.86)
	_ruge(0.0)


func _sismo() -> void:
	_pasar("sismo")
	nino.congelado = true
	_cam.encuadrar(self, 0.0, 0.8)
	Ambiente.tocar(self, "terremoto", 2.0, 0.8)
	_cam.temblar(16.0, 4.8)
	for i in manada.size():
		var a := manada[i]
		a.ir(nino.global_position.x + 400.0 + HUECOS[i] * 0.75, 330.0, "quieto")


## Todo se mueve; a los dos segundos se parte la tierra. Ellos miran para un lado y para el otro.
func _tiembla() -> void:
	if not abierta:
		nino.mirando = -1.0
	if int(_t * 60.0) % 22 == 5:
		PiedrasQueCaen.polvo(self, Vector2(_boca.y + randf_range(-420.0, 420.0), _y), 120.0, 8)
	if _t > 2.1 and not abierta:
		_abrir()
	for i in manada.size():
		var a := manada[i]
		if _t > 1.1 + 0.25 * i and _t < 4.4 and a.modo == AoAo.Modo.GESTO and a.tiempo() > 0.35 + 0.12 * i:
			a.encarar(-a.animado.mirando)
	if _t > 4.9:
		nino.congelado = false
		(get_parent() as Juego).punto_control = Vector2(_boca.y + 330.0, _y - 20.0)
		_volver()


func _volver() -> void:
	_pasar("vuelven")
	_cam.encuadrar(self, 0.0, 0.86)
	_ruge(0.0)
	for i in manada.size():
		var a := manada[i]
		a.limite = _boca.y + 20.0
		a.deja = 170.0 + HUECOS[i]
		get_tree().create_timer(0.7 + 0.15 * i, false).timeout.connect(func():
			if fase in ["vuelven", "baja"]:
				a.perseguir())


func _ruge(db: float) -> void:
	Ambiente.tocar(self, "pecari_grunido", db, 0.5)
	Ambiente.tocar(self, "jaguar_rugido", db - 4.0, 0.62)


func _atrapar() -> void:
	if not nino.activo:
		return
	nino.morir()
	nino.atrapado(true)
	nino.animado.speed_scale = 1.8
	_ruge(-2.0)


## Reapareció: cada cosa vuelve a como estaba en ese lugar.
func _reponer() -> void:
	nino.congelado = false
	if _cam:
		_cam.soltar(self)
	for a in manada:
		a.visible = false
		a.gesto("quieto")
	var x := nino.global_position.x
	if not _abajo():
		bajada.activa = false
		if not abierta:
			_pasar("espera")
			return
		for i in manada.size():
			manada[i].poner_en(x + 760.0 + HUECOS[i])
			manada[i].visible = true
		_volver()
		return
	_pasar("baja")
	_t = 20.0
	if x > _o.x + float(_datos["otro_x"]) - 20.0 and nino.pies_y() > _o.y + float(_datos["fondo_y"]) - 80.0:
		final.trabada(bajada.roca)
	elif nino.pies_y() > _o.y + float(_datos["fondo_y"]) - 40.0:
		final.reponer(bajada.roca)
	else:
		bajada.reponer()
