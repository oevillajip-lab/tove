class_name Lluvia
extends Node2D
## Llovizna de noche (evento "lluvia"): gotas finas y claras que caen inclinadas con el
## viento, unas detrás del camino y otras delante de todo. Empieza de a poco al llegar a
## disparo_x y para pasando "hasta_x" (si volvés, vuelve a llover). Moja la leña: con la
## lluvia ya fuerte, a los "apaga" segundos la llama se muere (en la mano o tirada).
## cfg: {disparo_x, hasta_x, apaga}

const SUBE := 1.0               # cuánto tarda en largarse (1/s)
const BAJA := 0.3               # y en parar

var nino: Nino
var _desde := 0.0
var _hasta := 0.0
var _apaga := 0.5
var _fuerza := 0.0
var _mojada := 0.0
var _capas: Array[CPUParticles2D] = []
static var _gota: Texture2D


func iniciar(cfg: Dictionary, n: Nino, _escena: Escena) -> void:
	nino = n
	_desde = float(cfg.get("disparo_x", 0.0))
	_hasta = float(cfg.get("hasta_x", _desde + 2500.0))
	_apaga = float(cfg.get("apaga", 0.5))
	_capas.append(_gotas(140, 0.6, Color(0.7, 0.76, 0.86, 0.22), 2))    # lejos: detrás del suelo del camino
	_capas.append(_gotas(70, 1.0, Color(0.78, 0.83, 0.93, 0.33), 12))   # cerca: delante del niño y el pasto
	_acomodar()


## Una capa de gotas que cubre la pantalla (se mueve con la cámara).
func _gotas(cuantas: int, tam: float, color: Color, z: int) -> CPUParticles2D:
	if _gota == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 1))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 3
		t.height = 36
		t.fill_from = Vector2(0.5, 0.0)
		t.fill_to = Vector2(0.5, 1.0)
		_gota = t
	var p := CPUParticles2D.new()
	p.amount = cuantas
	p.texture = _gota
	p.color = color
	p.z_index = z
	p.z_as_relative = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2(0.16, 1.0)
	p.spread = 3.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 1100.0 * tam
	p.initial_velocity_max = 1400.0 * tam
	p.scale_amount_min = 0.7 * tam
	p.scale_amount_max = 1.1 * tam
	p.particle_flag_align_y = true     # cada gota, estirada en la dirección en que cae
	p.emitting = false
	p.modulate.a = 0.0
	add_child(p)
	return p


## El ancho y el alto que ve la cámara: las gotas nacen arriba, de punta a punta.
func _acomodar() -> void:
	var cam := get_viewport().get_camera_2d()
	var zoom := cam.zoom if cam else Vector2.ONE
	var vista := get_viewport_rect().size / zoom
	for p in _capas:
		p.position = Vector2(-vista.x * 0.1, -vista.y / 2.0 - 60.0)   # nacen corridas: el viento las trae
		p.emission_rect_extents = Vector2(vista.x * 0.65, 10.0)
		p.lifetime = (vista.y + 160.0) / p.initial_velocity_min
		p.preprocess = p.lifetime


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		global_position = cam.get_screen_center_position()
	var x := nino.global_position.x
	var quiere := x > _desde - 400.0 and x < _hasta
	_fuerza = move_toward(_fuerza, 1.0 if quiere else 0.0, delta * (SUBE if quiere else BAJA))
	for p in _capas:
		p.modulate.a = _fuerza
		p.emitting = _fuerza > 0.02
		p.gravity = Vector2(Viento.ahora * 500.0, 0.0)   # las ráfagas las acuestan
	_mojada = _mojada + delta if _fuerza > 0.6 else 0.0
	if _mojada > _apaga and nino.lena.encendida():
		nino.lena.apagar()
