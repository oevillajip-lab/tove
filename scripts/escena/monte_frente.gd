class_name MonteFrente
extends Node2D
## Un pedazo de monte pegado a la cámara (capa 1, desenfocado): árboles atrás, matas adelante y,
## entre los dos, un animal que cruza caminando una sola vez, por su PROPIO camino: una loma de esta capa, con
## sus matas. Regla de Oscar: nunca pisa el camino del niño ni sigue sus rocas y pozos. Aparece subiendo su loma y
## se va bajándola; en las puntas la loma ya está más honda que el animal, así que nunca se lo ve sobre un pozo.
## Nunca donde haya pozos, agua o un encuentro a ±1100 px: los taparía. Vive dentro de la capa del frente (Frente). cfg: {x (dónde está, en el camino), animal}

const LARGO := Vector2(-1500.0, 1300.0)      # desde y hasta dónde llega, en la capa
const TAM := 2.8
const DEBAJO := 42.0                         # px que su suelo va por debajo del camino del niño, arriba de su loma...
const HONDO := 380.0                         # ... y en las puntas (más que cualquier animal)
const LOMA := Vector2(1150.0, 2050.0)        # a cuánto del medio empieza a bajar y dónde termina
const TRAMO := 125.0
const MATAS := ["arbusto", "matorral", "helecho", "hojas_grandes", "arbusto"]
const ARBOLES := ["a01_1", "a02_2", "a05_3", "a06_4", "a09_5", "a10_6"]
const FONDO := 460.0                         # las matas nacen esto por debajo del camino: fuera de la pantalla

var _cfg := {}
var _x := 0.0                 # el medio, en la capa
var _paralaje := 1.4
var _terreno: Terreno
var _nino: Nino
var _animal: Animado
var _alturas := PackedFloat32Array()   # su suelo, cada TRAMO
var _vel := 180.0
var _y_camino := 0.0
var _armado := false
var _paso := false


func iniciar(cfg: Dictionary, paralaje: float) -> void:
	_cfg = cfg
	_paralaje = paralaje


func _medio() -> float:
	return get_viewport_rect().size.x * 0.5


## Una x de la capa, en el camino (con la cámara encima), y al revés.
func _al_camino(x: float) -> float:
	return (x + (_paralaje - 1.0) * _medio()) / _paralaje


func _camino_nino(x: float) -> float:
	var y := _terreno.altura_en(_al_camino(x), _y_camino - 500.0)
	return _y_camino if is_nan(y) or absf(y - _y_camino) > 170.0 else y


## Su suelo: sube y baja apenas, con la forma general del lugar.
func _allanar() -> void:
	var borde := PackedVector2Array()
	for i in int(2.0 * LOMA.y / TRAMO) + 3:
		var x := _x - LOMA.y + i * TRAMO
		var y := 0.0
		for k in range(-6, 7):
			y += _camino_nino(x + k * 90.0) / 13.0
		_alturas.append(y + lerpf(DEBAJO, HONDO, smoothstep(LOMA.x, LOMA.y, absf(x - _x))) + 9.0 * sin(x * 0.004))
		borde.append(Vector2(x, _alturas[i]))
	var tierra := Polygon2D.new()
	tierra.color = Color.BLACK
	borde.append_array([Vector2(borde[-1].x, _y_camino + 1500.0), Vector2(borde[0].x, _y_camino + 1500.0)])
	tierra.polygon = borde
	add_child(tierra)


func _suelo(x: float) -> float:
	var f := clampf((x - _x + LOMA.y) / TRAMO, 0.0, _alturas.size() - 1.001)
	return lerpf(_alturas[int(f)], _alturas[int(f) + 1], f - int(f))


func _armar() -> void:
	_armado = true
	var camino := float(_cfg["x"])
	_x = camino * _paralaje - (_paralaje - 1.0) * _medio()
	_y_camino = _terreno.altura_en(camino, _nino.global_position.y - 500.0)
	if is_nan(_y_camino):
		queue_free()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(camino)
	for dx in [-1150.0, 850.0]:
		_planta("res://vegetacion/arboles/%s.png" % ARBOLES[rng.randi() % ARBOLES.size()], _x + dx + rng.randf_range(-140, 140),
				rng.randf_range(1150, 1350), 7.0, true, rng.randf() < 0.5)
	var datos := Carga.json("res://animales/%s/animal.json" % _cfg["animal"])
	_vel = float(datos.get("velocidad_caminar", 70)) * TAM
	_animal = Animado.new()
	_animal.cargar("res://animales/" + str(_cfg["animal"]), Color.BLACK, 5.5)
	_animal.tam = TAM
	_animal.mirando = -1.0
	_animal.visible = false
	add_child(_animal)
	_allanar()
	var x := _x + LARGO.x
	var i := 0
	while x < _x + LARGO.y:               # una mata pegada a la otra: es su suelo
		var punta := 1.0 - smoothstep(0.72, 1.0, absf(x - _x - (LARGO.x + LARGO.y) * 0.5) / ((LARGO.y - LARGO.x) * 0.5))
		_planta("res://vegetacion/frente/%s.png" % MATAS[rng.randi() % MATAS.size()], x,
				FONDO + lerpf(-40.0, rng.randf_range(15.0, 65.0), punta), 11.0, false, i % 2 == 0)
		x += rng.randf_range(200.0, 330.0)
		i += 1


func _planta(ruta: String, x: float, alto: float, desenfoque: float, arbol: bool, espejo: bool) -> void:
	var s := Silueta.crear(ruta, alto, Color.BLACK, desenfoque, 9.0, x)
	(s.material as ShaderMaterial).set_shader_parameter("arbol", arbol)
	s.offset = Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height())
	s.flip_h = espejo
	s.position = Vector2(x, _camino_nino(x) + FONDO)
	add_child(s)


func _physics_process(delta: float) -> void:
	if _nino == null:
		_nino = get_tree().get_first_node_in_group("nino") as Nino
		var esc := get_tree().get_first_node_in_group("escena") as Escena
		_terreno = esc.terreno if esc else null
		return
	var falta := absf(_nino.global_position.x - float(_cfg["x"]))
	if not _armado:
		if falta < 5200.0 and _terreno:
			_armar()
		return
	visible = falta < 5200.0
	var cam := get_viewport().get_camera_2d()
	if not visible or cam == null or _animal == null:
		return
	var centro := to_local(cam.get_screen_center_position()).x
	if not _paso:
		if centro > _x - 700.0 and centro < _x and _nino.activo and not _nino.congelado and absf(_nino.global_position.y - _y_camino) < 260.0:
			_paso = true
			_animal.visible = true
			_animal.position.x = _x + LOMA.y
		return
	if _animal.visible:
		_animal.position.x -= _vel * delta
		_animal.poner("caminar")
		_animal.position.y = _animal.apoyo(_suelo, _animal.position.x) - _animal.pies_en("caminar", _animal.frame)
		if _animal.position.x < _x - LOMA.y:
			_animal.visible = false
