class_name Grieta
extends Node2D
## Pasando los charcos están los Ao Ao, plantados: no vienen (le temen al Pombero, que anda cerca) y mientras no vengan no pasa
## nada: se puede volver. Hay que descubrir que se los provoca acercándose: rugen y salen a cazarlo. Se corre para atrás, por lo
## quemado, y cuando ya lo alcanzan, terremoto (sin control): la
## tierra se parte, ellos dan vueltas sin entender y vuelven. La única salida es bajar por la grieta (BajadaGrieta) y, abajo,
## la piedra todavía sigue (PiedraFinal). Hasta el terremoto, la boca de la grieta está tapada: es suelo como cualquiera.
## Desde que lo rodean los Yvy Póra hasta tirarse a la grieta es un solo tramo: el que muere vuelve a antes del cerco, con la tierra
## entera otra vez. Ya adentro, el que muere aparece en el borde y los Ao Ao no están más.
## El recorrido está en grieta.json. cfg: {disparo_x, x, y (0: el lugar del mundo), frente_x (dónde está plantado el primero), tamanos}

const DATOS := "res://escenas/mundo_05/grieta.json"
const PROVOCA := 780.0                   # acercándose a esto del primero, salen
const RUGEN := 1.0                       # s de rugido antes de correr: su ventaja
const PISANDO := 400.0                   # a esto lo tienen cuando se abre la tierra
const DE_LA_BOCA := 430.0                # a esta distancia de la boca empieza a temblar

var nino: Nino
var escena: Escena
var fase := "espera"                     # espera, ruge, frente, sismo, vuelven, borde (murió adentro), baja, fin
var bajada: BajadaGrieta
var final: PiedraFinal
var manada: ManadaAoAo
var abierta := false
var _entro := false                      # ya se tiró: escapó de los Ao Ao
var _fondo: Caverna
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
	add_to_group("peligros")
	manada = ManadaAoAo.new()
	add_child(manada)
	manada.iniciar(n, esc.terreno, cfg["tamanos"])
	manada.alcanzo.connect(_atrapar)
	for a in manada.todos:
		a.rumbo = -1.0
		a.sentido = -1.0
		a.limite = -INF
	if _abajo():
		_entro = true
		_abrir(false)
		_reponer()
	else:
		_tapar()
		manada.apostar(float(cfg["frente_x"]), -1.0)


func acecha() -> bool:
	return fase in ["ruge", "frente", "sismo", "vuelven"]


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
	_fondo = Caverna.new()
	add_child(_fondo)
	_fondo.iniciar(escena, _y)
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


## Murió antes de tirarse: la tierra está entera, como si no hubiera pasado nada.
func _sanar() -> void:
	abierta = false
	_fondo.queue_free()
	_tapar()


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
			manada.vigilar(delta, -1.0)
			if x > manada.todos[0].position.x - PROVOCA and nino.is_on_floor():
				_rugen()
		"ruge":
			if _t > RUGEN:
				_pasar("frente")
				manada.perseguir()
		"frente":
			_apurar(x)
			if x < _boca.y + DE_LA_BOCA and nino.is_on_floor():
				_sismo()
		"sismo":
			_tiembla()
		"vuelven", "borde":
			if _abajo():
				if not _entro:
					_entro = true
					(get_parent() as Juego).punto_control = Vector2(_boca.y + 80.0, _y - 20.0)
				for a in manada.todos:           # se frenan en la boca y miran para abajo
					a.limite = _boca.y - 30.0
				bajada.reponer()
				_pasar("baja")
		"baja":
			if _t > 9.0 and not manada.visibles().is_empty():
				_cam.soltar(self)
				manada.guardar()
			elif _t < 7.0 and int(_t * 60.0) % 150 == 40:
				manada.ruge(-6.0 - _t * 2.0)
			if x > _o.x + float(_datos["otro_x"]) + 60.0:
				_pasar("fin")


## Se acercó demasiado: un ruidazo, todos juntos, y salen.
func _rugen() -> void:
	_pasar("ruge")
	for a in manada.todos:
		a.limite = -INF
		a.gesto("encabritarse")
		a.encarar(-1.0)                      # el que estaba de espaldas primero se da vuelta
	_cam.encuadrar(self, 40.0, 0.86)
	_cam.temblar(9.0, 0.9)
	manada.ruge(2.0)


## Corren lo justo para tenerlo encima al llegar a la boca (en los charcos van todos más lento). Si se frena, lo agarran.
func _apurar(x: float) -> void:
	var va := -nino.velocity.x
	if va < 120.0:
		manada.cazar(450.0)
		return
	var gap := absf(manada.por_cercania(x)[0].position.x - x)
	var falta := maxf(0.4, (x - _boca.y - DE_LA_BOCA) / va)
	manada.cazar(clampf(va + (gap - PISANDO) / falta, va * 0.9, 520.0))


func _sismo() -> void:
	_pasar("sismo")
	nino.congelado = true
	_cam.encuadrar(self, 0.0, 0.8)
	Ambiente.tocar(self, "terremoto", 2.0, 0.8)
	_cam.temblar(16.0, 4.8)
	var fila := manada.por_cercania(nino.global_position.x)
	for i in fila.size():
		fila[i].ir(maxf(fila[i].position.x - 60.0, nino.global_position.x + PISANDO + AoAo.LUGAR * i), 330.0, "quieto")


## Todo se mueve; a los dos segundos se parte la tierra. Ellos miran para un lado y para el otro.
func _tiembla() -> void:
	if not abierta:
		nino.mirando = -1.0
	if int(_t * 60.0) % 22 == 5:
		PiedrasQueCaen.polvo(self, Vector2(_boca.y + randf_range(-420.0, 420.0), _y), 120.0, 8)
	if _t > 2.1 and not abierta:
		_abrir()
	for i in manada.todos.size():
		var a := manada.todos[i]
		if _t > 1.1 + 0.25 * i and _t < 4.4 and a.modo == AoAo.Modo.GESTO and a.hace > 0.35 + 0.12 * i:
			a.encarar(-a.animado.mirando)
	if _t > 4.9:
		nino.congelado = false
		_volver()


func _volver() -> void:
	_pasar("vuelven")
	_cam.encuadrar(self, 0.0, 0.86)
	manada.ruge(0.0)
	manada.cazar(0.0)
	manada.deja(170.0)
	var fila := manada.por_cercania(nino.global_position.x)
	for i in fila.size():
		var a := fila[i]
		a.limite = _boca.y + 20.0
		get_tree().create_timer(0.7 + 0.15 * i, false).timeout.connect(func():
			if fase in ["vuelven", "baja"]:
				a.perseguir())


func _atrapar() -> void:
	if not nino.activo:
		return
	nino.morir()
	nino.atrapado(true)
	nino.animado.speed_scale = 1.8
	manada.ruge(-2.0)


## Reapareció: cada cosa vuelve a como estaba en ese lugar.
func _reponer() -> void:
	nino.congelado = false
	if _cam:
		_cam.soltar(self)
	manada.guardar()
	var x := nino.global_position.x
	if not _abajo():
		bajada.activa = false
		final.olvidar()
		if _entro:
			_pasar("borde")
			return
		if abierta:
			_sanar()
		_pasar("espera")
		manada.apostar(float(_cfg["frente_x"]), -1.0)
		return
	_pasar("baja")
	_t = 20.0
	if x > _o.x + float(_datos["otro_x"]) - 20.0 and nino.pies_y() > _o.y + float(_datos["fondo_y"]) - 80.0:
		final.trabada(bajada.roca)
	elif nino.pies_y() > _o.y + float(_datos["fondo_y"]) - 40.0:
		final.reponer(bajada.roca)
	else:
		final.olvidar()
		bajada.reponer()
