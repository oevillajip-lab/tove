class_name Lluvia
extends Node2D
## Lluvia de noche (evento "lluvia"), en dos capas: la del camino (LluviaGotas), que cae
## hasta el terreno y salpica, y unas pocas gotas grandes y desenfocadas delante de todo,
## junto a los árboles de adelante. Empieza de a poco al llegar a disparo_x y para pasando
## "hasta_x" (si volvés, vuelve a llover). Suena (sonidos/lluvia.ogg). Moja la leña de a
## poco: en "apaga" segundos de lluvia fuerte la llama se achica, titila y se apaga (en la
## mano o tirada). Las fogatas de atrás quedan apagadas y humeando: ya no se encienden.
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
var _camino: LluviaGotas
var _sonido: AudioStreamPlayer
var _fogatas_mojadas := false
static var _gota: Texture2D


func iniciar(cfg: Dictionary, n: Nino, _escena: Escena) -> void:
	nino = n
	_desde = float(cfg.get("disparo_x", 0.0))
	_hasta = float(cfg.get("hasta_x", _desde + 2500.0))
	_apaga = maxf(1.0, float(cfg.get("apaga", 7.0)))
	_camino = LluviaGotas.new()
	add_child(_camino)
	_capas.append(_gotas(14, 2.2, Color(0.8, 0.85, 0.95, 0.14), 45))   # adelante de todo: pocas, grandes, borrosas
	_acomodar()
	if ResourceLoader.exists("res://sonidos/lluvia.ogg"):
		_sonido = AudioStreamPlayer.new()
		_sonido.stream = (load("res://sonidos/lluvia.ogg") as AudioStream).duplicate()
		_sonido.stream.set("loop", true)
		_sonido.volume_db = -60.0
		_sonido.bus = "Master"
		add_child(_sonido)


## Una capa de gotas que cubre la pantalla (se mueve con la cámara).
func _gotas(cuantas: int, tam: float, color: Color, z: int) -> CPUParticles2D:
	if _gota == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 1))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 8                    # gota grande, cerca de la cámara: borrosa
		t.height = 60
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
	_camino.fuerza = _fuerza
	if _sonido:
		if _fuerza > 0.01 and not _sonido.playing:
			_sonido.play()
		_sonido.volume_db = linear_to_db(maxf(_fuerza, 0.001)) - 4.0
		if _fuerza <= 0.01:
			_sonido.stop()
	if _fuerza > 0.6:
		_mojada += delta
		nino.lena.mojar(_mojada / _apaga)
		_mojar_fogatas()


## Con la lluvia ya fuerte, las fogatas de atrás se apagan y quedan humeando para siempre.
func _mojar_fogatas() -> void:
	if _fogatas_mojadas:
		return
	_fogatas_mojadas = true
	for f in get_tree().get_nodes_in_group("fogatas"):
		if (f as Node2D).global_position.x < _hasta:
			f.encender(false)
			Humo.en(f, (f as Node2D).global_position + Vector2(0, -8), 0.0, 1.3)
