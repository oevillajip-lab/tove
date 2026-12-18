class_name Kai
extends Node2D
## Los ka'i (monos capuchinos) del Mundo 3, tramo 6: una tropa grande vigila el árbol por donde
## se sube. Si el niño trepa a la vista, el más cercano sacude la rama y lo tira (cae al suelo,
## sin morir: solo vigilan las ramas bajas, "alto" sobre el suelo). Para pasar hay que
## espantarlos a pedradas (piedras de la pedrera de después de la cueva, apuntando con el dedo):
## el que recibe la piedra grita y se va por la copa; con "espanta" pedradas se va toda la tropa.
## Siempre el mismo ka'i (sentado, sacudir, saltar: misma silueta y tamaño), metido entre hojas.
## La primera vez que el niño llega, todos gritan a la vez con los carayás (que aúllan con la
## boca abierta lo que dura el aullido); de nuevo solo si se aleja mucho y regresa.
## cfg: {tipo: "kai", x (el tronco), suelo_y, monos: [[dx, y], ...], ancho, alto: [min, max],
##       carayas: [[dx, y], ...] (en la misma copa), espanta (pedradas para que se vayan todos)}

enum Estado { VIGILAN, SACUDEN, SE_FUERON }

const ANIM := "res://animales/mono_capuchino"
const CORO := 900.0                  # desde acá, la primera vez, gritan todos
const OLVIDA := 2400.0               # si se aleja más que esto, al volver gritan otra vez
const AULLIDO := 5.9                 # s que dura sonidos/caraya_aullido.ogg
const PEGA := 60.0                   # una piedra a esta distancia de un mono le pega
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


func iniciar(cfg: Dictionary, n: Nino, _terreno: Terreno = null) -> void:
	nino = n
	process_physics_priority = -10       # antes que el niño: lo suelta en el mismo cuadro
	z_index = 3
	add_to_group("blancos")
	x = float(cfg["x"])
	suelo = float(cfg.get("suelo_y", 0.0))
	_ancho = float(cfg.get("ancho", 260.0))
	var al: Array = cfg.get("alto", [60, 380])
	_alto = Vector2(float(al[0]), float(al[1]))
	_espanta = int(cfg.get("espanta", 3))
	for m in cfg.get("monos", []):
		var a := _animal(ANIM, Vector2(x + float(m[0]), float(m[1])))
		_monos.append(a)
		_hojas(a.position, 60.0)
	for c in cfg.get("carayas", []):
		var cy := _animal("res://animales/mono", Vector2(x + float(c[0]), float(c[1])))
		_carayas.append(cy)
		_hojas(cy.position, 75.0)


func _animal(carpeta: String, donde: Vector2) -> Animado:
	var a := Animado.new()
	a.cargar(carpeta)
	a.mirando = -1.0                     # miran hacia donde viene el niño
	a.poner("sentado")
	a.position = donde
	add_child(a)
	return a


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
	match estado:
		Estado.VIGILAN:
			if _lo_ven():
				_sacudir()
		Estado.SACUDEN:
			if _t > 0.45 and _soltando <= 0.0 and _t < 0.6:
				_tirar()
			if _t > 1.6:
				estado = Estado.VIGILAN
				for a in _monos:
					a.poner("sentado")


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


## Grita (de pie, boca abierta), salta dos veces hacia arriba y afuera y se pierde en la copa.
func _huir(a: Animado, espera: float, grita := true) -> void:
	var lado := signf(a.position.x - nino.global_position.x + 0.1)
	var tw := create_tween()
	tw.tween_interval(espera)
	if grita:
		tw.tween_callback(func():
			a.mirando = -lado
			a.poner("sacudir"))
		tw.tween_interval(0.5)
	tw.tween_callback(func():
		a.mirando = lado
		a.poner("saltar"))
	tw.tween_property(a, "position", a.position + Vector2(lado * 160.0, -110.0), 0.45)
	tw.tween_property(a, "position", a.position + Vector2(lado * 380.0, -240.0), 0.45)
	tw.parallel().tween_property(a, "modulate:a", 0.0, 0.45)
	tw.tween_callback(a.queue_free)


## La primera vez que llega (o al volver de lejos), gritan todos juntos lo que dura el aullido.
func _coro() -> void:
	var d := absf(nino.global_position.x - x)
	if d > OLVIDA:
		_canto = false
	if _canto or d > CORO or not nino.activo:
		return
	_canto = true
	Ambiente.tocar(self, "caraya_aullido", 0.0)
	Aullido.sonar(AULLIDO)
	for a in _carayas:
		a.poner("aullar")
	var gritan: Array[Animado] = []
	if estado == Estado.VIGILAN:
		gritan = _monos.duplicate()
		for a in gritan:
			a.poner("sacudir")
	get_tree().create_timer(AULLIDO).timeout.connect(func():
		for a in _carayas:
			a.poner("sentado")
		for a in gritan:
			if is_instance_valid(a) and estado == Estado.VIGILAN:
				a.poner("sentado"))


## Trepando en las ramas bajas, a la vista.
func _lo_ven() -> bool:
	var p := nino.global_position
	var h := suelo - p.y
	return nino.activo and absf(p.x - x) < _ancho and h > _alto.x and h < _alto.y and (nino.en_rama or nino.trepando)


## El más cercano se para y sacude la rama.
func _sacudir() -> void:
	if _monos.is_empty():
		return
	estado = Estado.SACUDEN
	_t = 0.0
	var cerca: Animado = _monos[0]
	for a in _monos:
		if a.position.distance_to(nino.global_position) < cerca.position.distance_to(nino.global_position):
			cerca = a
	cerca.mirando = signf(nino.global_position.x - cerca.position.x + 0.1)
	cerca.poner("sacudir")
	Ambiente.tocar(self, "hojas", -6.0, 0.8)
	PiedrasQueCaen.polvo(self, cerca.position + Vector2(0, -20), 160.0, 16, true)


## Lo sueltan de la rama: cae hasta el suelo, atravesando las ramas de abajo.
func _tirar() -> void:
	var r = nino.get("_ramas")
	if r:
		r.abortar()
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
