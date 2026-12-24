class_name Fuego
extends Node2D
## Fuego vivo: llama de shader (ruido que sube, nunca se repite), lenguas sueltas,
## chispas, humo y un resplandor que titila. Su punto es la base de la llama.
## Sirve para la fogata (grande, con humo) y para la punta de la leña (chico, sin humo).
## El viento (Viento.ahora) acuesta la llama y se lleva las chispas y el humo.
## Si el niño está cerca y nada lo tapa, se le ilumina el borde del lado del fuego.

const SHADER := preload("res://shaders/fuego.gdshader")

@export var alto := 120.0             ## alto de la llama (px)
@export var con_humo := true
@export var radio_luz := 420.0        ## hasta dónde alumbra al niño (0 = no lo alumbra)
@export var encendido := true
@export var solo_llama := false      ## una lengua más de una fogata: sin resplandor, chispas ni luz propia

static var _punto: Texture2D          # mancha suave, para lenguas, chispas, humo
static var _resplandor: Texture2D

var _llama: ColorRect
var _mat: ShaderMaterial
var _halo: Sprite2D
var _lenguas: CPUParticles2D
var _chispas: CPUParticles2D
var _humo: CPUParticles2D
var _t := 0.0
var _viento := 0.0
var _avivar := 0.0
var _fuerza := 0.0                    # 0 apagado, 1 encendido (cambia de a poco)
var _deriva := 0.0                    # titileo lento al azar


func _ready() -> void:
	_texturas()
	_t = randf() * 100.0
	_fuerza = 1.0 if encendido else 0.0
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_halo = Sprite2D.new()
	_halo.texture = _resplandor
	Tramado.poner(_halo, _resplandor as GradientTexture2D, true)
	_halo.position = Vector2(0, -alto * 0.35)
	_halo.scale = Vector2.ONE * alto * 4.2 / _resplandor.get_width()
	add_child(_halo)

	if con_humo:
		_humo = _particulas(10, 4.5, null)
		_humo.position = Vector2(0, -alto * 0.85)
		_humo.emission_rect_extents = Vector2(alto * 0.12, 4.0)
		_humo.spread = 12.0
		_humo.initial_velocity_min = alto * 0.22
		_humo.initial_velocity_max = alto * 0.4
		_humo.damping_min = alto * 0.03
		_humo.damping_max = alto * 0.06
		_humo.scale_amount_min = alto * 0.35 / 64.0
		_humo.scale_amount_max = alto * 0.55 / 64.0
		_humo.scale_amount_curve = _curva([[0.0, 0.5], [1.0, 2.6]])
		_humo.angle_min = -180.0
		_humo.angle_max = 180.0
		_humo.color_ramp = _rampa([[0.0, Color(0.2, 0.19, 0.18, 0.0)], [0.18, Color(0.2, 0.19, 0.18, 0.11)],
			[1.0, Color(0.25, 0.24, 0.23, 0.0)]])

	_lenguas = _particulas(16, 0.6, suma)
	_lenguas.position = Vector2(0, -alto * 0.12)
	_lenguas.emission_rect_extents = Vector2(alto * 0.16, 2.0)
	_lenguas.spread = 10.0
	_lenguas.initial_velocity_min = alto * 0.9
	_lenguas.initial_velocity_max = alto * 1.5
	_lenguas.damping_min = alto * 0.8
	_lenguas.damping_max = alto * 1.2
	_lenguas.scale_amount_min = alto * 0.16 / 64.0
	_lenguas.scale_amount_max = alto * 0.26 / 64.0
	_lenguas.scale_amount_curve = _curva([[0.0, 1.0], [1.0, 0.15]])
	_lenguas.color_ramp = _rampa([[0.0, Color(1.0, 0.7, 0.28, 0.55)], [0.45, Color(1.0, 0.36, 0.05, 0.4)],
		[1.0, Color(0.45, 0.04, 0.0, 0.0)]])

	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("semilla", randf() * 10.0)
	_llama = ColorRect.new()
	_llama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_llama.size = Vector2(alto * 0.95, alto * 1.5)     # 1.5 = "margen" del shader
	_llama.position = Vector2(-_llama.size.x / 2.0, -_llama.size.y)
	_llama.material = _mat
	add_child(_llama)

	_chispas = _particulas(maxi(4, int(alto / 9.0)), 1.8, suma)
	_chispas.position = Vector2(0, -alto * 0.3)
	_chispas.emission_rect_extents = Vector2(alto * 0.2, 4.0)
	_chispas.spread = 28.0
	_chispas.initial_velocity_min = alto * 0.6
	_chispas.initial_velocity_max = alto * 1.9
	_chispas.damping_min = alto * 0.25
	_chispas.damping_max = alto * 0.6
	_chispas.lifetime_randomness = 0.6
	_chispas.scale_amount_min = clampf(alto * 0.028, 1.6, 4.0) / 64.0
	_chispas.scale_amount_max = clampf(alto * 0.05, 2.4, 6.0) / 64.0
	_chispas.color_ramp = _rampa([[0.0, Color(1.0, 0.95, 0.7, 1.0)], [0.4, Color(1.0, 0.55, 0.12, 0.9)],
		[1.0, Color(0.7, 0.1, 0.0, 0.0)]])
	_chispas.texture = _punto_duro()
	if solo_llama:
		_halo.queue_free()
		_chispas.queue_free()
		_halo = null
		_chispas = null
		radio_luz = 0.0


## Prender o apagar (de a poco).
func encender(si := true) -> void:
	encendido = si


## Prende de cero en otro lugar (la llama que avanza de Incendio).
func reprender() -> void:
	_fuerza = 0.0
	encendido = true


## Un golpe de llama: al prender la leña, al echarle leña, al soplar.
func avivar(cuanto := 0.6) -> void:
	_avivar = maxf(_avivar, cuanto)


func _process(delta: float) -> void:
	_t += delta
	_fuerza = move_toward(_fuerza, 1.0 if encendido else 0.0, delta * (1.5 if encendido else 0.6))
	_avivar = move_toward(_avivar, 0.0, delta * 0.8)
	_viento = lerpf(_viento, Viento.ahora, minf(1.0, delta * 2.0))
	_deriva = clampf(_deriva + randf_range(-1.0, 1.0) * delta * 1.5, -0.12, 0.12)

	# Titileo: dos ondas que no coinciden más una deriva al azar; la ráfaga lo aviva.
	var titila := 0.9 + 0.06 * sin(_t * 9.3) * sin(_t * 3.7 + 1.0) + _deriva * 0.5
	var fuerza := _fuerza * titila * (1.0 + _avivar) * (1.0 + _viento * 0.35)
	_mat.set_shader_parameter("intensidad", fuerza)
	_mat.set_shader_parameter("inclinacion", minf(_viento, 0.6) * 1.7 + sin(_t * 0.6) * 0.06)
	_llama.visible = _fuerza > 0.01
	if _halo:
		_halo.modulate.a = clampf(fuerza * (0.9 + _deriva), 0.0, 1.2)

	var empuje := alto * _viento * 3.0
	_lenguas.emitting = _fuerza > 0.3
	_lenguas.gravity = Vector2(empuje, -alto * 0.4)
	if _chispas:
		_chispas.emitting = _fuerza > 0.5
		_chispas.gravity = Vector2(empuje * 1.6, -alto * 0.15)
		_chispas.speed_scale = 1.0 + _avivar * 0.8 + _viento   # avivado o con viento, saltan más
	if _humo:
		_humo.emitting = _fuerza > 0.05
		_humo.gravity = Vector2(empuje * 0.9, -alto * 0.03)

	if radio_luz > 0.0 and _fuerza > 0.1:
		_alumbrar_nino(fuerza)


func _alumbrar_nino(fuerza: float) -> void:
	var nino: Node2D = get_tree().get_first_node_in_group("nino")
	if nino == null:
		return
	var desde := global_position + Vector2(0, -alto * 0.4)
	var centro: Vector2 = nino.global_position + Vector2(0, -60)
	var dist := desde.distance_to(centro)
	if dist > radio_luz:
		return
	var f := (1.0 - dist / radio_luz) * 0.9 * clampf(fuerza, 0.0, 1.2)
	if f <= float(nino.get("luz")):
		return
	var q := PhysicsRayQueryParameters2D.create(desde, centro)
	q.collision_mask = Nino.CAPA_SUELO
	if nino is CollisionObject2D:
		q.exclude = [nino.get_rid()]
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		return   # la tierra o una roca en el medio
	nino.set("luz", clampf(f * 1.4, 0.0, 1.0))
	nino.set("luz_desde", desde)


func _particulas(cuantas: int, vida: float, material: Material) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = cuantas
	p.lifetime = vida
	p.texture = _punto
	p.material = material
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2(0, -1)
	p.gravity = Vector2.ZERO
	p.local_coords = false            # si el fuego se mueve (la leña en la mano), deja estela
	p.randomness = 0.5
	p.preprocess = vida               # ya está prendido al aparecer
	add_child(p)
	return p


func _curva(puntos: Array) -> Curve:
	var c := Curve.new()
	c.max_value = 4.0
	for pt in puntos:
		c.add_point(Vector2(pt[0], pt[1]))
	return c


func _rampa(puntos: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(puntos.map(func(p): return p[0]))
	g.colors = PackedColorArray(puntos.map(func(p): return p[1]))
	return g


static func _texturas() -> void:
	if _punto:
		return
	_punto = _radial(64, [[0.0, Color(1, 1, 1, 1)], [0.5, Color(1, 1, 1, 0.45)], [1.0, Color(1, 1, 1, 0)]])
	_resplandor = _radial(256, [[0.0, Color(1.0, 0.62, 0.25, 0.32)], [0.35, Color(1.0, 0.45, 0.12, 0.12)],
		[1.0, Color(1.0, 0.4, 0.1, 0.0)]])


static var _duro: Texture2D

static func _punto_duro() -> Texture2D:
	if _duro == null:
		_duro = _radial(64, [[0.0, Color(1, 1, 1, 1)], [0.55, Color(1, 1, 1, 0.9)], [1.0, Color(1, 1, 1, 0)]])
	return _duro


static func _radial(lado: int, puntos: Array) -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(puntos.map(func(p): return p[0]))
	g.colors = PackedColorArray(puntos.map(func(p): return p[1]))
	var t := GradientTexture2D.new()
	t.width = lado
	t.height = lado
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.gradient = g
	return t
