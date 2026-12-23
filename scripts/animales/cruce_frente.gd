class_name CruceFrente
extends Node2D
## Un animal de tierra que pasa pegado a la cámara, desenfocado, una sola vez. Reglas de Oscar (23/12):
## se le ve solo el lomo (LOMO de su alto) por encima del pasto: nunca la panza, las patas ni luz por debajo; pasa solo con
## el niño a nivel del suelo y si TODO lo que se ve en pantalla es parejo (ni pozo, ni barranco, ni charco). Si mientras
## cruza va a aparecer uno, baja la cuesta de su lado y deja de verse antes. cfg: {x (cerca de dónde pasa), animal}

const LOMO := 0.2
const PASTO := 45.0             # px del pasto del camino: el lomo asoma por encima de él
const TAM := 3.4
const PARALAJE := 1.4            # está más cerca que el camino: se corre más rápido que él
const MARGEN := 200.0            # px a cada lado de la pantalla que también tienen que ser parejos
const ANTICIPA := 0.8            # s: se fija en lo que va a entrar en pantalla de acá a eso, según cuánto corre la cámara
const BAJA := 0.6                # s que tarda en bajar

var _cfg := {}
var _escena: Escena
var _nino: Nino
var _animal: Animado
var _tierra: Polygon2D           # el piso por delante de su panza
var _vel := 0.0
var _asoma := 1.0
var _camara_x := 0.0
var _mira := 0.0


func iniciar(cfg: Dictionary, esc: Escena) -> void:
	_cfg = cfg
	_escena = esc
	z_index = 20


func cruzando() -> bool:
	return _animal != null


## ¿Es parejo todo lo que se ve, y lo que está por entrar en pantalla?
func _parejo(corre: float) -> bool:
	var medio := get_viewport_rect().size.x * 0.5 + MARGEN
	var falta := corre * ANTICIPA
	return _escena.zonas.parejo(_camara_x - medio + minf(falta, 0.0), _camara_x + medio + maxf(falta, 0.0), _nino.global_position.y - 420.0)


func _physics_process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	_nino = get_tree().get_first_node_in_group("nino") as Nino if _nino == null else _nino
	if _nino == null or cam == null or _escena.zonas == null:
		return
	var x := cam.get_screen_center_position().x
	var corrio := x - _camara_x
	_camara_x = x
	_mira -= delta
	if _animal == null:
		if _mira <= 0.0 and absf(x - float(_cfg["x"])) < 1200.0:
			_mira = 0.1
			if _nino.activo and not _nino.congelado and _nino.is_on_floor() and _a_nivel() and _parejo(corrio / delta):
				_salir()
		return
	if _mira <= 0.0:
		_mira = 0.1
		if not _parejo(corrio / delta) or not _a_nivel():
			_vel = -absf(_vel)       # marca: baja, y ya no vuelve a asomar
	_asoma = move_toward(_asoma, 0.0 if _vel < 0.0 else 1.0, delta / BAJA)
	_animal.position.x -= absf(_vel) * delta + corrio * (PARALAJE - 1.0)
	_animal.poner("caminar")
	_apoyar()
	var medio := get_viewport_rect().size.x * 0.5 + _animal.medida().x
	if _asoma <= 0.0 or absf(_animal.position.x - x) > medio + 120.0:
		queue_free()


## ¿El niño está al ras del piso? (saltando un poco también; arriba de un árbol o una roca alta, no)
func _a_nivel() -> bool:
	var y := _escena.terreno.altura_en(_nino.global_position.x, _nino.global_position.y - 60.0)
	return not is_nan(y) and y - _nino.pies_y() < 170.0


func _salir() -> void:
	_animal = Animado.new()
	_animal.cargar("res://animales/" + str(_cfg["animal"]), Color.BLACK, 5.5)
	_animal.tam = TAM
	_animal.mirando = -1.0
	_vel = float(Carga.json("res://animales/%s/animal.json" % _cfg["animal"]).get("velocidad_caminar", 70)) * TAM
	add_child(_animal)
	_animal.poner("caminar")
	_animal.position.x = _camara_x + get_viewport_rect().size.x * 0.5 + _animal.medida().x * 0.7
	_tierra = Polygon2D.new()
	_tierra.color = Color.BLACK
	add_child(_tierra)
	_apoyar()


## La altura del camino justo detrás de él, pareja a lo largo de su cuerpo: el lomo sigue el relieve sin saltos.
func _piso(x: float) -> float:
	var suma := 0.0
	var n := 0
	for k in range(-4, 5):
		var y := _escena.terreno.altura_en(x + k * 70.0, _nino.global_position.y - 420.0)
		if not is_nan(y):
			suma += y
			n += 1
	return suma / n if n > 0 else _nino.pies_y()


func _apoyar() -> void:
	var m := _animal.medida()
	var x := _animal.position.x
	var piso := _piso(x)
	_animal.position.y = piso + m.y - (m.y * LOMO + PASTO) * _asoma - _animal.pies_en("caminar", _animal.frame)
	var borde := PackedVector2Array()
	for i in 13:
		var bx := x + (i / 6.0 - 1.0) * m.x * 0.8
		var y := _escena.terreno.altura_en(bx, _nino.global_position.y - 420.0)
		borde.append(Vector2(bx, piso if is_nan(y) else y))
	borde.append_array([Vector2(borde[-1].x, piso + m.y + 400.0), Vector2(borde[0].x, piso + m.y + 400.0)])
	_tierra.polygon = borde
