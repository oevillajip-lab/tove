class_name ArbolTumbado
extends Node
## Un árbol del camino que los Ao Ao tumban a cabezazos: con cada golpe tiembla, cruje y cede un poco; al último se viene
## abajo hacia la derecha, cada vez más rápido. El niño va con él los primeros grados (el tiempito para saltar); si no saltó,
## se suelta y cae. Si el niño reaparece antes del árbol, está otra vez en pie.
## Todo árbol cae, también los gigantes: solo aguantan más golpes. La liana que cuelga de él cae con él.
## cfg: {x (del árbol, en el mundo), golpes, limite_x (hasta dónde es "estar en este árbol"), desde_x (x - 330),
##       liana_x (la que cuelga de él), tendido (rad: cuánto gira hasta quedar apoyado)}

const SUELTA := 0.55           # radianes: hasta acá el niño puede ir agarrado

var x := 0.0
var golpes := 3
var limite_x := 0.0
var desde_x := 0.0
var tendido := 1.5
var _liana: Liana
var _liana_y := 0.0
var arbol: Arbol
var nino: Nino
var recibidos := 0
var cayendo := false
var caido := false
var _w := 0.0
var _parado := 0.0
var _sonido: AudioStreamPlayer
var _capas := {}


func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	x = float(cfg["x"])
	golpes = int(cfg.get("golpes", 3))
	limite_x = float(cfg["limite_x"])
	desde_x = float(cfg.get("desde_x", x - 330.0))
	tendido = float(cfg.get("tendido", 1.5))
	if cfg.has("liana_x"):
		for l: Liana in get_tree().get_nodes_in_group("lianas"):
			if _liana == null or absf(l.global_position.x - float(cfg["liana_x"])) < absf(_liana.global_position.x - float(cfg["liana_x"])):
				_liana = l
		_liana_y = _liana.position.y
	for a: Arbol in get_tree().get_nodes_in_group("arboles"):
		if arbol == null or absf(a.global_position.x - x) < absf(arbol.global_position.x - x):
			arbol = a
	_parado = arbol.rotation


## ¿El niño está trepado (o colgado) en este árbol?
func tiene_al_nino() -> bool:
	if caido or not (nino.trepando or nino.en_rama) or nino.en_liana() or nino.en_palmera():
		return false
	return nino.global_position.x > desde_x and nino.global_position.x < limite_x + 60.0


func golpe() -> void:
	if cayendo or caido:
		return
	recibidos += 1
	arbol.sacudir(nino.global_position if tiene_al_nino() else arbol.global_position + Vector2(0, -260), 1.6)
	Ambiente.tocar(self, "rama_cruje", -3.0, 0.7)
	Ambiente.tocar(self, "aterrizar", -3.0, 0.6)
	PiedrasQueCaen.polvo(arbol.get_parent(), arbol.global_position + Vector2(-40, -30), 80.0, 10)
	(get_viewport().get_camera_2d() as Camara).temblar(7.0, 0.4)
	if recibidos >= golpes:
		cayendo = true
		_w = 0.05
		_sonido = Ambiente.tocar(self, "arbol_cae", -4.0)
		_soltar_liana()
	else:
		create_tween().tween_method(_inclinar, arbol.rotation, _parado + 0.066 * recibidos / maxf(3.0, golpes), 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Gira el árbol y, con él, al niño si está arriba.
func _inclinar(r: float) -> void:
	if tiene_al_nino():
		nino.global_position = arbol.global_position + (nino.global_position - arbol.global_position).rotated(r - arbol.rotation)
	arbol.rotation = r


func _physics_process(delta: float) -> void:
	if not cayendo:
		return
	var ang := arbol.rotation - _parado
	_w += (0.35 + 1.9 * sin(ang)) * delta
	var gira := _w * delta
	if ang < SUELTA:
		_inclinar(arbol.rotation + gira)
	else:
		arbol.rotation += gira
	if ang >= SUELTA and _capas.is_empty():
		if nino.trepando and tiene_al_nino():
			nino.soltar_todo()
			nino.trepando = false
		_pisable(false)
	if ang >= tendido:
		cayendo = false
		caido = true
		Ambiente.apagar(_sonido, 0.8)
		Ambiente.tocar(self, "aterrizar", 0.0, 0.5)
		(get_viewport().get_camera_2d() as Camara).temblar(12.0, 0.6)
		for d in [120.0, 260.0, 420.0]:
			PiedrasQueCaen.polvo(arbol.get_parent(), arbol.global_position + Vector2(d, -30), 140.0, 12)


func _soltar_liana() -> void:
	if _liana == null:
		return
	_liana.remove_from_group("lianas")
	var tw := create_tween()
	tw.tween_property(_liana, "position:y", _liana_y + 1500.0, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(_liana.hide)


## Las ramas de un árbol que cae ya no sostienen a nadie.
func _pisable(si: bool) -> void:
	for c in arbol.get_children():
		if c is StaticBody2D:
			if not _capas.has(c):
				_capas[c] = c.collision_layer
			c.collision_layer = _capas[c] if si else 0


func reponer() -> void:
	if not _capas.is_empty():
		_pisable(true)
		_capas.clear()
	Ambiente.apagar(_sonido, 0.2)
	_sonido = null
	arbol.rotation = _parado
	if _liana and (cayendo or caido):
		_liana.position.y = _liana_y
		_liana.show()
		_liana.add_to_group("lianas")
	recibidos = 0
	cayendo = false
	caido = false
