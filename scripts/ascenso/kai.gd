class_name Kai
extends Node2D
## Los ka'i (monos capuchinos) del Mundo 3, tramo 6: una tropa vigila el árbol por donde se
## sube. Si el niño trepa a la vista, el más cercano sacude la rama y lo tira (cae al suelo,
## sin morir: solo vigilan las ramas bajas, "alto" sobre el suelo). Si el niño deja frutas en
## el suelo cerca del árbol (las junta en el ñangapiry de antes), bajan a comer y ahí se sube
## en sigilo. Si hace ruido (y no aúllan los carayás) o se terminan las frutas, vuelven.
## Siempre el mismo ka'i (sentado, sacudir, saltar, correr, comer: misma silueta y tamaño).
## cfg: {tipo: "kai", x (el tronco), suelo_y, monos: [[dx, y], ...], ancho, alto: [min, max],
##       come (s), mesa (px: hasta dónde ven frutas a cada lado del tronco),
##       carayas: [[dx, y], ...] (en la misma copa)}
## La primera vez que el niño llega, todos gritan a la vez (los carayás aúllan con la boca
## abierta lo que dura el aullido); vuelve a pasar solo si se aleja mucho y regresa.
## Si tarda mucho en darse cuenta, uno baja a buscar una fruta al ñangapiry (KaiPista).

enum Estado { VIGILAN, SACUDEN, BAJAN, COMEN, VUELVEN }

const ANIM := "res://animales/mono_capuchino"
const SALTO := 0.55                  # s por saltito
const CORO := 900.0                  # desde acá, la primera vez, gritan todos
const OLVIDA := 2400.0               # si se aleja más que esto, al volver gritan otra vez
const AULLIDO := 5.9                 # s que dura sonidos/caraya_aullido.ogg
const HOJAS := ["res://vegetacion/monte/planta_03.png", "res://vegetacion/monte/planta_07.png", "res://vegetacion/monte/planta_11.png"]

var nino: Nino
var estado := Estado.VIGILAN
var x := 0.0
var suelo := 0.0
var ocupado := false                 # uno está dando la pista: los demás esperan
var _carayas: Array[Animado] = []
var _canto := false
var _ancho := 260.0
var _alto := Vector2(60.0, 380.0)
var _come := 22.0
var _mesa := 600.0
var _monos: Array[Animado] = []
var _casas: Array[Vector2] = []
var _frutas: Node2D = null           # el puñado que están comiendo
var _t := 0.0
var _soltando := 0.0


func iniciar(cfg: Dictionary, n: Nino, terreno: Terreno) -> void:
	nino = n
	process_physics_priority = -10       # antes que el niño: lo suelta en el mismo cuadro
	z_index = 3
	x = float(cfg["x"])
	suelo = float(cfg.get("suelo_y", 0.0))
	_ancho = float(cfg.get("ancho", 260.0))
	var al: Array = cfg.get("alto", [60, 380])
	_alto = Vector2(float(al[0]), float(al[1]))
	_come = float(cfg.get("come", 22.0))
	_mesa = float(cfg.get("mesa", 600.0))
	for m in cfg.get("monos", []):
		var casa := Vector2(x + float(m[0]), float(m[1]))
		_casas.append(casa)
		var a := Animado.new()
		a.cargar(ANIM)
		a.mirando = -1.0
		a.poner("sentado")
		a.position = casa
		add_child(a)
		_monos.append(a)
		_hojas(casa, 60.0)
	for c in cfg.get("carayas", []):
		var cy := Animado.new()
		cy.cargar("res://animales/mono")
		cy.mirando = -1.0
		cy.poner("sentado")
		cy.position = Vector2(x + float(c[0]), float(c[1]))
		add_child(cy)
		_carayas.append(cy)
		_hojas(cy.position, 75.0)
	if _monos.size() > 0:
		var pista := KaiPista.new()
		add_child(pista)
		pista.armar(self, _monos[0], _casas[0], terreno)


func _physics_process(delta: float) -> void:
	_soltar(delta)
	_coro()
	_t += delta
	if ocupado:
		return
	match estado:
		Estado.VIGILAN:
			if _lo_ven():
				_sacudir()
			else:
				var f := _frutas_en_el_suelo()
				if f:
					_bajar(f)
		Estado.SACUDEN:
			if _t > 0.45 and _soltando <= 0.0 and _t < 0.6:
				_tirar()
			if _t > 1.6:
				estado = Estado.VIGILAN
				for a in _monos:
					a.poner("sentado")
		Estado.BAJAN:
			if _t > SALTO * 3.0 + 0.4:
				estado = Estado.COMEN
				_t = 0.0
		Estado.COMEN:
			var oyen := nino.ruido() >= 0.9 and not Aullido.sonando() and absf(nino.global_position.x - x) < 1100.0
			var se_las_llevo := not is_instance_valid(_frutas) or _frutas == nino.objeto_en_mano
			if _t > _come or oyen or se_las_llevo:
				_volver()
		Estado.VUELVEN:
			if _t > SALTO * 3.0 + 0.4:
				estado = Estado.VIGILAN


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
	if estado == Estado.VIGILAN and not ocupado:
		gritan = _monos.duplicate()
		for a in gritan:
			a.poner("sacudir")
	get_tree().create_timer(AULLIDO).timeout.connect(func():
		for a in _carayas:
			a.poner("sentado")
		for a in gritan:
			if estado == Estado.VIGILAN and not ocupado:
				a.poner("sentado"))


## Frutas tiradas en el suelo cerca del árbol (no en la mano ni volando).
func _frutas_en_el_suelo() -> Node2D:
	for o in get_tree().get_nodes_in_group("objetos"):
		if o.get("tipo") == "frutas" and o != nino.objeto_en_mano and not o.volando() \
				and absf(o.global_position.x - x) < _mesa and absf(o.global_position.y - suelo) < 60.0:
			return o
	return null


## Trepando en las ramas bajas, a la vista.
func _lo_ven() -> bool:
	var p := nino.global_position
	var h := suelo - p.y
	return nino.activo and absf(p.x - x) < _ancho and h > _alto.x and h < _alto.y and (nino.en_rama or nino.trepando)


## El más cercano se para y sacude la rama.
func _sacudir() -> void:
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


func _bajar(f: Node2D) -> void:
	estado = Estado.BAJAN
	_t = 0.0
	_frutas = f
	Ambiente.tocar(self, "hojas", -8.0, 1.2)
	for i in _monos.size():
		var mesa := Vector2(f.global_position.x + (i - (_monos.size() - 1) / 2.0) * 45.0, suelo + 6.0)
		_ir(_monos[i], [Vector2(x + signf(_casas[i].x - x) * 30.0, lerpf(_casas[i].y, suelo, 0.5)),
			Vector2(x + signf(_casas[i].x - x) * 30.0, suelo + 6.0), mesa], i * 0.2, "comer")


func _volver() -> void:
	estado = Estado.VUELVEN
	_t = 0.0
	if is_instance_valid(_frutas) and _frutas != nino.objeto_en_mano:
		_frutas.queue_free()             # se las comieron
	_frutas = null
	for i in _monos.size():
		var a := _monos[i]
		_ir(a, [Vector2(x + signf(_casas[i].x - x) * 30.0, suelo + 6.0),
			Vector2(x + signf(_casas[i].x - x) * 30.0, lerpf(_casas[i].y, suelo, 0.5)), _casas[i]], i * 0.2, "sentado")


## Un mono va por esos puntos (salta para subir o bajar, corre en el suelo) y termina en "fin".
func _ir(a: Animado, puntos: Array, espera: float, fin: String) -> void:
	var tw := create_tween()
	tw.tween_interval(espera)
	for p in puntos:
		var destino: Vector2 = p
		var desde := {}                  # se llena al empezar el saltito (un diccionario: lo comparten las dos funciones)
		tw.tween_callback(func():
			desde["p"] = a.position
			desde["salta"] = absf(destino.y - a.position.y) > 30.0
			a.mirando = signf(destino.x - a.position.x + 0.01)
			a.poner("saltar" if desde["salta"] else "correr"))
		tw.tween_method(func(f: float):
			var arco := -40.0 * sin(PI * f) if desde["salta"] else 0.0
			a.position = (desde["p"] as Vector2).lerp(destino, f) + Vector2(0, arco), 0.0, 1.0, SALTO)
	tw.tween_callback(func(): a.poner(fin))
