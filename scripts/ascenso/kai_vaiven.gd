class_name KaiVaiven
extends RefCounted
## El ir y venir de los ka'i por el árbol: saltan de rama en rama, cambian de lugar arriba y,
## cada tanto, dos o tres bajan bien a la vista (ramas peladas o el pasto, al pie del árbol), se
## quedan unos segundos y vuelven a subir. Si el niño se les acerca, suben enseguida. Pueden estar todos arriba, pero nunca por mucho rato: siempre hay otra
## oportunidad de pegarles.
## Lugares: donde arranca cada mono más "altos" y "bajos" de la cfg ([dx, y], sobre ramas del dibujo o el suelo).

const ALCANCE := 360.0                    # px sobre el suelo: más arriba la piedra ya no llega
const ARRIBA := Vector2(1.0, 2.2)         # s con todos arriba antes de que baje alguno
const ABAJO := Vector2(5.0, 8.0)          # s que se queda abajo, a tiro
const SUSTO := 190.0                      # px: con el niño más cerca que esto no bajan ahí
const CAMBIAN := Vector2(1.2, 2.6)        # s entre un cambio de lugar y otro, arriba

var _altos: Array[Vector2] = []
var _bajos: Array[Vector2] = []
var _lugar := {}                          # mono -> su lugar (o al que está yendo)
var _queda := {}                          # mono -> s que le quedan abajo
var _bajan := 1.0
var _cambian := 2.0


## [[dx, y], ...] de la cfg, en el mundo.
static func puntos(lista: Array, x: float) -> Array[Vector2]:
	var r: Array[Vector2] = []
	for p in lista:
		r.append(Vector2(x + float(p[0]), float(p[1])))
	return r


func iniciar(monos: Array[Animado], altos: Array[Vector2], bajos: Array[Vector2], suelo: float) -> void:
	_altos = altos
	_bajos = bajos
	for m in monos:
		_lugar[m] = m.position
		if suelo - m.position.y < ALCANCE:
			_bajos.append(m.position)
			_queda[m] = randf_range(ABAJO.x, ABAJO.y)
		else:
			_altos.append(m.position)


## Devuelve el mono que recién salió hacia abajo (o null): Kai sacude un poco el árbol.
func paso(monos: Array[Animado], nino: Vector2, delta: float) -> Animado:
	for m in _lugar.keys():               # los espantados dejan su lugar libre
		if not m in monos:
			_lugar.erase(m)
			_queda.erase(m)
	for m in _queda.keys():
		if not _rutina(m).viajando:
			_queda[m] -= delta
			if m.position.distance_to(nino) < SUSTO:
				_queda[m] = 0.0
		if _queda[m] <= 0.0 and _mover(m, _altos):
			_queda.erase(m)
	_cambian -= delta
	if _cambian <= 0.0:
		_cambian = randf_range(CAMBIAN.x, CAMBIAN.y)
		_mover(_uno_de_arriba(monos), _altos)
	if not _queda.is_empty():
		_bajan = randf_range(ARRIBA.x, ARRIBA.y)
		return null
	_bajan -= delta
	if _bajan > 0.0:
		return null
	var baja: Animado = null
	var lejos: Array[Vector2] = _bajos.filter(func(p): return p.distance_to(nino) > SUSTO)
	for i in randi_range(2, 3):
		var m := _uno_de_arriba(monos)
		if _mover(m, lejos):
			_queda[m] = randf_range(ABAJO.x, ABAJO.y)
			baja = m
	return baja


func _uno_de_arriba(monos: Array[Animado]) -> Animado:
	var libres := monos.filter(func(m): return not _queda.has(m) and _puede(m))
	return null if libres.is_empty() else libres.pick_random()


static func _rutina(m: Animado) -> MonoRutina:
	return m.get_node("Rutina") as MonoRutina


static func _puede(m: Animado) -> bool:
	return _rutina(m).libre and not _rutina(m).viajando


## Lo manda a un lugar libre de la lista. Si queda lejos, pasa antes por una rama intermedia.
func _mover(m: Animado, lista: Array[Vector2]) -> bool:
	if m == null or not _puede(m):
		return false
	var ocupados := _lugar.values()
	var libres := lista.filter(func(p): return not p in ocupados)
	if libres.is_empty():
		return false
	var hasta: Vector2 = libres.pick_random()
	var camino: Array[Vector2] = [hasta]
	var directo := m.position.distance_to(hasta)
	var mejor := directo * 0.8
	var medio := Vector2.INF
	for p in _altos + _bajos:
		var tramo := maxf(m.position.distance_to(p), p.distance_to(hasta))
		if tramo < mejor and not p in ocupados:
			mejor = tramo
			medio = p
	if directo > 150.0 and medio != Vector2.INF:
		camino.push_front(medio)
	_lugar[m] = hasta
	_rutina(m).viajar(camino, 10.0 if hasta in _bajos else MonoRutina.PASEO)
	return true
