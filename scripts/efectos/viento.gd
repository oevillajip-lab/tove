class_name Viento
extends Node
## El viento de todo el mundo. Casi siempre calmo; cada tanto llega una ráfaga
## que mueve todo más fuerte (plantas, árboles, pasto, el fondo) y se va.
## Lo leen los shaders por el valor global "rafaga" (0 calma, 1 fuerte).
## También suena: un soplido hecho con ruido filtrado, más fuerte en la ráfaga.

const CALMA := 0.05

static var callado := false    # el silencio antes del Ao Ao: ni una hoja
static var tormenta := 0.0     # un vendaval que manda sobre las ráfagas (0 nada, 1 una ráfaga fuerte, 3 dobla todo el monte)
static var ahora := CALMA      # para quien quiera saberlo (hojas que caen en la ráfaga)

var _espera := 0.0
var _t := -1.0                  # tiempo dentro de la ráfaga (-1 = no hay)
var _dura := 4.0
var _fuerza := 1.0
var _sonido: AudioStreamPlayer
var _gen: AudioStreamGeneratorPlayback
var _vol := 0.04
var _filtro := 0.0
var _filtro2 := 0.0


func _ready() -> void:
	callado = false
	tormenta = 0.0
	_espera = randf_range(8.0, 14.0)
	var g := AudioStreamGenerator.new()
	g.mix_rate = 11025.0           # grave: alcanza con poco, liviano para el teléfono
	g.buffer_length = 0.25
	_sonido = AudioStreamPlayer.new()
	_sonido.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # El viento se genera en vivo, incluso en Web.
	_sonido.stream = g
	_sonido.volume_db = -14.0
	add_child(_sonido)
	_sonido.play()
	_gen = _sonido.get_stream_playback()


func _process(delta: float) -> void:
	if _t < 0.0:
		_espera -= delta
		if _espera <= 0.0:
			_t = 0.0
			_dura = randf_range(3.0, 5.5)
			_fuerza = randf_range(0.35, 0.6)   # se nota, pero nunca es una tormenta
	else:
		_t += delta
		if _t > _dura:
			_t = -1.0
			_espera = randf_range(12.0, 25.0)
	var r := CALMA
	if _t >= 0.0:   # sube rápido, baja despacio
		var x := _t / _dura
		r = maxf(CALMA, _fuerza * smoothstep(0.0, 0.25, x) * (1.0 - smoothstep(0.45, 1.0, x)))
	if callado:
		r = move_toward(ahora, 0.0, delta * 0.2)
	if tormenta > 0.0:
		r = maxf(r, move_toward(ahora, tormenta, delta * 1.6))
	ahora = r
	RenderingServer.global_shader_parameter_set("rafaga", r)
	_soplar(minf(r, 1.0))


## Ruido filtrado: más grave y suave en calma, más fuerte y agudo en la ráfaga.
func _soplar(r: float) -> void:
	if _gen == null:
		return
	var corte := 0.02 + r * 0.06
	_vol = move_toward(_vol, 0.0 if callado else 0.04 + r * 0.25, 0.004)
	var vol := _vol
	for i in _gen.get_frames_available():
		_filtro += (randf_range(-1.0, 1.0) - _filtro) * corte
		_filtro2 += (_filtro - _filtro2) * corte
		var v := _filtro2 * vol * 6.0
		_gen.push_frame(Vector2(v, v))
