class_name Kai
extends Node2D
## Los ka'i (monos capuchinos) del Mundo 3, tramo 6: una tropa grande vigila el árbol por donde
## se sube. Si el niño trepa a la vista, el más cercano sacude la rama y lo tira (cae al suelo,
## sin morir: solo vigilan las ramas bajas, "alto" sobre el suelo). Para pasar hay que
## espantarlos a pedradas (piedras de la pedrera de después de la cueva, apuntando con el dedo):
## el que recibe la piedra grita y se va por la copa; con "espanta" pedradas se va toda la tropa.
## Cada mono hace lo suyo, a su ritmo (MonoRutina): sentado, come, camina por la rama, salta,
## grita; metido entre hojas. Cuando sacuden, se sacude el árbol (la copa y caen hojas).
## La primera vez que el niño llega, los carayás aúllan (uno sentado, otro en cuatro patas,
## los demás siguen en lo suyo) y los ka'i reaccionan cada uno a su manera; de nuevo solo si
## se aleja mucho y regresa.
## cfg: {tipo: "kai", x (el tronco), suelo_y, monos: [[dx, y], ...], ancho, alto: [min, max],
##       carayas: [[dx, y], ...] (en la misma copa), espanta (pedradas para que se vayan todos),
##       altos, bajos: [[dx, y], ...] (más ramas por donde se mueven; a las bajas llega la piedra: KaiVaiven),
##       huida: [[dx, y], ...] (por dónde se escapan: copa, repisa, bultos, cima, lejos)}
## Mientras vigilan, cada tanto uno sacude el árbol al azar (así se entiende por qué tiran al niño).

enum Estado { VIGILAN, SACUDEN, SE_FUERON }

const ANIM := "res://animales/mono_capuchino"
const CORO := 900.0                  # desde acá, la primera vez, gritan todos
const CERCA := 1100.0                # desde acá se mueven por el árbol y lo sacuden
const OLVIDA := 2400.0               # si se aleja más que esto, al volver gritan otra vez
const AULLIDO := 5.9                 # s que dura sonidos/caraya_aullido.ogg
const PEGA := 60.0                   # una piedra a esta distancia de un mono le pega
const KAI := {"sentado": 3.0, "comer": 1.0, "caminar": 1.5, "saltar": 1.0, "gritar": 0.6}
const CARAYA := {"sentado": 3.0, "caminar": 1.2, "saltar": 0.6, "aullar": 0.4, "aullar_patas": 0.3}
const HOJAS := ["res://vegetacion/monte/planta_03.png", "res://vegetacion/monte/planta_07.png", "res://vegetacion/monte/planta_11.png"]

var nino: Nino
var estado := Estado.VIGILAN
var x := 0.0
var suelo := 0.0
var _ancho := 260.0
var _alto := Vector2(60.0, 380.0)
var _espanta := 3
var _monos: Array[Animado] = []
var _carayas: Array[Animado] = []
var _canto := false
var _t := 0.0
var _soltando := 0.0
var _arbol: Arbol
var _cerca: Animado
var _huida: Array[Vector2] = []
var _azar := 3.0
var _piedras: PiedrasQueCaen
var _vaiven := KaiVaiven.new()


func iniciar(cfg: Dictionary, n: Nino, _terreno: Terreno = null) -> void:
	nino = n
	process_physics_priority = -10       # antes que el niño: lo suelta en el mismo cuadro
	z_index = 3
	add_to_group("blancos")
	_piedras = PiedrasQueCaen.new()
	add_child(_piedras)
	x = float(cfg["x"])
	suelo = float(cfg.get("suelo_y", 0.0))
	_ancho = float(cfg.get("ancho", _ancho))
	_alto = Vector2(cfg["alto"][0], cfg["alto"][1]) if cfg.has("alto") else _alto
	_espanta = int(cfg.get("espanta", _espanta))
	_huida = KaiVaiven.puntos(cfg.get("huida", []), x)
	for m in cfg.get("monos", []):
		var a := _animal(ANIM, Vector2(x + float(m[0]), float(m[1])), KAI)
		_monos.append(a)
		_hojas(a.position, 60.0)
	_vaiven.iniciar(_monos, KaiVaiven.puntos(cfg.get("altos", []), x), KaiVaiven.puntos(cfg.get("bajos", []), x), suelo)
	for c in cfg.get("carayas", []):
		var cy := _animal("res://animales/mono", Vector2(x + float(c[0]), float(c[1])), CARAYA)
		_carayas.append(cy)
		_hojas(cy.position, 75.0)


func _animal(carpeta: String, donde: Vector2, acciones: Dictionary) -> Animado:
	var a := Animado.new()
	a.cargar(carpeta)
	a.mirando = -1.0 if randf() < 0.75 else 1.0   # casi todos miran hacia donde viene el niño
	a.position = donde
	add_child(a)
	var r := MonoRutina.new()
	r.name = "Rutina"
	a.add_child(r)
	r.armar(a, acciones)
	return a


static func _rutina(a: Animado) -> MonoRutina:
	return a.get_node_or_null("Rutina") as MonoRutina


## El árbol donde están (el más cercano a su x): es el que se sacude.
func _el_arbol() -> Arbol:
	if _arbol == null:
		for n in get_tree().get_nodes_in_group("arboles"):
			if n is Arbol and absf(n.global_position.x - x) < 200.0:
				_arbol = n
	return _arbol


## Un manojo de hojas delante de donde se sienta: le tapa las patas y la cola y lo mete en
## la copa (nunca parece flotar). Se mece con el viento; queda ahí aunque el mono se vaya.
func _hojas(donde: Vector2, alto: float) -> void:
	for k in [[0.0, 1.0, 0.0], [-0.45, 0.7, 1.7], [0.5, 0.75, 3.1]]:
		var h := Silueta.crear(HOJAS[randi() % HOJAS.size()], alto * float(k[1]), Color.BLACK, 0.0, 4.0, float(k[2]))
		h.offset = Vector2(-h.texture.get_width() / 2.0, -h.texture.get_height() * 0.55)
		h.position = donde + Vector2(float(k[0]) * alto, 6.0)
		h.flip_h = randf() < 0.5
		h.z_index = 1
		add_child(h)


func _physics_process(delta: float) -> void:
	_soltar(delta)
	_coro()
	_t += delta
	if estado != Estado.SE_FUERON and absf(nino.global_position.x - x) < CERCA:
		var baja := _vaiven.paso(_monos, delta)
		if baja and _el_arbol():
			_el_arbol().sacudir(baja.global_position, 0.7)
	match estado:
		Estado.VIGILAN:
			if _lo_ven():
				_sacudir()
			else:
				_al_azar(delta)
		Estado.SACUDEN:
			if _t > 0.45 and _soltando <= 0.0 and _t < 0.6:
				_tirar()
			if _t > 1.6:
				estado = Estado.VIGILAN
				if is_instance_valid(_cerca) and _cerca in _monos:
					_rutina(_cerca).soltar()


## Una piedra tirada pasa por pos: si le pega a un mono, ese se va; con "espanta", todos.
func golpeado(pos: Vector2) -> bool:
	if estado == Estado.SE_FUERON:
		return false
	for a in _monos:
		if a.position.distance_to(pos) < PEGA:
			_monos.erase(a)
			_huir(a, 0.0)
			_espanta -= 1
			Ambiente.tocar(self, "hojas", -4.0, 1.3)
			_soltar_rocas_zona(a.position, 2)
			if _espanta <= 0 or _monos.is_empty():
				estado = Estado.SE_FUERON
				for i in _monos.size():
					_huir(_monos[i], 0.3 + i * 0.25)
				_monos.clear()
				for i in _carayas.size():              # los carayás también se van (aullando)
					_carayas[i].poner("aullar")
					_huir(_carayas[i], 0.8 + i * 0.4, false)
				_carayas.clear()
			return true
	return false


## Se escapa por el entorno (KaiHuida): de la copa a la repisa del peñasco, arriba y lejos.
func _huir(a: Animado, espera: float, grita := true) -> void:
	_rutina(a).parar()
	var camino: Array[Vector2] = []
	for p in _huida:                      # cada uno con su pequeña diferencia: no van en fila exacta
		camino.append(p + Vector2(randf_range(-14, 14), 0.0))
	if camino.is_empty():                 # sin camino de huida: hacia arriba y afuera
		var lado := signf(a.position.x - nino.global_position.x + 0.1)
		camino = [a.global_position + Vector2(lado * 160.0, -110.0), a.global_position + Vector2(lado * 900.0, -300.0)]
	KaiHuida.huir(a, espera, grita, camino, signf(nino.global_position.x - a.global_position.x + 0.1))


## La primera vez que llega (o al volver de lejos): aúllan los carayás y los ka'i reaccionan, cada uno a su tiempo.
func _coro() -> void:
	var d := absf(nino.global_position.x - x)
	if d > OLVIDA:
		_canto = false
	if _canto or d > CORO or not nino.activo:
		return
	_canto = true
	Ambiente.tocar(self, "caraya_aullido", 0.0)
	Aullido.sonar(AULLIDO)
	for i in mini(_carayas.size(), 2):               # uno aúlla sentado, otro en cuatro patas
		_reaccion(_carayas[i], ["aullar", "aullar_patas"][i], 0.2 + i * 1.1, AULLIDO - 0.6 - i * 1.4)
	if estado == Estado.VIGILAN:
		var formas_kai := ["gritar", "saltar", "", "gritar", "saltar", ""]
		formas_kai.shuffle()
		for i in _monos.size():               # cada ka'i a su manera, en otro momento
			var que: String = formas_kai[i % formas_kai.size()]
			if que != "":
				_reaccion(_monos[i], que, randf_range(0.2, 2.0), randf_range(1.0, 2.0))


## Que un mono haga algo (aullar, gritar, saltar) dentro de "espera" s y lo sostenga "dura" s.
func _reaccion(a: Animado, que: String, espera: float, dura: float) -> void:
	get_tree().create_timer(espera).timeout.connect(func():
		if not is_instance_valid(a) or not (a in _monos or a in _carayas):
			return
		var r := _rutina(a)
		if r.viajando:
			return
		r.parar()
		if que == "saltar":
			r.libre = true
			r.saltito()
			return
		var anim := "sacudir" if que == "gritar" else que
		a.poner(anim, 0)
		a.poner(anim, -1, randf_range(0.6, 0.8) if que == "gritar" else 1.0)
		get_tree().create_timer(dura).timeout.connect(func():
			if is_instance_valid(a) and (a in _monos or a in _carayas):
				r.soltar()))


## Trepando en las ramas bajas, a la vista.
func _lo_ven() -> bool:
	var p := nino.global_position
	var h := suelo - p.y
	return nino.activo and absf(p.x - x) < _ancho and h > _alto.x and h < _alto.y and (nino.en_rama or nino.trepando)


## Los que no están en el aire, saltando a otra rama.
func _quietos() -> Array[Animado]:
	return _monos.filter(func(m): return not _rutina(m).viajando)


## El más cercano se para y sacude la rama.
func _sacudir() -> void:
	var quietos := _quietos()
	if quietos.is_empty():
		return
	estado = Estado.SACUDEN
	_t = 0.0
	var cerca: Animado = quietos[0]
	for a in quietos:
		if a.position.distance_to(nino.global_position) < cerca.position.distance_to(nino.global_position):
			cerca = a
	_cerca = cerca
	_rutina(cerca).parar()
	cerca.mirando = signf(nino.global_position.x - cerca.position.x + 0.1)
	cerca.poner("sacudir", -1, 0.7)
	var arbol := _el_arbol()             # lo que se mueve es el árbol: la copa se sacude y caen hojas
	if arbol:
		arbol.sacudir(cerca.global_position, 1.8)
		get_tree().create_timer(0.5).timeout.connect(func(): arbol.sacudir(cerca.global_position, 1.8))
	for a in _monos:                     # los otros: uno grita, otro salta, otro sigue en lo suyo
		if a != cerca and randf() < 0.5:
			_reaccion(a, "gritar" if randf() < 0.5 else "saltar", randf_range(0.1, 0.8), randf_range(0.8, 1.5))
	Ambiente.tocar(self, "hojas", -6.0, 0.8)
	PiedrasQueCaen.polvo(self, cerca.position + Vector2(0, -20), 160.0, 16, true)
	_soltar_rocas_zona(cerca.position + Vector2(0, -30), 3)


func _soltar_rocas_zona(desde: Vector2, cuantas: int) -> void:
	if _piedras == null:
		return
	for i in cuantas:
		var origen := desde + Vector2(randf_range(-90.0, 90.0), randf_range(-40.0, 10.0))
		_piedras.soltar(origen, suelo, randf_range(16.0, 28.0), false)


## Cada tanto, con el niño cerca, uno se para y sacude su rama: el árbol tiembla y caen hojas.
func _al_azar(delta: float) -> void:
	_azar -= delta
	if _azar > 0.0:
		return
	_azar = randf_range(3.5, 8.0)
	var quietos := _quietos()
	if quietos.is_empty() or absf(nino.global_position.x - x) > CERCA:
		return
	var m: Animado = quietos.pick_random()
	var r := _rutina(m)
	r.parar()
	m.poner("sacudir", -1, 0.7)
	var arbol := _el_arbol()
	if arbol:
		arbol.sacudir(m.global_position, 1.2)
	Ambiente.tocar(self, "hojas", -12.0, 0.9)
	get_tree().create_timer(1.2).timeout.connect(func():
		if is_instance_valid(m) and m in _monos:
			r.soltar())


## Lo sueltan de la rama: cae hasta el suelo, atravesando las ramas de abajo.
func _tirar() -> void:
	for modulo in ["_ramas", "_liana", "_escalar"]:   # de una rama o de la liana que pasa por la copa
		nino.get(modulo).abortar()
	nino.collision_mask = Nino.CAPA_SUELO
	nino.velocity = Vector2(-nino.mirando * 60.0, -60.0)
	_soltando = 2.0


func _soltar(delta: float) -> void:
	if _soltando <= 0.0:
		return
	_soltando -= delta
	if _soltando <= 0.0 or (_soltando < 1.75 and nino.is_on_floor()):
		_soltando = 0.0
		nino.collision_mask = Nino.CAPA_SUELO | Nino.CAPA_RAMAS
	else:
		nino.collision_mask = Nino.CAPA_SUELO
