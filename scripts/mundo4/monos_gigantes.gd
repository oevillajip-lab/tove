class_name MonosGigantes
extends Node2D
## Una tropa grande de ka'i en los árboles gigantes de la bajada. Van de a varios a un lugar, avisan
## (gritan, tiemblan las hojas), lo sacuden un rato y paran TODOS: esa pausa es para moverse.
## Después eligen otro lugar al azar. Nunca sacuden dos a la vez: siempre hay paso libre.
## Si el niño está en la parte que sacuden, se suelta y cae; con el dedo apoyado puede sujetarse
## de la rama de abajo.
## cfg: {tipo: "monos_gigantes", x, y, cantidad, zonas: [[dx, dy, medio ancho, [[dx, dy], ...]], ...]}
##   (dy de la rama; las perchas de los monos, también desde x, y)

enum Estado { CALMA, AVISO, SACUDEN }

const CALMA := Vector2(2.6, 3.8)      # s con todos quietos o yendo a otro lugar
const AVISO := 1.15
const SACUDIDA := 1.9
const CERCA := 1500.0
const ALTO := 230.0                   # px arriba y abajo de la rama que cuentan como esa rama
const KAI := {"sentado": 3.0, "comer": 1.0, "caminar": 0.8, "saltar": 0.8, "gritar": 0.4}
const HOJAS := ["res://vegetacion/monte/planta_03.png", "res://vegetacion/monte/planta_07.png", "res://vegetacion/monte/planta_11.png"]

var nino: Nino
var estado := Estado.CALMA
var _t := 0.0
var _dura := 2.0
var _zonas: Array = []                # {p: Vector2, medio, perchas: Array[Vector2]}
var _zona := -1
var _monos: Array[Animado] = []
var _van: Array[Animado] = []         # los que fueron a sacudir
var _donde := {}                      # mono -> su percha
var _solto := false
var _golpe := 0.0


func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	z_index = 3
	process_physics_priority = -10
	var o := Vector2(float(cfg["x"]), float(cfg["y"]))
	var todas: Array[Vector2] = []
	for z in cfg["zonas"]:
		var perchas: Array[Vector2] = []
		for p in z[3]:
			perchas.append(o + Vector2(float(p[0]), float(p[1])))
			_hojas(perchas[-1])
		todas.append_array(perchas)
		_zonas.append({"p": o + Vector2(float(z[0]), float(z[1])), "medio": float(z[2]), "perchas": perchas})
	todas.shuffle()
	for i in mini(int(cfg.get("cantidad", 14)), todas.size()):
		var a := Animado.new()
		a.cargar("res://animales/mono_capuchino")
		a.mirando = -1.0 if randf() < 0.6 else 1.0
		a.position = todas[i]
		a.tam = randf_range(1.15, 1.4)
		add_child(a)
		var r := MonoRutina.new()
		r.name = "Rutina"
		a.add_child(r)
		r.armar(a, KAI)
		_monos.append(a)
		_donde[a] = todas[i]


## Un manojo delante de cada percha: el mono queda metido en la copa, nunca flotando.
func _hojas(donde: Vector2) -> void:
	for k in [[-0.4, 0.55], [0.45, 0.6]]:
		var h := Silueta.crear(HOJAS[randi() % HOJAS.size()], 56.0 * float(k[1]), Color.BLACK, 0.0, 4.0, donde.x + float(k[0]) * 90.0)
		h.offset = Vector2(-h.texture.get_width() / 2.0, -h.texture.get_height() * 0.5)
		h.position = donde + Vector2(float(k[0]) * 60.0, 14.0)
		h.flip_h = randf() < 0.5
		h.z_index = 1
		add_child(h)


static func _rutina(a: Animado) -> MonoRutina:
	return a.get_node("Rutina") as MonoRutina


func _physics_process(delta: float) -> void:
	_t += delta
	if _zonas.is_empty() or _lejos():
		return
	match estado:
		Estado.CALMA:
			if _zona < 0 and _t > 0.9:
				_elegir()
			if _t > _dura and _zona >= 0:
				_pasar(Estado.AVISO, AVISO)
				_gritar()
		Estado.AVISO:
			_sacudir(delta, 0.5)
			if _t > _dura:
				_solto = false
				_pasar(Estado.SACUDEN, SACUDIDA)
				Ambiente.tocar(self, "hojas", -4.0, 0.8)
		Estado.SACUDEN:
			_sacudir(delta, 1.9)
			if _t > 0.3 and not _solto and _en_la_zona():
				_soltar()
			if _t > _dura:
				_parar()


func _pasar(e: Estado, dura: float) -> void:
	estado = e
	_t = 0.0
	_dura = dura


func _lejos() -> bool:
	return not _zonas.any(func(z): return absf(z.p.x - nino.global_position.x) < CERCA)


## El próximo lugar: casi siempre cerca del niño (donde está o por donde va a pasar), nunca el mismo dos veces.
func _elegir() -> void:
	var antes := _zona
	var orden := range(_zonas.size())
	orden.sort_custom(func(a, b): return absf(_zonas[a].p.x - nino.global_position.x - 130.0) < absf(_zonas[b].p.x - nino.global_position.x - 130.0))
	orden.erase(antes)
	_zona = orden[0] if randf() < 0.5 else orden[randi() % mini(4, orden.size())]
	var perchas: Array[Vector2] = _zonas[_zona].perchas
	var cerca := _monos.duplicate()
	cerca.sort_custom(func(a, b): return a.position.distance_to(_zonas[_zona].p) < b.position.distance_to(_zonas[_zona].p))
	_van.clear()
	for i in mini(perchas.size(), cerca.size()):
		var m: Animado = cerca[i]
		_van.append(m)
		_ir(m, perchas[i])


## Va saltando por las perchas de en medio, nunca cruza el aire de una.
func _ir(m: Animado, hasta: Vector2) -> void:
	_donde[m] = hasta
	var r := _rutina(m)
	r.parar()
	r.libre = true
	var medios: Array[Vector2] = []
	for z in _zonas:
		for p in z.perchas:
			if (p.x - m.position.x) * (hasta.x - p.x) > 0.0:
				medios.append(p)
	medios.sort_custom(func(a, b): return absf(a.x - m.position.x) < absf(b.x - m.position.x))
	var camino: Array[Vector2] = []
	var ultimo := m.position
	for p in medios:
		if ultimo.distance_to(hasta) > 330.0 and ultimo.distance_to(p) > 190.0:
			camino.append(p)
			ultimo = p
	camino.append(hasta)
	if m.position.distance_to(hasta) > 12.0:
		r.viajar(camino, 8.0)


func _gritar() -> void:
	Ambiente.tocar(self, "hojas", -12.0, 1.3)
	for m in _van:
		var r := _rutina(m)
		if not r.viajando:
			r.parar()
		m.mirando = signf(nino.global_position.x - m.position.x + 0.1)


func _sacudir(delta: float, fuerza: float) -> void:
	for m in _van:
		if not _rutina(m).viajando:
			_rutina(m).libre = false
			m.poner("sacudir", -1, 0.45 + fuerza * 0.35)
	_golpe -= delta
	if _golpe > 0.0:
		return
	_golpe = 0.42
	var p: Vector2 = _zonas[_zona].p
	var cerca: Arbol = null
	for a in get_tree().get_nodes_in_group("arboles"):
		if a is Arbol and (cerca == null or absf(a.global_position.x - p.x) < absf(cerca.global_position.x - p.x)):
			cerca = a
	if cerca:
		cerca.sacudir(p + Vector2(randf_range(-1.0, 1.0) * _zonas[_zona].medio, -randf_range(20.0, 160.0)), fuerza)


## Paran todos, también los que estaban en otra cosa: silencio. Es el momento de cruzar.
func _parar() -> void:
	_pasar(Estado.CALMA, randf_range(CALMA.x, CALMA.y))
	for m in _monos:
		var r := _rutina(m)
		if not r.viajando:
			r.parar()
			m.poner("sentado", 0)
			get_tree().create_timer(randf_range(0.8, 1.6)).timeout.connect(func():
				if is_instance_valid(m) and not m in _van:
					r.soltar())
	_van.clear()
	_zona = -1


func _en_la_zona() -> bool:
	var d: Vector2 = nino.global_position - _zonas[_zona].p
	return nino.activo and (nino.en_rama or nino._ramas.colgado()) and absf(d.x) < _zonas[_zona].medio and absf(d.y) < ALTO


func _soltar() -> void:
	_solto = true
	for modulo in ["_ramas", "_liana"]:
		nino.get(modulo).abortar()
	nino._ramas.atravesar(0.22)          # pasa por esta rama; la de abajo ya lo ataja o lo sujeta
	nino.velocity = Vector2(nino.mirando * 40.0, -40.0)
