class_name Nino
extends CharacterBody2D
## El niño: movimiento, salto y animación por piezas.
## Las piezas salen de personajes/nino/nino.json y sus SVG.

signal cayo

const VELOCIDAD := 430.0
const ACELERACION := 2600.0
const FRENADO := 3400.0
const CONTROL_AIRE := 1500.0
const SALTO := -980.0
const GRAVEDAD := 2700.0
const CAIDA_MAX := 1700.0
const TIEMPO_COYOTE := 0.1
const TIEMPO_BUFFER := 0.12
const LIMITE_CAIDA := 1300.0

var mirando := 1.0
var piezas := {}
var base := {}  # posición original de cada pieza
var objeto_en_mano: Node2D = null
var activo := true

var _coyote := 0.0
var _buffer := 0.0
var _fase := 0.0
var _agarre := 0.0  # 0..1, brazo estirado al agarrar
var _salto_cortado := true
var _visual: Node2D


func _ready() -> void:
	var forma := CapsuleShape2D.new()
	forma.radius = 20
	forma.height = 128
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position = Vector2(0, -64)
	add_child(col)
	floor_snap_length = 12.0
	floor_max_angle = deg_to_rad(50)
	_visual = Node2D.new()
	add_child(_visual)
	_armar("res://personajes/nino/")


func _armar(carpeta: String) -> void:
	var cfg = JSON.parse_string(Svg.leer_texto(carpeta.path_join("nino.json")))
	if cfg == null:
		return
	var res := float(cfg.get("resolucion", 2))
	for p in cfg.get("piezas", []):
		var s := Sprite2D.new()
		s.texture = Svg.textura(carpeta.path_join(p["archivo"]), res)
		s.centered = false
		s.offset = -Vector2(p["pivote"][0], p["pivote"][1]) * res
		s.scale = Vector2.ONE / res
		s.position = Vector2(p["pos"][0], p["pos"][1])
		_visual.add_child(s)
		piezas[p["nombre"]] = s
		base[p["nombre"]] = s.position


func _physics_process(delta: float) -> void:
	var eje := Input.get_axis("izquierda", "derecha") if activo else 0.0

	if is_on_floor():
		_coyote = TIEMPO_COYOTE
	else:
		_coyote -= delta
		velocity.y = minf(velocity.y + GRAVEDAD * delta, CAIDA_MAX)

	if activo and Input.is_action_just_pressed("saltar"):
		_buffer = TIEMPO_BUFFER
	else:
		_buffer -= delta
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = SALTO
		_buffer = 0.0
		_coyote = 0.0
		_salto_cortado = false
	if not _salto_cortado and not Input.is_action_pressed("saltar") and velocity.y < 0.0:
		velocity.y *= 0.5  # salto más corto si se suelta rápido
		_salto_cortado = true

	var objetivo := eje * VELOCIDAD
	var acel := ACELERACION if is_on_floor() else CONTROL_AIRE
	if absf(eje) < 0.1 and is_on_floor():
		acel = FRENADO
	velocity.x = move_toward(velocity.x, objetivo, acel * delta)
	if absf(eje) > 0.1:
		mirando = signf(eje)

	move_and_slide()

	if global_position.y > LIMITE_CAIDA and activo:
		activo = false
		cayo.emit()


func _process(delta: float) -> void:
	_animar(delta)
	if objeto_en_mano:
		objeto_en_mano.global_position = posicion_mano()


func _animar(delta: float) -> void:
	_visual.scale.x = lerpf(_visual.scale.x, mirando, minf(1.0, delta * 18.0))
	var rapidez := absf(velocity.x) / VELOCIDAD
	_agarre = move_toward(_agarre, 1.0 if objeto_en_mano else 0.0, delta * 4.0)

	var pf := 0.0; var pa := 0.0; var bf := 0.0; var ba := 0.0
	var inclinacion := 0.0; var rebote := 0.0
	if is_on_floor():
		if rapidez > 0.05:
			_fase += delta * (6.0 + 7.0 * rapidez)
			var s := sin(_fase)
			pf = -s * 0.65 * rapidez
			pa = s * 0.65 * rapidez
			bf = s * 0.55 * rapidez
			ba = -s * 0.55 * rapidez
			inclinacion = 0.12 * rapidez
			rebote = -absf(cos(_fase)) * 4.0 * rapidez
		else:
			_fase += delta * 2.0
			rebote = sin(_fase) * 0.8  # respiración
	else:
		var subiendo := velocity.y < 0.0
		pf = -0.7 if subiendo else -0.35
		pa = 0.35 if subiendo else 0.5
		bf = -1.7 if subiendo else -0.9
		ba = -1.2 if subiendo else -0.5
		inclinacion = 0.05

	bf = lerpf(bf, -1.35, _agarre)  # brazo adelante sosteniendo

	_rotar("pierna_frente", pf, 0.0)
	_rotar("pierna_atras", pa, 0.0)
	_rotar("torso", inclinacion, rebote)
	_rotar("cabeza", inclinacion * 0.5, rebote)
	_rotar("brazo_frente", bf, rebote)
	_rotar("brazo_atras", ba, rebote)


func _rotar(nombre: String, angulo: float, dy: float) -> void:
	if not piezas.has(nombre):
		return
	var s: Sprite2D = piezas[nombre]
	s.rotation = lerp_angle(s.rotation, angulo, 0.35)
	s.position = base[nombre] + Vector2(0, dy)
	if nombre in ["cabeza", "brazo_frente", "brazo_atras"]:
		s.position.x += sin(piezas["torso"].rotation if piezas.has("torso") else 0.0) * 40.0


func posicion_mano() -> Vector2:
	if not piezas.has("brazo_frente"):
		return global_position + Vector2(20 * mirando, -70)
	var b: Sprite2D = piezas["brazo_frente"]
	var local := b.position + Vector2(0, 38).rotated(b.rotation)
	return _visual.to_global(local)


func reaparecer(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	activo = true
